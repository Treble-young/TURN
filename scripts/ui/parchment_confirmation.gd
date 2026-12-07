extends CanvasLayer
signal confirmed
signal canceled
var message := ""
var confirm_text := "确认"
var cancel_text := "取消"
var resolved := false
func _ready() -> void:
	layer = 120
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = preload("res://scripts/ui/parchment_theme.gd").make()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0,0,0,0.7)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560,280)
	var style := StyleBoxTexture.new()
	style.texture = preload("res://assets/ui/parchment/confirmation_panel.png")
	style.texture_margin_left = 0
	style.texture_margin_right = 0
	style.texture_margin_top = 0
	style.texture_margin_bottom = 0
	style.content_margin_left = 45
	style.content_margin_right = 45
	style.content_margin_top = 45
	style.content_margin_bottom = 45
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var list := VBoxContainer.new()
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation",24)
	panel.add_child(list)
	var title := Label.new()
	title.text = "确认交换遗物"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",26)
	list.add_child(title)
	var text := Label.new()
	text.text = message
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.custom_minimum_size.x = 470
	list.add_child(text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation",20)
	list.add_child(buttons)
	for index in range(2):
		var button := Button.new()
		button.text = confirm_text if index == 0 else cancel_text
		button.custom_minimum_size = Vector2(220,55)
		button.pressed.connect(_resolve.bind(index == 0))
		buttons.add_child(button)
func _resolve(accept: bool) -> void:
	if resolved: return
	resolved = true
	if accept: confirmed.emit()
	else: canceled.emit()
	queue_free()
