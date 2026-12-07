extends Node2D
var actor: Node2D
var stun: AnimatedSprite2D
func _ready() -> void:
	actor = get_parent()
	z_index = 100
	stun = AnimatedSprite2D.new()
	stun.sprite_frames = preload("res://assets/ui/status/stun_frames.tres")
	stun.scale = Vector2.ONE*0.18
	add_child(stun)
	stun.play(&"stun")
	_update()
func _process(_delta: float) -> void: _update()
func _update() -> void:
	var player := actor.is_in_group("player")
	var duration: float = actor.boss_stun_remaining if player else actor.stun_remaining
	visible = not actor.is_dead and duration>0
	position = Vector2(0,-130) if player else Vector2(0,actor.health_bar.position.y-22) if actor.health_bar != null else Vector2(0,-150)
