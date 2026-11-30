extends SceneTree

func _initialize() -> void: check.call_deferred()

func check() -> void:
	var e = root.get_node("Expedition")
	e.start_run(10)
	var event = load("res://assets/events/priest_covenant.tres")
	assert(event.background_id == 13 and event.npc_name == "牧师" and event.portrait != null)
	for floor_number in range(1, 6):
		assert(event.available_on(floor_number) == (floor_number <= 4))
	var catalog = load("res://assets/events/catalog.tres")
	assert(catalog.events.has(event))
	e.current_kind = e.Kind.ENCOUNTER
	e.node_pending = true
	e.event_followup = event
	e.health = 50
	assert(e.choose_event(0) and e.health == 80 and not e.node_pending)
	e.node_pending = true
	e.health = 90
	assert(e.choose_event(0) and e.health == 100)
	e.node_pending = true
	assert(e.choose_event(1) and e.relics.has("sun_covenant"))
	e.node_pending = true
	assert(not e.can_choose_event(1))
	assert(e._item_roll_weight("sun_covenant", false) == 0)
	var p = load("res://scenes/characters/player.tscn").instantiate()
	root.add_child(p)
	p.set_physics_process(false)
	assert(p.form_attack_damage(false) == 56 and p.form_attack_damage(true) == 9)
	p.current_form = p.Form.LIGHT
	p.charge_time = p.max_charge_time
	p._release_light_swing()
	assert(p._light_shot_damage == 168)
	p.attack_damage += 6
	assert(p.form_attack_damage(false) == 68 and p.form_attack_damage(true) == 12)
	e.relics.clear()
	p.attack_damage = 18
	assert(p.form_attack_damage(false) == 28 and p.form_attack_damage(true) == 18)
	e.relic_capacity = 0
	assert(not e.can_choose_event(1) and e.can_choose_event(0))
	e.start_run(10)
	assert(not e.relics.has("sun_covenant"))
	var pause = load("res://scripts/ui/pause_menu.gd").new()
	root.add_child(pause)
	var paper = pause.panel.get_child(1).get_child(0)
	assert(paper.texture.resource_path == "res://assets/ui/parchment/esc_panel.png")
	if DisplayServer.get_name() != "headless":
		e.current_kind = e.Kind.ENCOUNTER
		e.node_pending = true
		e.event_followup = event
		change_scene_to_file("res://scenes/events/story_event.tscn")
		await scene_changed
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://output/event-ui/priest-covenant.png")
		pause.pause_game()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://output/event-ui/esc-panel.png")
		pause.resume_game()
	print("PASS: priest floor eligibility, catalog, heal/cap, unique event-only relic/capacity/reset; light +10, form multipliers and charged damage; ESC texture")
	p.queue_free()
	pause.queue_free()
	if current_scene != null: current_scene.queue_free()
	await process_frame
	for player in root.get_node("MusicManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	await process_frame
	quit()
