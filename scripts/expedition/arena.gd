extends Node2D

const ENCOUNTER := preload("res://scripts/expedition/battle_encounter.gd")
const ENEMY_SCENE := preload("res://scenes/enemies/enemy.tscn")
const SUCCUBUS := preload("res://scripts/enemies/succubus.gd")
const GOLD_THIEF := preload("res://scripts/enemies/gold_thief.gd")
const SPIDER_MATRIARCH := preload("res://scripts/enemies/spider_matriarch.gd")
const SPIDER_EGG := preload("res://scripts/enemies/spider_egg.gd")
const BARBARIAN_TWIN := preload("res://scripts/enemies/barbarian_twin.gd")
const BATTLE_HUD := preload("res://scripts/ui/battle_hud.gd")
const MAP := "res://scenes/expedition/route_map.tscn"
const FIELD := Rect2(40, 107, 1072, 498)
const GOLD := Color("#e5c082")
const TEXT := Color("#e6ded3")
const SPAWN_POINTS := [
	Vector2(230, 216), Vector2(922, 216), Vector2(228, 507),
	Vector2(925, 507), Vector2(578, 200), Vector2(578, 519),
]

@onready var player: EclipsePlayer = $Player
@onready var hud: CanvasLayer = $HUD
var battle_hud: BATTLE_HUD
var progress: ExperienceProgress
var waves: Array = []
var wave_index := -1
var intermission := -1.0
var collecting := false
var finished := false
var initial_experience := 0
var battle_entry_attack_bonus := 0.0
var battle_map: EditableBattleMap
var active_field := FIELD
var follow_camera: BattleFollowCamera

func _ready() -> void:
	if not Expedition.active or not Expedition.node_pending or not Expedition.is_battle(Expedition.current_kind):
		TideTransition.change_scene.bind(MAP).call_deferred()
		return
	MusicManager.set_context(&"combat")
	y_sort_enabled = true
	var warning_layer := CanvasLayer.new()
	warning_layer.layer=80
	add_child(warning_layer)
	var vignette := preload("res://scripts/ui/low_health_vignette.gd").new()
	vignette.player=player
	warning_layer.add_child(vignette)
	progress = player.experience_progress
	progress.level = Expedition.level
	progress.experience = Expedition.experience
	progress.total_experience = Expedition.total_experience
	initial_experience = progress.total_experience
	player.max_health = Expedition.max_health(progress.level)
	# 战斗中金币变化和升级都沿用入场时算出的指环加成。
	battle_entry_attack_bonus = Expedition.battle_entry_attack_bonus()
	player.attack_damage = Expedition.damage(progress.level) + battle_entry_attack_bonus
	player.refresh_skills()
	player.move_speed = Expedition.BASE_SPEED
	player.health = Expedition.health
	player.ranged_damage_multiplier = 0.85 if Expedition.relics.has("stone_bracer") else 1.0
	player.try_revive = Expedition.try_use_revival
	player.experience_efficiency_percent = Expedition.EXPERIENCE_PERCENT[Expedition.difficulty]
	player.experience_attraction_multiplier = 1.0
	player.experience_bonus_percent = 25 if Expedition.relics.has("soul_lantern") else 0
	player.experience_remainder = Expedition.experience_remainder
	var library = load("res://assets/maps/map_library.tres")
	var map_scene: PackedScene = library.map_for(Expedition.current_kind, Expedition.floor_number, Expedition.stage, Expedition.lane)
	if get_tree().has_meta("battle_map_override"):
		map_scene = load(get_tree().get_meta("battle_map_override"))
		get_tree().remove_meta("battle_map_override")
	if map_scene == null:
		push_error("当前节点未分配有效关卡。")
		TideTransition.change_scene.bind(MAP).call_deferred()
		return
	battle_map = map_scene.instantiate() as EditableBattleMap
	add_child(battle_map)
	active_field = battle_map.arena_bounds
	player.global_position = battle_map.get_node("PlayerStart").global_position
	player.global_position = battle_map.to_global(battle_map.constrain_point(battle_map.to_local(player.global_position),16))
	follow_camera = BattleFollowCamera.new()
	follow_camera.name = "FollowCamera"
	add_child(follow_camera)
	if battle_map._background_texture != null:
		follow_camera.strict_world_bounds = true
		var image_rect: Rect2 = battle_map.image_bounds()
		image_rect.position = battle_map.to_global(image_rect.position)
		follow_camera.configure(player,image_rect,battle_map.camera_zoom,battle_map.camera_follow_speed,Vector2.ZERO)
	else:
		follow_camera.configure(player, active_field, battle_map.camera_zoom, battle_map.camera_follow_speed, battle_map.camera_edge_margin)
	var wave_count := battle_map.configured_wave_count(Expedition.current_kind)
	waves = []
	for number in range(wave_count):
		var units: Array = []
		for marker in battle_map.spawn_markers(Expedition.current_kind):
			if marker.wave == number + 1:
				for index in marker.count: units.append(marker.enemy_kind)
		waves.append(units)
	battle_hud = BATTLE_HUD.new()
	battle_hud.name = "BattleHUD"
	hud.add_child(battle_hud)
	battle_hud.bind_player(player)
	player.died.connect(_defeat)
	progress.leveled_up.connect(_level_up)
	add_child(preload("res://scripts/upgrades/upgrade_picker.gd").new())
	if waves.is_empty():
		_victory()
	else:
		_spawn_next_wave()

func _process(delta: float) -> void:
	if not is_instance_valid(progress) or finished or player.is_dead or player.is_transforming:
		return
	player.global_position = battle_map.to_global(battle_map.constrain_point(battle_map.to_local(player.global_position),16))
	if collecting:
		var orbs := get_tree().get_nodes_in_group("experience_pickups")
		for node in orbs:
			var orb := node as ExperienceOrb
			orb.attracted = true
		if orbs.is_empty():
			_victory()
		return
	if not get_tree().get_nodes_in_group("enemies").is_empty():
		return
	if wave_index == waves.size() - 1:
		collecting = true
		return
	if intermission < 0.0:
		intermission = 1.15
	intermission -= delta
	if intermission <= 0.0:
		_spawn_next_wave()

func _spawn_next_wave() -> void:
	intermission = -1.0
	wave_index += 1
	var twins: Array[BARBARIAN_TWIN] = []
	for marker in battle_map.spawn_markers(Expedition.current_kind):
		if marker.wave != wave_index + 1:
			continue
		for spot in marker.spawn_positions():
			var enemy := _spawn(marker.enemy_kind, spot)
			if enemy is BARBARIAN_TWIN:
				twins.append(enemy)
	if twins.size() == 2:
		twins[0].partner = twins[1]
		twins[1].partner = twins[0]

func _spawn(kind: String, spot: Vector2, origin: Vector2 = Vector2.INF) -> EclipseEnemy:
	var is_boss := kind == "boss"
	var is_twin := kind in ["barbarian_berserker", "barbarian_shaman"]
	var enemy := ENEMY_SCENE.instantiate() as EclipseEnemy
	if kind in ["invader", "shadow_hunter"]:
		enemy.set_script(preload("res://scripts/enemies/opposite_form_enemy.gd"))
	elif kind == "demon_king":
		enemy.set_script(preload("res://scripts/enemies/demon_king.gd"))
	elif kind == "spider_matriarch":
		enemy.set_script(SPIDER_MATRIARCH)
		enemy.connect("offspring_requested", _spawn)
	elif kind == "spider_egg":
		enemy.set_script(SPIDER_EGG)
		enemy.set("launch_origin", origin)
		enemy.connect("offspring_requested", _spawn)
	elif kind == "succubus":
		enemy.set_script(SUCCUBUS)
	elif kind == "gold_thief":
		enemy.set_script(GOLD_THIEF)
		enemy.connect("caught", _award_thief_bounty)
	elif is_twin:
		enemy.set_script(BARBARIAN_TWIN)
		enemy.set("ranged_twin", kind == "barbarian_shaman")
	var stats := ENCOUNTER.stats_for(kind).duplicate() as EnemyStats
	var floor_scale := 1.0 + 0.13 * (Expedition.floor_number - 1)
	var hard := Expedition.current_kind == Expedition.Kind.ELITE
	stats.max_health *= floor_scale * (1.25 if hard else 1.0)
	stats.damage *= floor_scale * (1.25 if hard else 1.0)
	stats.ranged_damage *= floor_scale * (1.25 if hard else 1.0)
	if is_boss:
		stats.display_name = ENCOUNTER.BOSS_NAME
		stats.max_health *= 2.2
		stats.damage *= 1.30
		stats.visual_scale *= 1.32
		stats.attack_range += 15.0
		stats.body_radius += 7.0
		stats.experience_reward = 40 + Expedition.floor_number * 4
		enemy.modulate = Color("#ffd6bd")
	enemy.is_boss = is_boss or is_twin or kind in ["spider_matriarch", "demon_king"]
	enemy.stats = stats
	enemy.position = spot
	add_child(enemy)
	return enemy

func _award_thief_bounty(amount: int) -> void:
	Expedition.gold += amount

func _level_up(new_level: int) -> void:
	Expedition.pending_upgrades += 1
	var bonus := Expedition.max_health(new_level) - player.max_health
	player.max_health += bonus
	player.restore_health(bonus)
	player.attack_damage = Expedition.damage(new_level) + battle_entry_attack_bonus
	battle_hud.update_health(player.health, player.max_health)

func _victory() -> void:
	finished = true
	progress.add_experience(int(Expedition.relic_modifier("victory_experience")))
	Expedition.experience_remainder = player.experience_remainder
	if Expedition.floor_number == 3 and Expedition.current_kind == Expedition.Kind.BOSS:
		Expedition.health = player.health
		Expedition.level = progress.level
		Expedition.experience = progress.experience
		Expedition.total_experience = progress.total_experience
		Expedition.won = true
		Expedition.active = false
		Expedition.node_pending = false
		Expedition.delete_save()
		player.lock_combat()
		TideTransition.change_scene("res://scenes/expedition/journey_result.tscn")
		return
	Expedition.win_battle(player.health, progress, true)
	player.lock_combat()
	player.set_shield(0)
	TideTransition.change_scene("res://scenes/expedition/battle_rewards.tscn")

func _defeat() -> void:
	finished = true
	Expedition.lose_battle(progress)
	Expedition.delete_save()
	TideTransition.change_scene("res://scenes/expedition/journey_result.tscn")

func _draw() -> void:
	if is_instance_valid(battle_map):
		return
	draw_rect(Rect2(0, 0, 1152, 648), Color("#141721"))
	draw_rect(FIELD, Color("#252839"))
	draw_rect(FIELD, Color("#75604c"), false, 2.0)
	for x in range(74, 1100, 48):
		draw_line(Vector2(x, FIELD.position.y), Vector2(x, FIELD.end.y), Color("#2e3144"))
	for y in range(131, 600, 48):
		draw_line(Vector2(FIELD.position.x, y), Vector2(FIELD.end.x, y), Color("#2e3144"))
	var center := FIELD.get_center()
	draw_arc(center, 147.0, 0.0, TAU, 96, Color("#424054"), 1.0, true)
	draw_arc(center, 164.0, 0.0, TAU, 96, Color("#424054"), 1.0, true)

func _result(title: String, message: String, action: String) -> void:
	MusicManager.set_context(&"non_combat")
	player.lock_combat()
	player.set_shield(0.0)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.05, 0.08, 0.76)
	dim.size = Vector2(1152, 648)
	hud.add_child(dim)
	var card := PanelContainer.new()
	card.position = Vector2(346, 171)
	card.size = Vector2(460, 306)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#272128")
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 23
	style.content_margin_bottom = 23
	card.add_theme_stylebox_override("panel", style)
	dim.add_child(card)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 16)
	card.add_child(contents)
	for value in [[title, 32, GOLD], [message, 18, TEXT]]:
		var label := Label.new()
		label.text = value[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", value[1])
		label.add_theme_color_override("font_color", value[2])
		if value[1] == 18:
			label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		contents.add_child(label)
	var button := Button.new()
	button.text = action
	button.custom_minimum_size.y = 44
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(func(): TideTransition.change_scene(MAP))
	contents.add_child(button)
	button.grab_focus()
