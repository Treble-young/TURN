extends CanvasLayer
signal completed
var panel: Control
var choosing := false
func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
func begin() -> void:
	if not choosing and Expedition.pending_upgrades > 0 and not get_tree().paused:
		_open()
func _open() -> void:
	choosing = true
	get_tree().paused = true
	panel = Control.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04,0.03,0.07,0.94)
	panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stage := Control.new()
	stage.size = Vector2(1152,648)
	panel.add_child(stage)
	var layout := func():
		var viewport_size := get_viewport().get_visible_rect().size
		var ratio := minf(viewport_size.x/1152,viewport_size.y/648)
		stage.scale = Vector2.ONE*ratio
		stage.position = (viewport_size-Vector2(1152,648)*ratio)/2
	panel.resized.connect(layout)
	layout.call()
	var header := preload("res://scripts/ui/expedition_header.gd").new()
	header.show_upgrade_history = true
	panel.add_child(header)
	stage.theme = preload("res://scripts/ui/parchment_theme.gd").make()
	var title := Label.new()
	title.text = "选择强化 · 剩余 %d 次" % Expedition.pending_upgrades
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",28)
	title.position = Vector2(76,78)
	title.size = Vector2(1000,45)
	title.add_theme_color_override("font_color",Color("#f4deb0"))
	stage.add_child(title)
	var cards := HBoxContainer.new()
	cards.position = Vector2(76,125)
	cards.add_theme_constant_override("separation",30)
	stage.add_child(cards)
	for id in Expedition.next_upgrade_choices():
		var info: Dictionary = Expedition.SKILLS.SKILLS[id]
		var button := Button.new()
		button.custom_minimum_size = Vector2(313,420)
		for state in ["normal","hover","pressed","focus"]:
			var style := StyleBoxTexture.new()
			style.texture = preload("res://assets/ui/parchment/reward_card.png")
			style.modulate_color = Color("#fff0cb") if state == "hover" else Color("#d9bd93") if state == "pressed" else Color.WHITE
			button.add_theme_stylebox_override(state,StyleBoxEmpty.new() if state == "focus" else style)
		var text := Label.new()
		text.position = Vector2(28,44)
		text.size = Vector2(257,310)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size",22)
		text.text = "%s\n\n%s\n%d → %d / %d\n\n%s" % [Expedition.SKILLS.TYPES[info.type],info.name,Expedition.skill(id),Expedition.skill(id)+1,info.max,info.description]
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(text)
		var hint := Label.new()
		hint.text = "选择此强化"
		hint.position = Vector2(28,365)
		hint.size = Vector2(257,30)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(hint)
		button.pressed.connect(_choose.bind(id))
		cards.add_child(button)
	if cards.get_child_count()>0: cards.get_child(0).grab_focus()
	var refresh := Button.new()
	refresh.text = "刷新 · %d金币" % Expedition.refresh_upgrade_price()
	refresh.position = Vector2(416,567)
	refresh.size = Vector2(320,58)
	refresh.disabled = not Expedition.can_refresh_upgrades()
	refresh.tooltip_text = "排除本次强化中所有已展示选项；无足够新选项或金币不足时不可刷新。"
	refresh.pressed.connect(_refresh)
	stage.add_child(refresh)
func _refresh() -> void:
	if not choosing or not Expedition.refresh_upgrades(): return
	remove_child(panel)
	panel.queue_free()
	_open()
func _choose(id: String) -> void:
	if not choosing or not Expedition.choose_upgrade(id): return
	if get_parent().get("player") != null: get_parent().player.refresh_skills()
	remove_child(panel)
	panel.queue_free()
	choosing = false
	if Expedition.pending_upgrades > 0: _open()
	else:
		get_tree().paused = false
		completed.emit()
func _exit_tree() -> void:
	if choosing: get_tree().paused = false
