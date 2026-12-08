extends Control

const GAME_SCENE := "res://scenes/expedition/route_map.tscn"

@onready var start_button: Button = $Center/Menu/Buttons/StartGame
var difficulty_dialog: Control
var resume_overlay: Control
var options_menu: CanvasLayer

func _ready() -> void:
	MusicManager.set_context(&"non_combat")
	_apply_theme()
	$Center/Menu/Buttons/Credits.disabled = false
	$Center/Menu/Buttons/Credits.tooltip_text = ""
	if not $Center/Menu/Buttons/Credits.pressed.is_connected(_open_credits): $Center/Menu/Buttons/Credits.pressed.connect(_open_credits)
	start_button.grab_focus()
	$Center/Menu/Buttons/Guide.pressed.connect(_open_guide.bind(_return_from_guide))
	options_menu = preload("res://scenes/ui/pause_menu.tscn").instantiate()
	options_menu.main_menu_mode = true
	add_child(options_menu)
	options_menu.closed.connect(func(): $Center/Menu/Buttons/Options.grab_focus())
	$Center/Menu/Buttons/Options.pressed.connect(func(): options_menu.pause_game())
	difficulty_dialog = Control.new()
	difficulty_dialog.set_script(preload("res://scripts/ui/difficulty_dialog.gd"))
	add_child(difficulty_dialog)
	difficulty_dialog.confirmed.connect(_start_expedition)
	difficulty_dialog.canceled.connect(_close_difficulty)
	resized.connect(queue_redraw)

func _apply_theme() -> void:
	theme = preload("res://scripts/ui/parchment_theme.gd").make()
	$Background.hide()
	var backdrop := TextureRect.new()
	backdrop.texture = preload("res://assets/ui/parchment/main_background.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	move_child(backdrop,0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Center/Menu.custom_minimum_size.x = 360
	for button in $Center/Menu/Buttons.get_children(): button.custom_minimum_size = Vector2(360,60)
	$Center/Menu/Title.add_theme_color_override("font_color",Color("#fff0c9"))
	$Center/Menu/Title.add_theme_color_override("font_outline_color",Color("#352136"))
	$Center/Menu/Title.add_theme_constant_override("outline_size",8)
	$Center/Menu/Subtitle.hide()
	$Center/Menu/Title.hide()
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(360,125)
	$Center/Menu.add_child(holder)
	$Center/Menu.move_child(holder,0)
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/ui/parchment/title_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(-130,0)
	logo.size = Vector2(620,125)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(logo)
	$Center/Menu/Subtitle.add_theme_color_override("font_color",Color("#f4e3c8"))

func _on_start_game_pressed() -> void:
	if Expedition.has_save():
		_open_resume()
		return
	for name in ["StartGame", "Guide", "Options", "QuitGame"]:
		$Center/Menu/Buttons.get_node(name).disabled = true
	difficulty_dialog.open()

func _close_difficulty() -> void:
	for name in ["StartGame", "Guide", "Options", "QuitGame"]:
		$Center/Menu/Buttons.get_node(name).disabled = false
	start_button.grab_focus()

func _start_expedition(seed_value: int, difficulty: int) -> void:
	if not Settings.beginner_guide_seen:
		difficulty_dialog.hide()
		_open_guide(_enter_expedition.bind(seed_value, difficulty))
	else:
		_enter_expedition(seed_value, difficulty)

func _open_guide(on_close: Callable) -> void:
	$Center.hide()
	var guide := preload("res://scripts/ui/beginner_guide.gd").new()
	add_child(guide)
	guide.closed.connect(func():
		guide.queue_free()
		if not Settings.beginner_guide_seen:
			Settings.beginner_guide_seen = true
			Settings.save_settings()
		on_close.call()
	, CONNECT_ONE_SHOT)

func _return_from_guide() -> void:
	$Center.show()
	$Center/Menu/Buttons/Guide.grab_focus()

func _enter_expedition(seed_value: int, difficulty: int) -> void:
	start_button.disabled = true
	Expedition.start_run(seed_value, difficulty)
	var result := get_tree().change_scene_to_file(GAME_SCENE)
	if result != OK:
		$Center.show()
		difficulty_dialog.open()
		start_button.disabled = false
		difficulty_dialog.confirm_button.disabled = false
		push_error("Unable to open game scene: %s" % error_string(result))

func _on_quit_game_pressed() -> void:
	get_tree().quit()

func _open_resume() -> void:
	if is_instance_valid(resume_overlay): return
	resume_overlay = Control.new()
	resume_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(resume_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0,0,0,0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resume_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resume_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(450,340)
	var style := StyleBoxTexture.new()
	style.texture = preload("res://assets/ui/parchment/reward_card.png")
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
	list.add_theme_constant_override("separation",18)
	panel.add_child(list)
	var title := Label.new()
	title.text = "是否继续之前的征程？"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",23)
	list.add_child(title)
	for text in ["删除存档并重新开始","继续"]:
		var button := Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(350,60)
		list.add_child(button)
		if text == "继续":
			button.pressed.connect(func():
				if Expedition.load_checkpoint(): TideTransition.change_scene(GAME_SCENE)
				else: title.text = "存档无法读取，请重新开始。")
		else:
			button.pressed.connect(func():
				Expedition.delete_save()
				resume_overlay.queue_free()
				resume_overlay = null
				_on_start_game_pressed())

func _open_credits() -> void:
	$Center.hide()
	var credits := preload("res://scripts/ui/credits_view.gd").new()
	add_child(credits)
	credits.closed.connect(func():
		credits.queue_free()
		$Center.show())
