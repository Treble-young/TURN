extends SceneTree
func _initialize() -> void: check.call_deferred()
func capture(file: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://output/event-ui/"+file+".png")
func check() -> void:
	var e = root.get_node("Expedition")
	e.start_run(4)
	for id in e.ITEMS: assert(e.can_receive_relic(id) and not e._award_item(id).is_empty())
	assert(e.used_relic_slots() == e.ITEMS.size())
	e._award_item("blood_rose")
	assert(not e.can_receive_relic("blood_rose"))
	var inventory := VBoxContainer.new()
	root.add_child(inventory)
	load("res://scripts/ui/relic_slots.gd").populate(inventory)
	assert(inventory.get_child(1).get_child_count() == e.ITEMS.size())
	e.current_kind = e.Kind.REST
	e.node_pending = true
	e.experience = 15
	e.health = 50
	assert(e.study_swordsmanship() and not e.study_swordsmanship())
	assert(e.level == 2 and e.experience == 18 and e.total_experience == 18 and e.pending_upgrades == 1 and e.health == 50)
	inventory.queue_free()
	await process_frame
	e.start_run(4)
	e.current_kind = e.Kind.BATTLE
	e.node_pending = true
	set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
	change_scene_to_file("res://scenes/expedition/arena.tscn")
	await scene_changed
	var arena = current_scene
	arena.set_process(false)
	arena.player.set_physics_process(false)
	arena._spawn("goblin",Vector2(500,400))
	var enemy = get_nodes_in_group("enemies").back()
	for unit in get_nodes_in_group("enemies"): unit.set_physics_process(false)
	assert(enemy.health_bar != null and enemy.health_bar.visible)
	enemy.take_damage(1,true)
	assert(enemy.health_bar.fraction < 1)
	assert(get_nodes_in_group("damage_numbers").any(func(number): return number.ink == Color("#c18aff")))
	enemy.take_damage(1,false)
	assert(get_nodes_in_group("damage_numbers").any(func(number): return number.ink == Color("#ffe069")))
	await capture("combat-ui-restored")
	arena._victory()
	await scene_changed
	await create_timer(0.55).timeout
	var reward = current_scene
	e.battle_rewards.relic = "gold_ring"
	e.battle_rewards.relic_claimed = false
	e.pending_upgrades = 2
	e.health = 50
	e.battle_rewards.recovery_claimed = false
	reward._refresh()
	assert(not reward.next_button.disabled)
	var relic_card = reward.card_views.relic
	var labels = relic_card.find_children("*","Label",true,false)
	assert(labels.any(func(label): return label.text == e.ITEMS.gold_ring.name))
	assert(labels.any(func(label): return label.text == e.ITEMS.gold_ring.effect))
	assert(not reward.cards.find_children("*","Button",true,false).any(func(button): return button.text == "放弃此遗物"))
	await capture("rewards-relic-heading")
	var old_gold: int = e.gold
	reward._continue()
	assert(is_instance_valid(reward.leave_confirmation))
	assert(reward.leave_confirmation.find_children("*","Label",true,false)[0].text == "尚有未领取的奖励，确认离开？")
	await capture("rewards-leave-confirmation")
	reward._cancel_leave()
	assert(not is_instance_valid(reward.leave_confirmation) and e.gold == old_gold and e.pending_upgrades == 2)
	reward._upgrade()
	assert(paused and reward.picker.choosing)
	await capture("upgrade-parchment-cards")
	reward.picker._choose(e.upgrade_choices[0])
	reward.picker._choose(e.upgrade_choices[0])
	assert(not paused and e.pending_upgrades == 0)
	reward._gold()
	assert(e.gold > old_gold)
	e.pending_upgrades = 1
	reward._refresh()
	reward._continue()
	reward._leave()
	await scene_changed
	assert(e.gold > old_gold and e.relics.is_empty() and e.pending_upgrades == 0 and e.upgrade_choices.is_empty())
	assert(e.battle_rewards.gold_claimed and e.battle_rewards.relic_claimed and e.battle_rewards.recovery_claimed)
	print("PASS: live arena HP/numbers, distinct relics and inventory count, rest XP/level/one-use, reward heading/skip removal, cancel/confirm leaving, parchment upgrades and multi-pick")
	current_scene.queue_free()
	for sound in root.get_node("MusicManager").get_children():
		if sound is AudioStreamPlayer:
			sound.stop()
			sound.stream = null
	await process_frame
	quit()
