extends EclipseEnemy

@export var form_interval := 28.0
@export var barrier_radius := 140.0
@export var turn_radius := 140.0
var light := true
var form_time := 28.0
var skill_one := 5.0
var skill_two := 3.0
var empowered := false
var combo_empowered := false
var hits: Dictionary = {}
var ring: Node2D
var turn_warning: Node2D

func _ready() -> void:
 is_boss = true
 super._ready()
 stats.max_health = load("res://assets/enemies/demon_king.tres").max_health * Expedition.ENEMY_MULTIPLIERS[Expedition.difficulty] * Expedition.enemy_health_modifier(true)
 health = stats.max_health
 form_interval = stats.demon_form_interval
 form_time = form_interval
 barrier_radius = stats.demon_barrier_radius
 turn_radius = stats.demon_turn_radius
 is_boss = true
 light = not (is_instance_valid(target) and target.current_form == target.Form.LIGHT)
 sprite.animation_changed.connect(_align)
 _play_move()
 health_bar.update_health(health,stats.max_health)

func prefix() -> String: return "light" if light else "shadow"
func _align() -> void:
 var anim := str(sprite.animation)
 var height := 296.0 if anim.ends_with("move") else 306.0 if anim == "light_attack" else 289.0 if anim == "shadow_attack" else 480.0
 sprite.scale = Vector2.ONE * (178.0/height)
 var texture := sprite.sprite_frames.get_frame_texture(sprite.animation,0)
 sprite.offset = Vector2(-texture.get_width()/2.0,-469 if anim.ends_with("move") else -575)
func _play_move() -> void:
 sprite.speed_scale = 1.0
 sprite.play(prefix()+"_move")
func begin(action: String) -> void:
 is_attacking = true
 hits.clear()
 sprite.flip_h = target.global_position.x > global_position.x
 sprite.speed_scale = 2.0/3.0 if action == "barrier_cast" else 0.5 if action == "roar" else 1.0
 sprite.play(action)
func _physics_process(delta: float) -> void:
 if is_dead or not is_instance_valid(target) or target.is_dead: return
 movement_slow_remaining = maxf(0,movement_slow_remaining-delta)
 if movement_slow_remaining<=0: movement_slow_fraction=0
 form_time -= delta
 cooldown = maxf(0,cooldown-delta)
 skill_one = maxf(0,skill_one-delta)
 skill_two = maxf(0,skill_two-delta)
 if is_attacking: return
 var difference := target.global_position-global_position
 var distance := difference.length()
 if form_time <= 0:
  begin("to_shadow" if light else "to_light")
  if not light:
   turn_warning = load("res://scripts/enemies/demon_ring.gd").new()
   turn_warning.boss = self
   turn_warning.radius = turn_radius
   turn_warning.warning_only = true
   turn_warning.position = position
   get_parent().add_child(turn_warning)
  return
 if skill_one <= 0 and ((light and distance<150) or (not light and distance>300)):
  skill_one = 9
  begin("push" if light else "teleport")
 elif skill_two <= 0:
  skill_two = 10
  begin("barrier_cast" if light else "roar")
  if light:
   ring = load("res://scripts/enemies/demon_ring.gd").new()
   ring.boss = self
   ring.radius = barrier_radius
   ring.position = target.position
   get_parent().add_child(ring)
 elif distance <= (500 if light else 75) and cooldown <= 0:
  cooldown = 2
  combo_empowered = empowered
  if not light: empowered = false
  begin(prefix()+"_attack")
 else:
  velocity = difference.normalized() * (75 if light else 180) if distance > (420 if light else 60) else Vector2.ZERO
  velocity *= 1.0-movement_slow_fraction
  sprite.flip_h = difference.x>0
  _play_move()
  move_and_slide()
  _constrain_to_map()

func once(key: int) -> bool:
 if hits.has(key): return false
 hits[key] = true
 return true
func _frame_changed() -> void:
 if not is_node_ready() or is_dead or not is_attacking: return
 var action := str(sprite.animation)
 var frame := sprite.frame
 if action == "light_attack" and frame>=8 and once(0):
  var direction := (target.global_position-global_position).normalized()
  for degrees in [-37,0,37]:
   var bolt = load("res://scripts/enemies/demon_blade.gd").new()
   bolt.boss = self
   bolt.direction = direction.rotated(deg_to_rad(degrees))
   bolt.position = position+Vector2(0,-35)
   get_parent().add_child(bolt)
 elif action == "shadow_attack":
  for i in range(3):
   if frame >= [5,13,21][i] and once(i) and global_position.distance_to(target.global_position)<=87:
    target.take_damage(([9,12,15] if combo_empowered else [7,9,12])[i] * Expedition.ENEMY_MULTIPLIERS[Expedition.difficulty])
 elif action == "push" and frame>=4 and once(0):
  var direction := (target.global_position-global_position).normalized()
  if direction == Vector2.ZERO: direction = Vector2.LEFT
  target.global_position = global_position+direction*450
  target.global_position = bounds_map.to_global(bounds_map.constrain_point(bounds_map.to_local(target.global_position),16))
 elif action == "teleport" and frame>=4 and once(0):
  global_position = target.global_position+Vector2.RIGHT.rotated(randf()*TAU)*80
  _constrain_to_map()
 elif action == "roar" and frame>=4 and once(0):
  empowered = true
  target.boss_slow_remaining = 3.0

func _animation_finished() -> void:
 var action := str(sprite.animation)
 if is_dead:
  queue_free()
  return
 if action == "to_shadow" or action == "to_light":
  if light: target.boss_stun_remaining = 2.0
  elif global_position.distance_to(target.global_position)<=turn_radius: target.take_damage(10 * Expedition.ENEMY_MULTIPLIERS[Expedition.difficulty])
  if is_instance_valid(turn_warning): turn_warning.queue_free()
  _summon_skeletons()
  light = not light
  form_time = form_interval
  skill_one = 5
  skill_two = 3
  empowered = false
 elif action == "barrier_cast" and is_instance_valid(ring): ring.activate()
 is_attacking = false
 _play_move()

func _summon_skeletons() -> void:
 var rotation := randf() * TAU
 for index in 5:
  var spot := global_position + Vector2.RIGHT.rotated(rotation + TAU * index / 5.0) * 100.0
  var child := get_parent()._spawn("skeleton", spot) as EclipseEnemy
  child._constrain_to_map()
  child.is_attacking = true
  child.sprite.play(&"spawn")

func take_damage(amount: float, shadow_damage: bool = false) -> void:
 super.take_damage(amount,shadow_damage)
 if is_dead:
  sprite.play(prefix()+"_die")
  for effect in get_tree().get_nodes_in_group("demon_effects"):
   if effect.boss == self: effect.queue_free()
