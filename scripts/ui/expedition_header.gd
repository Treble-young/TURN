extends Control

signal backpack_pressed
signal upgrades_pressed

const UI := preload("res://scripts/expedition/expedition_ui.gd")
const EXPERIENCE_BAR := preload("res://scripts/ui/experience_bar.gd")
const TEXTURES := {
	"health": preload("res://assets/ui/stats/health.png"),
	"attack": preload("res://assets/ui/stats/attack.png"),
	"gold": preload("res://assets/ui/stats/gold.png"),
	"level": preload("res://assets/ui/stats/level.png"),
}
const DIGITS := preload("res://assets/ui/stats/digits.png")
const WIDTH := 1152.0
const HEIGHT := 70.0
const BUTTON_HEIGHT := 36.0
const MAP_LEVEL_X := 675.0
var show_upgrade_history := false
var regions: Dictionary
var font: Font
var backpack_button: Button
var upgrades_button: Button
var _experience_bar: EXPERIENCE_BAR
var inventory: PanelContainer
var inventory_items: VBoxContainer
var last_values: Array = []
var viewing_upgrades := false

func _ready() -> void:
	name = "ExpeditionHeader"
	z_index = 10
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = HEIGHT
	theme = UI.make_theme()
	font = theme.default_font
	regions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/stats/regions.json"))
	backpack_button = UI.action("背包", _open_backpack)
	backpack_button.custom_minimum_size = Vector2(85, BUTTON_HEIGHT)
	add_child(backpack_button)
	if show_upgrade_history:
		_build_upgrades_button()
	resized.connect(_layout)
	_layout()
	refresh()

func _process(_delta: float) -> void:
	var values := [Expedition.floor_number, Expedition.health, Expedition.max_health(), Expedition.damage(Expedition.level), Expedition.gold, Expedition.level, Expedition.experience, Expedition.relics.hash(), Expedition.upgrade_history.size()]
	if values != last_values:
		last_values = values
		refresh()
		if is_instance_valid(inventory) and not viewing_upgrades: _refresh_inventory()

func refresh() -> void:
	if is_instance_valid(upgrades_button):
		var count := Expedition.upgrade_history.size()
		upgrades_button.tooltip_text = "查看已选强化等级（%d 次）" % count
	queue_redraw()

func _build_upgrades_button() -> void:
	upgrades_button = UI.action("", _open_upgrade_history)
	upgrades_button.name = "LevelHistoryButton"
	upgrades_button.custom_minimum_size = Vector2(100, BUTTON_HEIGHT)
	upgrades_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	for state in ["hover", "pressed", "focus"]:
		upgrades_button.add_theme_stylebox_override(state, UI.box(Color.TRANSPARENT, UI.GOLD, 1, 6))
	add_child(upgrades_button)
	_experience_bar = EXPERIENCE_BAR.new()
	add_child(_experience_bar)

func _layout() -> void:
	var ratio := minf(1.0, size.x / WIDTH)
	var free_width := size.x - WIDTH * ratio
	var origin := Vector2(free_width if show_upgrade_history else free_width * 0.5, (HEIGHT - BUTTON_HEIGHT * ratio) * 0.5)
	backpack_button.position = origin + Vector2(1045 * ratio, 0)
	backpack_button.scale = Vector2.ONE * ratio
	backpack_button.size = backpack_button.custom_minimum_size
	if is_instance_valid(upgrades_button):
		# Match the centered drawing transform, including on ultrawide windows.
		upgrades_button.position = Vector2(free_width * 0.5 + (MAP_LEVEL_X - 8) * ratio, origin.y)
		_experience_bar.hide()
		_experience_bar.position = Vector2(free_width * 0.5 + 790 * ratio, (HEIGHT - 18 * ratio) * 0.5)
		_experience_bar.scale = Vector2.ONE * ratio
		_experience_bar.size = Vector2(230, 18)
		upgrades_button.scale = Vector2.ONE * ratio
		upgrades_button.size = upgrades_button.custom_minimum_size

func _region(value: Array) -> Rect2:
	return Rect2(value[0], value[1], value[2], value[3])

func _icon(id: String, x: float) -> void:
	var source := _region(regions[id])
	var scale_factor := 36.0 / maxf(source.size.x, source.size.y)
	var target := source.size * scale_factor
	draw_texture_rect_region(TEXTURES[id], Rect2(Vector2(x, 35) + (Vector2(36, 0) - target) * 0.5, target), source)

func _number_width(value: String, height: float) -> float:
	var result := 0.0
	for character in value:
		if character.is_valid_int():
			var source := _region(regions.digits[int(character)])
			result += source.size.x / source.size.y * height + 2
		else:
			result += 11
	return result

func _number(value: String, position: Vector2, height: float = 27) -> float:
	var x := position.x
	for character in value:
		if character.is_valid_int():
			var source := _region(regions.digits[int(character)])
			var target := Vector2(source.size.x / source.size.y * height, height)
			draw_texture_rect_region(DIGITS, Rect2(Vector2(x, position.y), target), source)
			x += target.x + 2
		else:
			draw_string(font, Vector2(x, position.y + height - 3), character, HORIZONTAL_ALIGNMENT_LEFT, -1, int(height), UI.TEXT)
			x += 11
	return x

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#30221b"))
	draw_line(Vector2(0, HEIGHT - 1), Vector2(size.x, HEIGHT - 1), Color("#a3794d"))
	if regions.is_empty(): return
	var ratio := minf(1.0, size.x / WIDTH)
	draw_set_transform(Vector2((size.x - WIDTH * ratio) * 0.5, (HEIGHT - HEIGHT * ratio) * 0.5), 0, Vector2.ONE * ratio)
	draw_string(font, Vector2(20, 44), "第", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, UI.TEXT)
	var floor_end := _number("%d/%d" % [Expedition.floor_number, Expedition.FLOOR_COUNT], Vector2(47, 21))
	draw_string(font, Vector2(floor_end + 3, 44), "层", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, UI.TEXT)
	_icon("health", 175)
	_number("%d/%d" % [roundi(Expedition.health), roundi(Expedition.max_health())], Vector2(217, 22), 25)
	_icon("attack", 395)
	_number(str(roundi(Expedition.damage(Expedition.level))), Vector2(439, 22), 25)
	_icon("gold", 525)
	_number(str(Expedition.gold), Vector2(568, 22), 25)
	var level_x := MAP_LEVEL_X if show_upgrade_history else 685.0
	_icon("level", level_x)
	_number(str(Expedition.level), Vector2(level_x + 43, 22), 25)
	_draw_experience()
	draw_set_transform(Vector2.ZERO)

func _experience_required() -> int:
	var progress := ExperienceProgress.new()
	progress.level = Expedition.level
	var required := progress.experience_required()
	progress.free()
	return required

func _draw_experience() -> void:
	var required := _experience_required()
	var bar := Rect2(790, 22, 230, 27)
	draw_style_box(UI.box(Color("#49362d"), Color("#b58d55"), 1, 7), bar)
	var fraction := clampf(float(Expedition.experience) / required, 0, 1) if required > 0 else 1.0
	if fraction > 0:
		draw_style_box(UI.box(Color("#c6a365"), Color.TRANSPARENT, 0, 5), Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * fraction, bar.size.y - 4)))
	var caption := "%d/%d" % [Expedition.experience, required]
	_number(caption, Vector2(bar.get_center().x - _number_width(caption, 20) * 0.5, 25), 20)

func _open_backpack() -> void:
	viewing_upgrades = false
	if backpack_pressed.get_connections().size() > 0:
		backpack_pressed.emit()
		return
	if is_instance_valid(inventory):
		inventory.queue_free()
		inventory = null
		return
	inventory = PanelContainer.new()
	inventory.position = Vector2(maxf(12, size.x - 410), 78)
	inventory.size = Vector2(385, 390)
	var inventory_style := UI.box(UI.PANEL, UI.GOLD, 1, 6)
	UI.set_margins(inventory_style, 12, 12)
	inventory.add_theme_stylebox_override("panel", inventory_style)
	add_child(inventory)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inventory.add_child(scroll)
	inventory_items = VBoxContainer.new()
	inventory_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_items.add_theme_constant_override("separation", 10)
	scroll.add_child(inventory_items)
	_refresh_inventory()

func _refresh_inventory() -> void:
	for child in inventory_items.get_children():
		inventory_items.remove_child(child)
		child.queue_free()
	inventory_items.add_child(UI.label("随身物品", 23, UI.GOLD))
	preload("res://scripts/ui/relic_slots.gd").populate(inventory_items)
	inventory_items.add_child(UI.action("关闭", _open_backpack))

func _open_upgrade_history() -> void:
	viewing_upgrades = true
	if upgrades_pressed.get_connections().size() > 0:
		upgrades_pressed.emit()
		return
	if is_instance_valid(inventory):
		inventory.queue_free()
		inventory = null
		return
	inventory = PanelContainer.new()
	inventory.position = Vector2(maxf(12,size.x-410),78)
	inventory.size = Vector2(385,390)
	inventory.add_theme_stylebox_override("panel",UI.box(UI.PANEL,UI.GOLD,1,6))
	add_child(inventory)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inventory.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	list.add_child(UI.label("已有强化",23,UI.GOLD))
	for id in Expedition.upgrades:
		var info: Dictionary = Expedition.SKILLS.SKILLS[id]
		list.add_child(UI.label("%s · %d级\n%s" % [info.name,Expedition.skill(id),info.description],16))
	list.add_child(UI.action("关闭",_open_upgrade_history))
