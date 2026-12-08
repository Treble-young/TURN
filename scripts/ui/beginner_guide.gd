extends ColorRect

signal closed

const UI := preload("res://scripts/expedition/expedition_ui.gd")
const INK := Color("#432b21")
const BODY := Color("#583f30")
const TITLES := ["影形态 · 近身劈砍", "光形态 · 远程蓄力", "在地图上选择路线", "战斗节点", "非战斗节点", "结算与成长"]

var page := 0
var panel := PanelContainer.new()
var counter := Label.new()
var title := Label.new()
var content := VBoxContainer.new()
var scroll := ScrollContainer.new()
var back := Button.new()
var forward := Button.new()
var dismiss := Button.new()

func _ready() -> void:
	name = "BeginnerGuide"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#1e1723df")
	theme = preload("res://scripts/ui/parchment_theme.gd").make()
	add_child(panel)
	var paper := UI.box(Color("#f1ddba"), Color("#795535"), 2, 12)
	UI.set_margins(paper, 28, 20)
	panel.add_theme_stylebox_override("panel", paper)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var guide_title := UI.label("新手指引", 18, BODY)
	guide_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(guide_title)
	heading.add_child(counter)
	title.add_theme_color_override("font_color", INK)
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	column.add_child(HSeparator.new())
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)
	dismiss.text = "跳过指引"
	dismiss.pressed.connect(_close)
	actions.add_child(dismiss)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	back.text = "上一页"
	back.pressed.connect(_show_page.bind(-1))
	actions.add_child(back)
	forward.pressed.connect(_advance)
	actions.add_child(forward)
	for button: Button in [dismiss, back, forward]:
		button.custom_minimum_size = Vector2(128, 42)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_layout)
	_layout()
	_show_page(0)
	forward.grab_focus()

func _layout() -> void:
	panel.size = Vector2(minf(760, size.x - 32), minf(470, size.y - 32))
	panel.position = (size - panel.size) * 0.5

func _advance() -> void:
	if page == TITLES.size() - 1:
		_close()
	else:
		_show_page(1)

func _close() -> void:
	hide()
	closed.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _show_page(delta: int) -> void:
	page = clampi(page + delta, 0, TITLES.size() - 1)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	title.text = TITLES[page]
	counter.text = "%d / %d" % [page + 1, TITLES.size()]
	back.disabled = page == 0
	if back.disabled and back.has_focus():
		forward.grab_focus()
	dismiss.visible = page < TITLES.size() - 1
	forward.text = "完成指引" if not dismiss.visible else "下一页"
	match page:
		0, 1:
			_form_page(page == 0)
		2:
			_note(content, "先看，再出发", "滚轮或按住鼠标左键上下拖动地图。点击节点查看介绍，战斗预览会列出敌人。确认前往才会进入。")
			_note(content, "沿连线前进", "每个节点只能进入一次。沿连线进入下一排免费，同排横向换线需要 %d 枚金币。" % Expedition.LATERAL_CROSSING_COST)
			_note(content, "远征目标", "战后剩余生命会带到下一站，倒下且无法复活时远征结束。击败第 %d 层首领即可通关。" % Expedition.FLOOR_COUNT)
		3:
			_node(Expedition.Kind.BATTLE, "清除所有波次，战胜后可领取金币，也有机会获得遗物。")
			_node(Expedition.Kind.ELITE, "敌人更强，金币奖励更丰厚，获得遗物的概率也更高。")
			_node(Expedition.Kind.BOSS, "胜利后掉落一件本局未获得过的遗物，奖池抽完后仅结算其他奖励。遇到大蜘蛛时，还要清除虫卵和残余敌人。")
		4:
			_node(Expedition.Kind.SHOP, "花金币购买遗物，可以连续购买，也可以直接离开。")
			_node(Expedition.Kind.REST, "可以休息恢复生命，也可以研习剑法获取经验。每次到访只能选择一项行动。")
			_node(Expedition.Kind.ENCOUNTER, "遇见人物并作出选择。留意选项中的代价，有些选择会引发战斗。")
			_node(Expedition.Kind.WISH, Expedition.KIND_DETAILS[Expedition.Kind.WISH])
		5:
			_note(content, "拾取经验球", "靠近敌人掉落的经验球即可拾取。头像下方的绿色经验条填满时升级，获得一次强化选择。")
			_note(content, "领取战利品", "战斗结束后领取金币、遗物等奖励。有升级机会时，点击“选择强化”，从给出的效果中挑选。")
			_note(content, "查看本局成长", "点击大地图顶部的 Lv 等级标识，按选择顺序回看强化及等级。点击旁边的背包可查看随身物品。")

func _note(parent: VBoxContainer, caption: String, description: String) -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 2)
	parent.add_child(group)
	group.add_child(UI.label(caption, 20, INK))
	group.add_child(UI.label(description, 17, BODY))

func _node(kind: int, description: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	var icon := TextureRect.new()
	icon.texture = UI.NODE_ICONS[kind]
	icon.custom_minimum_size = Vector2(49, 49)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_note(words, Expedition.KIND_NAMES[kind], description)

func _form_page(shadow: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	content.add_child(row)
	var illustration := Panel.new()
	illustration.custom_minimum_size = Vector2(196, 210)
	illustration.add_theme_stylebox_override("panel", UI.box(Color("#514258") if shadow else Color("#dcc49c"), Color("#957350"), 1, 10))
	row.add_child(illustration)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://assets/characters/hero/shadow/shadow_frames.tres" if shadow else "res://assets/characters/hero/light/light_frames.tres")
	var animation: StringName = &"attack_1_right" if shadow else &"attack_right"
	var frame_size := sprite.sprite_frames.get_frame_texture(animation, 0).get_size()
	sprite.scale = Vector2.ONE * (188.0 / maxf(frame_size.x, frame_size.y))
	illustration.add_child(sprite)
	illustration.resized.connect(func(): sprite.position = illustration.size * 0.5)
	sprite.position = illustration.size * 0.5
	sprite.animation_finished.connect(func():
		sprite.set_frame_and_progress(0, 0)
		sprite.play(animation)
	)
	sprite.play(animation)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 13)
	row.add_child(words)
	if shadow:
		_note(words, "贴近敌人再出刀", "战斗以影形态开始。用 WASD 或方向键移动，靠近敌人，面向目标点击鼠标左键或轻按空格劈砍。")
		_note(words, "接出三段连击", "第一刀挥出后再次按攻击，可衔接下一刀，最多三段。")
		_note(words, "留意形态条", "顶部的白金色从右侧逐渐填满时，会自动切换到光形态。")
	else:
		_note(words, "拉开距离，按住蓄力", "按住鼠标左键或空格，看头顶的金色蓄力条。蓄满会自动射出光刃，也可提前松开。蓄力越久，光刃越大、伤害越高。")
		_note(words, "蓄力时可以转身", "蓄力期间勇者会停在原地。用左右方向键或 A、D 转身，光刃会优先瞄准前方射程内最近的敌人。")
		_note(words, "准备回到近战", "黑紫色从左侧逐渐填满时，会自动切回影形态。")
