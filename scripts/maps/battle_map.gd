@tool
class_name EditableBattleMap
extends Node2D

@export var arena_bounds := Rect2(40, 107, 1072, 498):
	set(value):
		arena_bounds = value
		if is_instance_valid(background_art): background_art.queue_redraw()
		queue_redraw()
@export_enum("常规交锋", "强敌试炼", "宿命对决") var test_battle_type: int = 0
@export var preview_texture: Texture2D
@export var show_placeholder_grid: bool = true
@export_group("关卡背景")
## 选择0即可恢复原TileMap；图片模式保留地砖和场景数据。
@export_enum("TileMap（原地图）", "沼泽", "异化之地", "熔岩", "森林", "营地", "洞窟", "遗迹", "雪地", "自定义图片") var background_style: int = 4:
	set(value):
		background_style = value
		_apply_background_mode()
@export var custom_background: Texture2D:
	set(value):
		custom_background = value
		_apply_background_mode()
## 图片超出可行走边界的范围，供镜头跟随时显示。
@export var background_padding := Vector2(180,200):
	set(value):
		background_padding = value
		if is_instance_valid(background_art): background_art.queue_redraw()
		queue_redraw()
## 图片和可行走边界围绕地图中心同步缩放。
@export_range(0.5,3.0,0.05) var image_map_scale: float = 1.25:
	set(value):
		image_map_scale = value
		if is_instance_valid(background_art): background_art.queue_redraw()
		queue_redraw()
## 图片地图采用椭圆边界，TileMap模式仍沿用原矩形边界。
@export var elliptical_boundary := true:
	set(value):
		elliptical_boundary = value
		queue_redraw()
## 相对于完整背景图片的可行走区域（障碍物内沿）。
@export var ellipse_region := Rect2(0.08,0.15,0.84,0.72):
	set(value):
		ellipse_region = value
		queue_redraw()
const BACKGROUND_NAMES := ["", "swamp", "corruption", "lava", "forest", "camp", "cave", "ruins", "snow"]
var _tile_states: Dictionary = {}
var _prop_visible := true
var _collision_states: Dictionary = {}
var _background_texture: Texture2D

@export_group("Camera")
## Zoom > 1 enlarges the world; zoom < 1 shows more of a large map.
@export_range(0.25, 4.0, 0.05) var camera_zoom: float = 1.0
## Zero means instant tracking; larger values follow more quickly.
@export_range(0.0, 20.0, 0.5) var camera_follow_speed: float = 8.0
## 相机可越出战斗边界的距离；不改变角色和敌人的可行走区域。
@export var camera_edge_margin := Vector2(120, 180)

var background_art: Node2D
var placeholder: Node2D

func _ready() -> void:
	add_to_group("battle_bounds")
	background_art = Node2D.new()
	background_art.name = "ImageBackground"
	background_art.z_index = -100
	add_child(background_art)
	background_art.draw.connect(_draw_background)
	_apply_background_mode()
	placeholder = Node2D.new()
	placeholder.name = "EmptyMapPlaceholder"
	placeholder.z_index = -100
	add_child(placeholder)
	placeholder.draw.connect(_draw_placeholder)
	for child in get_children():
		if child is TileMapLayer: child.changed.connect(placeholder.queue_redraw)
	if not Engine.is_editor_hint() and get_tree().current_scene == self:
		_test_map.call_deferred()

func _test_map() -> void:
	# F6 on a map scene launches the real combat loop with that map.
	get_tree().set_meta("battle_map_override", scene_file_path)
	Expedition.start_run(1)
	Expedition.current_kind = [Expedition.Kind.BATTLE, Expedition.Kind.ELITE, Expedition.Kind.BOSS][test_battle_type]
	Expedition.node_pending = true
	get_tree().change_scene_to_file("res://scenes/expedition/arena.tscn")

func spawn_markers(battle_kind: int = -1) -> Array[MapEnemySpawn]:
	var markers: Array[MapEnemySpawn] = []
	for node in find_children("*", "Marker2D", true, false):
		if node is MapEnemySpawn and node.count > 0:
			if battle_kind >= 0 and node.encounter_variant != 0:
				if (node.encounter_variant == 2) != (battle_kind in [1, 2]): continue
			markers.append(node)
	return markers

func configured_wave_count(battle_kind: int = -1) -> int:
	var result := 0
	for marker in spawn_markers(battle_kind):
		result = maxi(result, marker.wave)
	return result

func _has_tiles() -> bool:
	for child in get_children():
		if child is TileMapLayer and not child.get_used_cells().is_empty(): return true
	return false

func _draw_placeholder() -> void:
	if _background_texture == null and not Engine.is_editor_hint() and show_placeholder_grid and not _has_tiles():
		placeholder.draw_rect(arena_bounds, Color("252839"))
		for x in range(int(arena_bounds.position.x), int(arena_bounds.end.x), 64):
			placeholder.draw_line(Vector2(x, arena_bounds.position.y), Vector2(x, arena_bounds.end.y), Color("34394b"))
		for y in range(int(arena_bounds.position.y), int(arena_bounds.end.y), 64):
			placeholder.draw_line(Vector2(arena_bounds.position.x, y), Vector2(arena_bounds.end.x, y), Color("34394b"))

func _draw_background() -> void:
	if _background_texture != null:
		var rect := image_bounds()
		background_art.draw_texture_rect(_background_texture,rect,false)

func _draw() -> void:
	if Engine.is_editor_hint():
		if uses_ellipse():
			var region := movement_bounds()
			var points := PackedVector2Array()
			for index in range(129):
				var angle := TAU*index/128.0
				points.append(region.get_center()+Vector2(cos(angle),sin(angle))*region.size/2)
			draw_polyline(points,Color("e5c082"),2,true)
		else: draw_rect(arena_bounds, Color("e5c082"), false, 2)

func _apply_background_mode() -> void:
	_background_texture = custom_background if background_style == 9 else (load("res://assets/maps/backgrounds/%s.png" % BACKGROUND_NAMES[background_style]) if background_style > 0 and background_style < BACKGROUND_NAMES.size() else null)
	if not is_node_ready(): return
	var image_mode := _background_texture != null
	for child in get_children():
		if child is TileMapLayer:
			if not child.has_meta("background_original_enabled"): child.set_meta("background_original_enabled",child.enabled)
			if not _tile_states.has(child): _tile_states[child] = child.get_meta("background_original_enabled")
			child.enabled = false if image_mode else _tile_states[child]
	var props := get_node_or_null("Props")
	if props != null:
		if not props.has_meta("background_original_visible"):
			props.set_meta("background_original_visible",props.visible)
		props.visible = false if image_mode else props.get_meta("background_original_visible")
		if not Engine.is_editor_hint():
			for shape in props.find_children("*","CollisionShape2D",true,false):
				if not _collision_states.has(shape): _collision_states[shape] = shape.disabled
				shape.set_deferred("disabled",true if image_mode else _collision_states[shape])
	if is_instance_valid(background_art): background_art.queue_redraw()
	if is_instance_valid(placeholder): placeholder.queue_redraw()
	queue_redraw()

func uses_ellipse() -> bool:
	return elliptical_boundary and _background_texture != null

func movement_bounds() -> Rect2:
	if not uses_ellipse(): return arena_bounds.abs()
	var art := image_bounds()
	return Rect2(art.position+art.size*ellipse_region.position,art.size*ellipse_region.size)

## 输入输出均为地图局部坐标；radius为角色脚底碰撞半径。
func constrain_point(point: Vector2, radius: float = 0.0) -> Vector2:
	var region := movement_bounds()
	var radii := (region.size/2-Vector2.ONE*radius).max(Vector2.ONE)
	var offset := point-region.get_center()
	if not uses_ellipse(): return point.clamp(region.get_center()-radii,region.get_center()+radii)
	var normalized := offset/radii
	if normalized.length_squared() <= 1: return point
	return region.get_center()+offset/normalized.length()

func image_bounds() -> Rect2:
	var original := arena_bounds.grow_individual(background_padding.x,background_padding.y,background_padding.x,background_padding.y)
	var scaled := original.size*image_map_scale
	return Rect2(original.get_center()-scaled/2,scaled)
