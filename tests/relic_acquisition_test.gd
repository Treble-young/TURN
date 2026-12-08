extends SceneTree

const LAKE := "res://assets/events/witch_lake.tres"
const CHURCH := "res://assets/events/church.tres"
const ARENA := "res://scenes/expedition/arena.tscn"
const MAP := "res://scenes/maps/levels/f1_level_01.tscn"
const EVENT_VIEW := "res://scenes/events/story_event.tscn"

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var expedition := root.get_node("Expedition")
	check_lake(expedition)
	check_acquisition(expedition)
	check_save_history(expedition)
	await check_gold_attack(expedition)
	await check_empty_treasure(expedition)
	print("PASS: lake odds and retries, once-per-run ownership, save compatibility, coins, health, removed shield relics, entry attack and exhausted treasure")
	for child in root.get_node("MusicManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	unload_current_scene()
	await process_frame
	quit()

func check_lake(expedition: Node) -> void:
	expedition.start_run(4)
	expedition.current_kind = expedition.Kind.ENCOUNTER
	expedition.node_pending = true
	expedition.event_followup = load(LAKE)
	expedition.gold = 100
	var toss: StoryEventChoice = expedition.current_story_event().choices[0]
	assert(toss.gold_cost == 1 and is_equal_approx(1.0 / toss.reward_chance, 7.0))
	var dice: RandomNumberGenerator = expedition.rng
	for seed_value in 100:
		dice.seed = seed_value
		if dice.randf() >= toss.reward_chance:
			dice.seed = seed_value
			break
	assert(expedition.choose_event(0))
	assert(expedition.relics.is_empty() and expedition.gold == 99 and expedition.node_pending)
	assert(expedition.current_story_event().event_id == "witch_lake")
	while expedition.current_story_event().event_id == "witch_lake" and expedition.gold > 0:
		assert(expedition.choose_event(0))
	assert(expedition.relics.size() == 1)
	assert(expedition.current_story_event().event_id == "witch_lake_rewarded")
	assert(expedition.current_story_event().choices.size() == 1)
	assert(expedition.choose_event(0) and not expedition.node_pending)

func check_acquisition(expedition: Node) -> void:
	expedition.start_run(3)
	assert(not expedition.ITEMS.has("fine_soft_armor") and not expedition.ITEMS.has("eclipse_shield"))
	expedition._award_item("blade")
	expedition._award_item("blade")
	assert(expedition.relics.blade == 1 and expedition.damage(1) == 26.0)
	expedition.health = 50.0
	expedition.current_kind = expedition.Kind.SHOP
	expedition.node_pending = true
	expedition.gold = 100
	expedition.offers.assign(["red_jade", "blade"])
	assert(not expedition.buy("blade") and expedition.gold == 100)
	assert(expedition.buy("red_jade"))
	assert(expedition.max_health() == 120.0 and expedition.health == 60.0)
	expedition._award_item("red_jade")
	assert(expedition.health == 60.0)
	var ui = load("res://scripts/expedition/expedition_ui.gd")
	assert(ui.relic_icon("red_jade") != null and ui.relic_icon("gold_ring") != null)
	expedition.current_kind = expedition.Kind.WISH
	expedition.offers.assign(["red_jade"])
	expedition.complete_wish("red_jade")
	assert(expedition.node_pending and expedition.used_relic_slots() == 2)
	expedition.battle_rewards = {"relic": "blade", "relic_claimed": false}
	assert(not expedition.claim_battle_relic())

	expedition.current_kind = expedition.Kind.ENCOUNTER
	expedition.event_followup = load(CHURCH)
	assert(expedition.exchange_event_relic(0, "blade"))
	assert(not expedition.relics.has("blade") and not expedition.can_receive_relic("blade"))
	assert(expedition.damage(1) == 18.0)

	expedition.start_run(3)
	assert(expedition.can_receive_relic("blade") and expedition.can_receive_relic("red_jade"))
	expedition._award_item("phoenix_feather")
	expedition._award_item("coin")
	expedition._award_item("victory_badge")
	expedition.current_kind = expedition.Kind.BATTLE
	expedition.node_pending = true
	assert(expedition.try_use_revival())
	assert(not expedition.relics.has("phoenix_feather") and not expedition.can_receive_relic("phoenix_feather"))
	var progress := ExperienceProgress.new()
	expedition.win_battle(100.0, progress, true)
	assert(expedition.battle_rewards.gold == 11) # ceil((3 + 6) × 1.2)
	progress.free()

func check_save_history(expedition: Node) -> void:
	var original_path: String = expedition.SAVE_PATH
	expedition.SAVE_PATH = "res://.godot/relic-acquisition-%d.save" % Time.get_ticks_usec()
	expedition.start_run(3)
	expedition._award_item("blade")
	expedition.current_kind = expedition.Kind.ENCOUNTER
	expedition.node_pending = true
	expedition.event_followup = load(CHURCH)
	assert(expedition.exchange_event_relic(0, "blade"))
	assert(expedition.save_checkpoint())
	expedition.start_run(3)
	assert(expedition.can_receive_relic("blade"))
	assert(expedition.load_checkpoint())
	assert(not expedition.can_receive_relic("blade") and not expedition.relics.has("blade"))

	var file := FileAccess.open(expedition.SAVE_PATH, FileAccess.READ)
	var legacy_save: Dictionary = file.get_var(false)
	file.close()
	legacy_save.erase("acquired_relics")
	legacy_save["relics"] = {"heart": 2, "eclipse_shield": 1}
	legacy_save["health"] = 124.0
	legacy_save["revival_spent"] = true
	file = FileAccess.open(expedition.SAVE_PATH, FileAccess.WRITE)
	file.store_var(legacy_save)
	file.close()
	assert(expedition.load_checkpoint())
	assert(expedition.relics == {"heart": 1})
	assert(expedition.health == 112.0 and expedition.max_health() == 112.0)
	assert(not expedition.can_receive_relic("heart") and not expedition.can_receive_relic("phoenix_feather"))
	expedition.delete_save()
	expedition.SAVE_PATH = original_path

func check_gold_attack(expedition: Node) -> void:
	expedition.start_run(4)
	expedition._award_item("gold_ring")
	expedition.gold = 43
	expedition.current_kind = expedition.Kind.BATTLE
	expedition.node_pending = true
	set_meta("battle_map_override", MAP)
	change_scene_to_file(ARENA)
	await scene_changed
	var arena = current_scene
	arena.set_process(false)
	arena.player.set_physics_process(false)
	assert(is_equal_approx(arena.player.attack_damage, 22.3))
	arena._award_thief_bounty(30)
	arena.progress.add_experience(arena.progress.experience_required())
	assert(is_equal_approx(arena.player.attack_damage, 24.3))
	assert(is_equal_approx(arena.player.form_attack_damage(false), 24.3 + arena.player.light_base_damage_bonus))
	assert(expedition.damage(2) == 20.0)
	set_meta("battle_map_override", MAP)
	change_scene_to_file(ARENA)
	await scene_changed
	assert(is_equal_approx(current_scene.player.attack_damage, 25.3))

func check_empty_treasure(expedition: Node) -> void:
	expedition.start_run(4)
	for id: String in expedition.ITEMS:
		expedition._award_item(id)
	assert(expedition._roll_item().is_empty())
	expedition.current_kind = expedition.Kind.ENCOUNTER
	expedition.node_pending = true
	expedition.event_followup = load(LAKE)
	assert(not expedition.can_choose_event(0) and expedition.can_choose_event(1))
	expedition.event_followup = load(CHURCH)
	assert(not expedition.can_choose_event(0))
	assert(not expedition.exchange_event_relic(0, "blade") and expedition.relics.has("blade"))
	expedition.maps[0][0][0] = expedition.Kind.WISH
	expedition.node_pending = false
	assert(expedition.enter_node(0, 0) and expedition.offers.is_empty())
	change_scene_to_file(EVENT_VIEW)
	await scene_changed
	assert(current_scene.choices.get_child_count() == 1)
	current_scene.choices.get_child(0).pressed.emit()
	assert(not expedition.node_pending)
