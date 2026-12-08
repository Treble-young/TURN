extends Node2D
var boss: Node2D
var direction := Vector2.RIGHT
var remaining := 900.0
func _ready():
 add_to_group("demon_effects")
 var sprite := Sprite2D.new()
 sprite.texture = preload("res://assets/projectiles/light_blade_enhanced.png")
 sprite.scale = Vector2.ONE*0.09
 sprite.rotation = direction.angle()
 add_child(sprite)
func _physics_process(delta):
 if not is_instance_valid(boss) or boss.is_dead:
  queue_free()
  return
 if boss.target.is_transforming: return
 var previous := global_position
 var step = 480*delta
 global_position += direction*step
 remaining -= step
 var closest := Geometry2D.get_closest_point_to_segment(boss.target.global_position+Vector2(0,-25),previous,global_position)
 if closest.distance_to(boss.target.global_position+Vector2(0,-25))<35:
  boss.target.take_damage(10 * Expedition.ENEMY_MULTIPLIERS[Expedition.difficulty],true)
  queue_free()
 if remaining <= 0: queue_free()
