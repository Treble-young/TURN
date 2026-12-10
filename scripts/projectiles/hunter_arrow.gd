extends "res://scripts/projectiles/shaman_bolt.gd"
func _ready() -> void:
 super._ready()
 speed=640
 add_to_group("hunter_arrows")
 sprite.scale=Vector2.ONE*.18
 sprite.position.y=0
 sprite.rotation=(destination-global_position).angle()+PI
