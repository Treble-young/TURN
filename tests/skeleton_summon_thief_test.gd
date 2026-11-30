extends SceneTree

class TestBounds extends Node2D:
	var arena_bounds := Rect2(0, 0, 1000, 800)

func _initialize() -> void: check.call_deferred()

func enemy(kind: String, pos: Vector2):
	var unit = load("res://scenes/enemies/enemy.tscn").instantiate()
	unit.stats = load("res://assets/enemies/" + kind + ".tres")
	unit.position = pos
	root.add_child(unit)
	unit.set_physics_process(false)
	return unit

func summon(unit) -> void:
	unit._begin_special(&"summon")
	unit.sprite.frame = 4
	unit._animation_finished()
	for child in get_nodes_in_group("enemies"): child.set_physics_process(false)

func check() -> void:
	var e = root.get_node("Expedition")
	e.start_run(14)
	var bounds := TestBounds.new()
	bounds.add_to_group("battle_bounds")
	root.add_child(bounds)
	var player = load("res://scenes/characters/player.tscn").instantiate()
	root.add_child(player)
	player.position = Vector2(700, 500)
	player.set_physics_process(false)
	var skeleton = enemy("skeleton", Vector2(100, 300))
	var move_scale: float = skeleton.sprite.scale.y
	var foot: float = (skeleton.sprite.offset.y + 376.0) * move_scale
	skeleton.sprite.play(&"attack")
	assert(is_equal_approx(skeleton.sprite.scale.y * 252, move_scale * 313))
	assert(is_equal_approx((skeleton.sprite.offset.y + 355) * skeleton.sprite.scale.y, foot))
	skeleton.sprite.play(&"move")
	assert(skeleton.sprite.scale.y == move_scale and skeleton.sprite.offset == skeleton.stats.frame_origin)
	var necro = enemy("necromancer", Vector2(200, 300))
	for i in range(5): summon(necro)
	assert(necro.summoned_count == 9)
	necro.summon_cooldown = 0
	necro._process_special(0)
	assert(necro.spell != &"summon" or necro.sprite.animation != &"summon")
	for child in get_nodes_in_group("enemies"):
		if child != skeleton and child.stats.frames_path.ends_with("skeleton_frames.tres"): child.queue_free()
	await process_frame
	summon(necro)
	assert(necro.summoned_count == 9)
	var second = enemy("necromancer", Vector2(200, 600))
	second.stats.summon_limit = 4
	summon(second)
	summon(second)
	assert(second.summoned_count == 4 and necro.summoned_count == 9)
	var thief = load("res://scenes/enemies/enemy.tscn").instantiate()
	thief.set_script(load("res://scripts/enemies/gold_thief.gd"))
	thief.stats = load("res://assets/enemies/gold_thief.tres")
	thief.position = Vector2(450, 300)
	root.add_child(thief)
	thief.set_physics_process(false)
	assert(thief.position == Vector2(450, 300) and is_equal_approx(thief.travel_direction.length(), 1))
	assert(thief.collision_mask == 4)
	var wall := StaticBody2D.new()
	wall.collision_layer = 4
	wall.position = Vector2(500, 300)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 200)
	shape.shape = rect
	wall.add_child(shape)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	thief.travel_direction = Vector2.RIGHT
	thief._physics_process(0.3)
	assert(thief.position.x < 500 and thief.travel_direction.x < 0 and thief.sprite.animation == &"turn")
	thief._animation_finished()
	thief.position = Vector2(16, 500)
	thief.travel_direction = Vector2.LEFT
	thief._physics_process(0.1)
	assert(thief.position.x >= 15 and thief.travel_direction.x > 0 and not thief.is_queued_for_deletion())
	var bounty := [0]
	thief.caught.connect(func(amount: int): bounty[0] += amount)
	thief.take_damage(9999)
	thief.take_damage(9999)
	assert(bounty[0] == 4)
	print("PASS: skeleton attack size/foot anchoring/reset; cumulative per-necromancer cap/partial batch/death persistence; thief obstacle and boundary bounce, spawn position, one-time 4 gold")
	for child in root.get_children():
		if child not in [root.get_node("Settings"), e, root.get_node("MusicManager"), root.get_node("TideTransition")]: child.queue_free()
	for sound in root.get_node("MusicManager").get_children():
		if sound is AudioStreamPlayer:
			sound.stop()
			sound.stream = null
	await process_frame
	quit()
