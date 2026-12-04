extends Control

const SHADOW_PORTRAIT := preload("res://assets/characters/hero/shadow/shadow_idle_left.png")
const LIGHT_PORTRAIT := preload("res://assets/characters/hero/light/light_idle_left.png")
const PORTRAIT_CROP := Rect2(149, 117, 146, 146)
const INK := Color("#392515")
const PARCHMENT := Color("#f3d9a9")
const FRAME := Color("#a27849")
const SHADOW := Color("#291a3c")
const LIGHT := Color("#fff0bd")
const FORM_TRACK_SIZE := Vector2(230, 25)
const PLAYER_PANEL_WIDTH := 329.0
const FORM_FRAME_SIZE := Vector2(244, 39)

var _player: EclipsePlayer
var _player_panel: Control
var _portrait: TextureRect
var _health_bar: ProgressBar
var _health_text: Label
var _experience_bar: ProgressBar
var _experience_text: Label
var _shadow_clip: Control
var _form_text: Label
var _font: SystemFont

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	_build_player_panel()
	_build_form_meter()
	resized.connect(_fit_player_panel)
	_fit_player_panel()

func bind_player(player: EclipsePlayer) -> void:
	_player = player
	player.health_changed.connect(update_health)
	player.form_changed.connect(_update_portrait)
	var experience := player.experience_progress
	experience.experience_changed.connect(_update_experience)
	update_health(player.health, player.max_health)
	_update_experience(experience.level, experience.experience, experience.experience_required())
	_update_portrait(player.current_form)

func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		_update_form_meter()

func update_health(current: float, maximum: float) -> void:
	_health_bar.max_value = maxf(1.0, maximum)
	_health_bar.value = current
	_health_text.text = "%d / %d" % [roundi(current), roundi(maximum)]

func _update_experience(_level: int, current: int, required: int) -> void:
	_experience_bar.max_value = maxi(1, required)
	_experience_bar.value = current if required > 0 else 1
	_experience_text.text = "%d / %d" % [current, required] if required > 0 else "已满级"

func _update_portrait(form: int) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = SHADOW_PORTRAIT if form == EclipsePlayer.Form.SHADOW else LIGHT_PORTRAIT
	atlas.region = PORTRAIT_CROP
	atlas.filter_clip = true
	_portrait.texture = atlas
	_update_form_meter()

func _update_form_meter() -> void:
	# Shadow always occupies the left of the meter. The same boundary moves
	# left during shadow and right during light, so the handoff never flashes.
	var remaining := _player.form_time_ratio()
	var shadow_fraction := remaining if _player.current_form == EclipsePlayer.Form.SHADOW else 1.0 - remaining
	_shadow_clip.size.x = FORM_TRACK_SIZE.x * shadow_fraction
	var seconds := "%d s" % ceili(_player.form_remaining)
	if _form_text.text != seconds:
		_form_text.text = seconds

func _build_player_panel() -> void:
	_player_panel = Control.new()
	_place(self, _player_panel, Rect2(0, 0, PLAYER_PANEL_WIDTH, 96))
	var plate := _panel(_player_panel, Rect2(49, 23, 280, 64), _style(PARCHMENT, 23, INK, 3))
	_health_bar = _progress_bar(plate, Rect2(52, 10, 212, 23), Color("#683729"), Color("#bd4136"))
	_health_text = _label(_health_bar, 16)
	_experience_bar = _progress_bar(plate, Rect2(52, 37, 212, 17), Color("#3b3c22"), Color("#b6de43"))
	_experience_text = _label(_experience_bar, 12)

	var portrait_frame := _panel(_player_panel, Rect2(15, 14, 82, 82), _style(FRAME, 41, INK, 3))
	var portrait_mask := _panel(portrait_frame, Rect2(6, 6, 70, 70), _style(PARCHMENT, 35, INK, 2))
	portrait_mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(portrait_mask, _portrait, Rect2(1, 1, 68, 68))

func _build_form_meter() -> void:
	var frame := _panel(self, Rect2(Vector2.ZERO, FORM_FRAME_SIZE), _style(PARCHMENT, 19, INK, 3))
	frame.set_anchors_preset(Control.PRESET_CENTER_TOP)
	frame.offset_left = -FORM_FRAME_SIZE.x * 0.5
	frame.offset_right = FORM_FRAME_SIZE.x * 0.5
	frame.offset_top = 16
	frame.offset_bottom = frame.offset_top + FORM_FRAME_SIZE.y
	var track := _panel(frame, Rect2(Vector2(7, 7), FORM_TRACK_SIZE), _style(LIGHT, 12))
	_shadow_clip = Control.new()
	_shadow_clip.clip_contents = true
	_place(track, _shadow_clip, Rect2(Vector2.ZERO, FORM_TRACK_SIZE))
	_panel(_shadow_clip, Rect2(Vector2.ZERO, FORM_TRACK_SIZE), _style(SHADOW, 12))
	_form_text = _label(track, 16)

func _fit_player_panel() -> void:
	var available_width := (size.x - FORM_FRAME_SIZE.x) * 0.5 - 14.0
	_player_panel.scale = Vector2.ONE * clampf(available_width / PLAYER_PANEL_WIDTH, 0.1, 1.0)

func _progress_bar(parent: Control, rect: Rect2, background: Color, fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.add_theme_stylebox_override("background", _style(background, 8, INK, 2))
	bar.add_theme_stylebox_override("fill", _style(fill, 8, fill.darkened(0.3), 1))
	_place(parent, bar, rect)
	return bar

func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#fff6df"))
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 4)
	_place(parent, label, Rect2(Vector2.ZERO, parent.size))
	return label

func _panel(parent: Control, rect: Rect2, style: StyleBoxFlat) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style)
	_place(parent, panel, rect)
	return panel

func _place(parent: Control, control: Control, rect: Rect2) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)
	control.position = rect.position
	control.size = rect.size

func _style(fill: Color, radius: int, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	return style
