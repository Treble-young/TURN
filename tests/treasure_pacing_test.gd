extends SceneTree
func _initialize() -> void: check.call_deferred()
func capture(file: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://output/event-ui/"+file+".png")
func prepare(e, items: Array[String]) -> void:
	e.current_kind = e.Kind.WISH
	e.node_pending = true
	e.offers.assign(items)

func check() -> void:
	var e = root.get_node("Expedition")
	e.start_run(4)
	e.maps[0][0][0] = e.Kind.WISH
	assert(e.enter_node(0,0) and e.offers.size() == 2 and e.offers[0] != e.offers[1])
	e.start_run(4)
	var progress = load("res://scripts/characters/experience_progress.gd").new()
	for level in range(1,25):
		progress.level = level
		assert(progress.experience_required() == 15 + 7*(level-1) + (level-1)*(level-2)/2)
	progress.level = 1
	progress.add_experience(37)
	assert(progress.level == 3 and progress.experience == 0)
	progress.free()
	var player = load("res://scenes/characters/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	assert(player.form_duration == 15 and player.form_remaining == 15)
	player.current_form = player.Form.LIGHT
	assert(player.skill_form_duration() == 15)
	e.upgrades = {"light_long":2}
	assert(player.skill_form_duration() == 19)
	e.upgrades.clear()
	player.queue_free()
	prepare(e,["blade","coin"])
	e.health = 20
	assert(e.take_all_treasure() and not e.take_all_treasure())
	assert(e.health == 14 and e.max_health() == 94 and e.relics.has("blade") and e.relics.has("coin"))
	assert(e.max_health(2) == 98)
	prepare(e,["heart","blood_rose"])
	assert(e.take_all_treasure() and e.health == e.max_health() and e.max_health() == 100)
	e.start_run(4)
	assert(e.max_health() == 100 and e.sacrificed_max_health == 0)
	prepare(e,["blade","coin"])
	e.health = 6
	assert(not e.take_all_treasure() and e.relics.is_empty() and e.max_health() == 100)
	e.health = 100
	e.complete_wish("coin")
	assert(e.relics.size() == 1 and e.health == 100 and e.max_health() == 100)
	prepare(e,["gold_ring","phoenix_feather"])
	change_scene_to_file("res://scenes/events/story_event.tscn")
	await scene_changed
	var view = current_scene
	assert(view.event.title == "秘藏之地" and view.event.background_texture().resource_path.ends_with("treasure_chest.png"))
	assert(view.choices.get_child_count() == 3)
	await capture("treasure-event")
	view._treasure_all()
	assert(not e.node_pending and e.health == 94 and e.max_health() == 94)
	await capture("treasure-event-result")
	e.start_run(4)
	e.current_kind = e.Kind.BATTLE
	e.node_pending = true
	set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
	change_scene_to_file("res://scenes/expedition/arena.tscn")
	await scene_changed
	var arena = current_scene
	arena.set_process(false)
	arena.player.set_physics_process(false)
	arena._victory()
	await scene_changed
	await create_timer(0.55).timeout
	var rewards = current_scene
	assert(rewards.next_button.get_theme_stylebox("focus") is StyleBoxTexture)
	rewards._continue()
	assert(rewards.leave_confirmation.get_child(1).texture.resource_path.ends_with("confirmation_panel.png"))
	await capture("rewards-confirmation-new")
	rewards._cancel_leave()
	await capture("rewards-continue-focus")
	print("PASS: 15-second forms, XP curve through level 25, treasure single/both/cost/low HP/healing/reset, event UI, supplied confirmation and textured button focus")
	current_scene.queue_free()
	await process_frame
	for sound in root.get_node("MusicManager").get_children():
		if sound is AudioStreamPlayer:
			sound.stop()
			sound.stream = null
	quit()
