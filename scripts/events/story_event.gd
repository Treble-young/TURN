extends Control

const UI := preload("res://scripts/expedition/expedition_ui.gd")
const MAP := "res://scenes/expedition/route_map.tscn"
const DESIGN_SIZE := Vector2(1152, 648)
const BUTTON_SHEET := preload("res://assets/events/choices.png")
const DIALOG := preload("res://assets/events/dialog.png")
const CHOICE_SIZE := Vector2(420, 420.0 * 177.0 / 735.0)

var event: StoryEventDefinition
var stage: Control
var choices: Container
var narrative: Label
var shared_header: Control
var exchange_overlay: Control
var exchange_choice := -1
var exchange_confirmation: CanvasLayer

func _ready() -> void:
	if not Expedition.active or not Expedition.node_pending or Expedition.current_kind not in [Expedition.Kind.ENCOUNTER, Expedition.Kind.SHOP, Expedition.Kind.REST, Expedition.Kind.WISH]:
		TideTransition.change_scene.bind(MAP).call_deferred()
		return
	if Expedition.current_kind == Expedition.Kind.SHOP:
		event = StoryEventDefinition.new()
		event.title = "道中行商"
		event.background_id = 10
		event.story = "你推开一扇木门，灯火照亮了堆满货物的小屋。柜台上摆着几件可供旅人挑选的珍物，旁边的字条写着：钱货两清，愿君一路平安。"
	elif Expedition.current_kind == Expedition.Kind.REST:
		event = StoryEventDefinition.new()
		event.title = "休憩之所"
		event.background_id = 12
		event.story = "夜色渐深，营火驱散了山间的寒意。你放下行囊，可以在此休息、研习剑法，或替营地的旅人完成一份小委托。"
	elif Expedition.current_kind == Expedition.Kind.WISH:
		event = StoryEventDefinition.new()
		event.title = "秘藏之地"
		event.background = preload("res://assets/backgrounds/treasure_chest.png")
		event.story = "眼前的宝箱装满了宝物，但下方的法阵限制着每一个贪婪的人。"
	else:
		event = Expedition.current_story_event()
	if event == null:
		push_error("当前层数没有可用事件，请检查 assets/events/catalog.tres")
		return
	MusicManager.set_context(&"non_combat")
	theme = UI.make_theme()
	var backdrop := TextureRect.new()
	backdrop.texture = event.background_texture()
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.size = DESIGN_SIZE
	add_child(stage)
	_picture(event.background_texture(), Rect2(0, 0, 1152, 648))
	if event.portrait != null:
		var portrait := _picture(event.portrait, Rect2(105, 72, 435, 580), true)
		var portrait_clip := Control.new()
		portrait_clip.size = Vector2(555, 440)
		portrait_clip.clip_contents = true
		portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(portrait_clip)
		portrait.reparent(portrait_clip, false)
	if Expedition.current_kind == Expedition.Kind.SHOP:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 12)
		choices = grid
	else:
		choices = VBoxContainer.new()
	choices.position = Vector2(680, 82)
	choices.size = Vector2(CHOICE_SIZE.x, CHOICE_SIZE.y * 3 + 20)
	choices.add_theme_constant_override("separation", 10)
	stage.add_child(choices)
	# The supplied dialogue art includes the speaker tab and transparent margins.
	var dialog_size := Vector2(1132, 1132.0 * DIALOG.get_height() / DIALOG.get_width()) * 0.8
	# Account for the transparent bottom margin in the supplied art: the visible
	# parchment edge ends about 25 design pixels above the screen bottom.
	var dialog_position := Vector2((DESIGN_SIZE.x - dialog_size.x) * 0.5, DESIGN_SIZE.y - dialog_size.y + 12)
	_picture(DIALOG, Rect2(dialog_position, dialog_size), true)
	var speaker := _label(event.npc_name if not event.npc_name.is_empty() else event.title, Rect2(dialog_position + Vector2(62, 62) * 0.8 - Vector2(0, 8), Vector2(230, 36) * 0.8), 27)
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	narrative = _label(event.story, Rect2(dialog_position + Vector2(56, 155) * 0.8, Vector2(1010, 167) * 0.8), 24)
	narrative.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	shared_header = preload("res://scripts/ui/expedition_header.gd").new()
	add_child(shared_header)
	add_child(preload("res://scenes/ui/pause_menu.tscn").instantiate())
	resized.connect(_layout)
	_layout()
	_refresh_choices()

func _layout() -> void:
	if stage == null: return
	var ratio := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	stage.scale = Vector2.ONE * ratio
	stage.position = (size - DESIGN_SIZE * ratio) * 0.5

func _picture(texture: Texture2D, rect: Rect2, keep_aspect: bool = false) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep_aspect else TextureRect.STRETCH_SCALE
	picture.position = rect.position
	picture.size = rect.size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(picture)
	return picture

func _label(text: String, rect: Rect2, font_size: int) -> Label:
	var label := UI.label(text, font_size, Color("#452b17"))
	label.position = rect.position
	label.size = rect.size
	stage.add_child(label)
	return label

func _style(region: Rect2) -> StyleBoxTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = BUTTON_SHEET
	atlas.region = region
	var style := StyleBoxTexture.new()
	style.texture = atlas
	style.texture_margin_left = 0
	style.texture_margin_right = 0
	style.texture_margin_top = 0
	style.texture_margin_bottom = 0
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _button(text: String, callback: Callable, disabled: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = CHOICE_SIZE
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", _style(Rect2(21, 113, 735, 177)))
	button.add_theme_stylebox_override("hover", _style(Rect2(779, 113, 735, 177)))
	button.add_theme_stylebox_override("pressed", _style(Rect2(21, 338, 735, 177)))
	button.add_theme_stylebox_override("disabled", _style(Rect2(779, 338, 735, 177)))
	button.add_theme_stylebox_override("focus", _style(Rect2(779, 113, 735, 177)))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color("#452b17"))
	button.add_theme_color_override("font_disabled_color", Color("#796c5d"))
	button.disabled = disabled
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	choices.add_child(button)
	return button

func _refresh_choices() -> void:
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	shared_header.refresh()
	if Expedition.current_kind == Expedition.Kind.WISH:
		_refresh_treasure()
		return
	if Expedition.current_kind == Expedition.Kind.REST:
		_refresh_rest()
		return
	if Expedition.current_kind == Expedition.Kind.SHOP:
		_refresh_shop()
		return
	if not Expedition.node_pending:
		narrative.text = Expedition.report
		_button("继续旅途", func(): TideTransition.change_scene(MAP))
		return
	event = Expedition.current_story_event()
	choices.position.y = 82 + (3 - event.choices.size()) * (CHOICE_SIZE.y + 10)
	narrative.text = event.story
	if not Expedition.report.is_empty():
		var retrying := event.choices.any(func(option: StoryEventChoice): return option.retry_on_failure)
		narrative.text = Expedition.report if retrying else Expedition.report + "\n" + event.story
	for index in event.choices.size():
		var choice := event.choices[index]
		var allowed := Expedition.can_choose_event(index)
		var button := _button(choice.text, _choose.bind(index), not allowed)
		if not allowed:
			if Expedition.gold < choice.gold_cost:
				button.tooltip_text = "金币不足"
			elif choice.exchange_relic:
				button.tooltip_text = "没有可用的交换组合"
			elif choice.random_common_relic:
				button.tooltip_text = "本局已获得过所有可抽取的普通遗物"
			elif not choice.relic_id.is_empty() and not Expedition.can_receive_relic(choice.relic_id):
				button.tooltip_text = "本局已经获得过此遗物"
			else:
				button.tooltip_text = "生命不足"
		elif not choice.relic_id.is_empty():
			button.tooltip_text = Expedition.ITEMS[choice.relic_id]["effect"]

func _choose(index: int) -> void:
	if Expedition.can_choose_event(index) and event.choices[index].exchange_relic:
		_open_exchange(index)
		return
	if not Expedition.choose_event(index): return
	if Expedition.is_battle(Expedition.current_kind):
		for button in choices.get_children(): button.disabled = true
		get_tree().change_scene_to_file("res://scenes/expedition/arena.tscn")
	else:
		_refresh_choices()

func _open_exchange(index: int) -> void:
	if is_instance_valid(exchange_overlay): return
	exchange_choice = index
	exchange_overlay = Control.new()
	exchange_overlay.z_index = 40
	exchange_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(exchange_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	exchange_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	exchange_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 390)
	var style := UI.box(UI.PANEL, UI.GOLD, 1, 8)
	UI.set_margins(style, 24, 20)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	panel.add_child(list)
	list.add_child(UI.label("选择要放上天平的遗物", 25, UI.GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 245
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(scroll)
	var slots := VBoxContainer.new()
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(slots)
	preload("res://scripts/ui/relic_slots.gd").populate(slots, _confirm_exchange)
	list.add_child(UI.action("取消", _cancel_exchange))

func _cancel_exchange() -> void:
	if is_instance_valid(exchange_overlay): exchange_overlay.queue_free()
	exchange_overlay = null
	exchange_choice = -1

func _confirm_exchange(id: String) -> void:
	if is_instance_valid(exchange_confirmation): return
	var dialog := preload("res://scripts/ui/parchment_confirmation.gd").new()
	dialog.message = "丢弃【%s】，获得一个随机遗物？" % Expedition.ITEMS[id]["name"]
	dialog.confirm_text = "确认交换"
	dialog.cancel_text = "返回选择"
	exchange_confirmation = dialog
	dialog.confirmed.connect(func():
		if Expedition.exchange_event_relic(exchange_choice,id):
			_cancel_exchange()
			_refresh_choices())
	add_child(dialog)

func _refresh_shop() -> void:
	choices.position = Vector2(118, 105)
	choices.size = Vector2(916, 230)
	narrative.text = event.story if Expedition.report.is_empty() else Expedition.report
	if Expedition.offers.is_empty() and Expedition.report.is_empty():
		narrative.text = "商人暂时没有新的遗物可出售。"
	for id in Expedition.offers:
		var item: Dictionary = Expedition.ITEMS[id]
		var price := Expedition.shop_price(id)
		var blocked := not Expedition.can_receive_relic(id)
		var button := _button("", _shop_buy.bind(id), blocked or Expedition.gold < price)
		button.custom_minimum_size = Vector2(450,108)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var icon := TextureRect.new()
		icon.texture = UI.relic_icon(id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(34,36)
		icon.size = Vector2(32,32)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		var heading := UI.label("%s · %d金币" % [item.name,price],17,Color("#452b17"))
		heading.position = Vector2(78,15)
		heading.size = Vector2(330,25)
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(heading)
		var description := UI.label(item.effect,14,Color("#452b17"))
		description.position = Vector2(78,43)
		description.size = Vector2(330,52)
		description.max_lines_visible = 3
		description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		description.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(description)
		button.tooltip_text = "本局已经获得过此遗物" if blocked else ("金币不足" if Expedition.gold < price else item["effect"])
	var leave := _button("收好行囊，继续前进", _shop_leave)
	leave.custom_minimum_size = Vector2(450, 450.0 * 177.0 / 735.0)

func _shop_buy(id: String) -> void:
	if Expedition.buy(id): _refresh_choices()

func _shop_leave() -> void:
	Expedition.complete_shop()
	TideTransition.change_scene(MAP)

func _refresh_rest() -> void:
	choices.position = Vector2(680,82)
	narrative.text = event.story if Expedition.node_pending else Expedition.report
	if not Expedition.node_pending:
		_button("继续旅途",func(): TideTransition.change_scene(MAP))
		return
	if Expedition.rest_entry_healed > 0:
		narrative.text += "\n营火药囊已恢复%d点生命。" % roundi(Expedition.rest_entry_healed)
	_button("休息\n恢复%d点生命" % roundi(Expedition.rest_heal_amount()),_rest_action.bind(0))
	_button("研习剑法\n获得18经验值",_rest_action.bind(1))
	_button("接受委托\n获得8金币",_rest_action.bind(2))

func _rest_action(action: int) -> void:
	if not Expedition.node_pending: return
	match action:
		0: Expedition.complete_rest()
		1: Expedition.study_swordsmanship()
		2: Expedition.accept_rest_commission()
	_refresh_choices()

func _refresh_treasure() -> void:
	choices.position = Vector2(680,82)
	narrative.text = event.story if Expedition.node_pending else Expedition.report
	if not Expedition.node_pending:
		_button("继续旅途",func(): TideTransition.change_scene(MAP))
		return
	if Expedition.offers.is_empty():
		narrative.text = "宝箱里已经没有你未曾获得的遗物。"
		_button("继续旅途", func():
			Expedition.leave_wish()
			TideTransition.change_scene(MAP)
		)
		return
	for index in Expedition.offers.size():
		var id: String = Expedition.offers[index]
		var item: Dictionary = Expedition.ITEMS[id]
		var button := _button("",_treasure_pick.bind(id),not Expedition.can_receive_relic(id))
		var icon := TextureRect.new()
		icon.texture = UI.relic_icon(id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(28,32)
		icon.size = Vector2(32,32)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		var heading := UI.label("%s个遗物 · %s" % ["第一" if index == 0 else "第二",item.name],17,Color("#452b17"))
		heading.position = Vector2(67,14)
		heading.size = Vector2(315,25)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(heading)
		var detail := UI.label(item.effect,14,Color("#452b17"))
		detail.position = Vector2(67,41)
		detail.size = Vector2(315,51)
		detail.max_lines_visible = 3
		detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(detail)
		button.tooltip_text = item.effect
	if Expedition.offers.size() == 2:
		var both := _button("我全都要\n失去6点生命与等量上限 · 获得以上两个遗物",_treasure_all,not Expedition.can_take_all_treasure())
		both.add_theme_font_size_override("font_size",16)
		if both.disabled: both.tooltip_text = "需要生命和生命上限均大于6，且能领取两件遗物。"

func _treasure_pick(id: String) -> void:
	Expedition.complete_wish(id)
	_refresh_choices()

func _treasure_all() -> void:
	if Expedition.take_all_treasure(): _refresh_choices()
