# Shared opposite-form enemies. Stats remain editable through the enemy catalog.
extends EclipseEnemy
var light := true
var changing := false
var transform_finished := false
var damage_scale := 1.0
var speed_scale := 1.0
var hunter := false

func _ready() -> void:
 super._ready()
 hunter = stats.display_name == "暗影猎手"
 damage_scale = stats.damage / stats.light_form_damage
 speed_scale = stats.move_speed / stats.light_form_speed
 if is_instance_valid(target):
  light = target.current_form == target.Form.SHADOW
  target.form_changed.connect(sync_player_form)
 _apply_form()
 if is_instance_valid(target) and target.is_transforming:
  begin_player_transform(1 if target.current_form == 0 else 0)

func _apply_form() -> void:
 is_attacking = false
 attack_hit = false
 stats.damage = (stats.light_form_damage if light else stats.shadow_form_damage) * damage_scale
 stats.move_speed = (stats.light_form_speed if light else stats.shadow_form_speed) * speed_scale
 stats.attack_interval = stats.light_form_interval if light else stats.shadow_form_interval
 sprite.speed_scale = 1.0
 sprite.play(prefix()+"_move")
 var image := sprite.sprite_frames.get_frame_texture(prefix()+"_move",0).get_image()
 health_bar.position.y = (stats.frame_origin.y+image.get_used_rect().position.y)*stats.visual_scale-12

func prefix() -> String: return "light" if light else "shadow"

func begin_player_transform(next_player_form: int) -> void:
 if is_dead: return
 light = next_player_form == 0
 changing = true
 transform_finished = false
 is_attacking = false
 velocity = Vector2.ZERO
 sprite.speed_scale = 1.0
 sprite.play("to_light" if light else "to_shadow")

func sync_player_form(player_form: int) -> void:
 if is_dead: return
 light = player_form == 0
 changing = false
 _apply_form()

func _physics_process(delta: float) -> void:
 if is_dead or not is_instance_valid(target) or target.is_dead: return
 if changing:
  velocity = Vector2.ZERO
  return
 movement_slow_remaining = maxf(0,movement_slow_remaining-delta)
 if movement_slow_remaining<=0: movement_slow_fraction=0
 cooldown = maxf(0,cooldown-delta)
 if stun_remaining>0:
  stun_remaining=maxf(0,stun_remaining-delta)
  velocity=Vector2.ZERO
  sprite.pause()
  return
 if not sprite.is_playing(): sprite.play()
 var difference := target.global_position-global_position
 var distance := difference.length()
 var retreat := hunter and distance < stats.retreat_distance
 var blocked := false
 if retreat and is_instance_valid(bounds_map):
  var next := bounds_map.to_local(global_position-difference.normalized()*maxf(4,stats.move_speed*delta))
  blocked = bounds_map.constrain_point(next,stats.body_radius).distance_to(next)>0.1
 if retreat and not blocked:
  is_attacking=false
  _move(-difference.normalized())
 elif is_attacking:
  velocity=Vector2.ZERO
 elif distance > stats.attack_range:
  _move(difference.normalized())
 else:
  velocity=Vector2.ZERO
  sprite.flip_h=difference.x>0
  if cooldown<=0:
   is_attacking=true
   attack_hit=false
   cooldown=stats.attack_interval
   var animation := prefix()+"_attack"
   sprite.speed_scale=maxf(1.0, sprite.sprite_frames.get_frame_count(animation)/8.0/stats.attack_interval)
   sprite.play(animation)
  else: sprite.play(prefix()+"_move"); sprite.pause()

func _move(direction: Vector2) -> void:
 sprite.flip_h=direction.x>0
 sprite.speed_scale=1.0
 sprite.play(prefix()+"_move")
 velocity=direction*stats.move_speed*(1.0-movement_slow_fraction)
 move_and_slide()
 _constrain_to_map()

func _frame_changed() -> void:
 if not is_node_ready() or is_dead or changing or not is_attacking or attack_hit: return
 if sprite.frame < stats.hit_frame: return
 attack_hit=true
 if not is_instance_valid(target) or target.is_dead: return
 if not hunter:
  if global_position.distance_to(target.global_position)<=stats.attack_range+12: target.take_damage(stats.damage)
  return
 var origin := global_position+Vector2(0,-35)
 var direction := origin.direction_to(target.global_position+Vector2(0,-12))
 for angle in ([-16.0,0.0,16.0] if light else [0.0]):
  var arrow := preload("res://scripts/projectiles/hunter_arrow.gd").new()
  arrow.frames=load("res://assets/enemies/shadow_hunter/"+prefix()+"_arrow.tres")
  arrow.position=get_parent().to_local(origin)
  arrow.destination=origin+direction.rotated(deg_to_rad(angle))*800
  arrow.damage=stats.damage
  get_parent().add_child(arrow)

func _animation_finished() -> void:
 if is_dead: queue_free(); return
 if changing:
  transform_finished=true
  sprite.pause()
  return
 is_attacking=false
 sprite.speed_scale=1.0
 sprite.play(prefix()+"_move")

func take_damage(amount: float, shadow_damage: bool = false) -> void:
 super.take_damage(amount*(1.0-stats.light_form_reduction if light else 1.0),shadow_damage)
 if is_dead: sprite.play(prefix()+"_die")
