extends Node2D
var boss: Node2D
var radius := 140.0
var warning_only := false
var active := false
var age := 0.0
var previous := Vector2.ZERO
var art: AnimatedSprite2D
func _ready():
 add_to_group("demon_effects")
 z_index = -1
 previous = boss.target.global_position
 art = AnimatedSprite2D.new()
 art.sprite_frames = preload("res://assets/enemies/demon_king/frames.tres")
 art.animation = &"warning" if warning_only else &"barrier"
 art.scale = Vector2(radius*2/239,radius*2/120)
 add_child(art)
 art.play()
func activate():
 active = true
 art.modulate.a = 1.0
 age = 0
 art.frame = art.sprite_frames.get_frame_count(&"barrier")-1
 art.pause()
func _physics_process(delta):
 if not is_instance_valid(boss) or boss.is_dead:
  queue_free()
  return
 var player = boss.target
 if player.is_transforming: return
 age += delta
 if active:
  if age>=6:
   queue_free()
   return
  var was_inside := previous.distance_to(global_position)<radius
  var now_inside = player.global_position.distance_to(global_position)<radius
  var path_point = Geometry2D.get_closest_point_to_segment(global_position,previous,player.global_position)
  if was_inside != now_inside or (not was_inside and path_point.distance_to(global_position)<radius):
   player.global_position = previous
 else:
  art.modulate.a = 0.35+0.6*abs(sin(age*12))
 if warning_only:
  var progress := clampf(float(boss.sprite.frame)/15,0,1)
  art.scale = Vector2(radius*2/337,radius*2/181)*lerpf(0.2,1,progress)
 previous = player.global_position
