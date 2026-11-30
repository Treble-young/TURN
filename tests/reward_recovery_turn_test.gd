extends SceneTree
func _initialize() -> void: check.call_deferred()
func capture(file: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/"+file+".png")
func check() -> void:
	var e = root.get_node("Expedition")
	e.start_run(8)
	for pair in [[76,1],[75,2],[51,2],[50,3],[26,3],[25,4],[1,4]]:
		e.health = pair[0]
		assert(e.battle_recovery_amount()==pair[1])
	e.current_kind = e.Kind.BATTLE
	e.node_pending = true
	e.health = 50
	set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
	change_scene_to_file("res://scenes/expedition/arena.tscn")
	await scene_changed
	var arena = current_scene
	arena.set_process(false)
	var p = arena.player
	p.set_physics_process(false)
	p.current_form = p.Form.LIGHT
	p.facing_right = false
	p.is_charging = true
	p.is_attacking = true
	p.charge_time = 1.1
	p._play_animation(&"attack")
	p.sprite.set_frame_and_progress(5,0.3)
	p.sprite.pause()
	p._turn_charge(1)
	assert(p.facing_right and p.sprite.animation==&"attack_right" and p.sprite.frame==5 and not p.sprite.is_playing() and p.charge_time==1.1)
	p._turn_charge(-1)
	assert(not p.facing_right and p.sprite.animation==&"attack_left" and p.sprite.frame==5)
	p.is_charging = false
	p.is_attacking = false
	arena._victory()
	var reward = arena.get_child(arena.get_child_count()-1)
	# Explicitly cover the maximum 4-card layout.
	e.battle_rewards.relic = "blade"
	e.battle_rewards.relic_claimed = false
	e.pending_upgrades = 1
	reward._refresh()
	await capture("reward-four-cards")
	assert(reward.card_views.size()==4)
	reward._recovery()
	assert(e.health==53 and not e.claim_battle_recovery())
	reward._gold()
	reward._relic()
	reward._upgrade()
	var picker = reward.picker
	picker._choose(e.upgrade_choices[0])
	assert(reward.card_views.is_empty() and not reward.all_received.visible)
	await create_timer(0.6).timeout
	assert(reward.all_received.visible and not reward.next_button.disabled)
	await capture("reward-all-received")
	# No relic/upgrade/full-health placeholders.
	e.battle_rewards = {"gold":6,"gold_claimed":false,"relic":"","relic_claimed":true,"recovery_claimed":false}
	e.health = e.max_health()
	reward._refresh()
	assert(reward.card_views.size()==1 and reward.card_views.has("gold"))
	print("PASS: charge turning preserves frame/time/pause; strict recovery thresholds and one-use claim; 4-card layout; absent reward hiding; bounce-fade completion and all-received state")
	for player in root.get_node("MusicManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	quit()
