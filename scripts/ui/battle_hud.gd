extends Control

const SHADOW_PORTRAIT := preload("res://assets/characters/hero/shadow/shadow_idle_left.png")
const LIGHT_PORTRAIT := preload("res://assets/characters/hero/light/light_idle_left.png")
const EXPERIENCE_BAR := preload("res://scripts/ui/experience_bar.gd")
const PARCHMENT_FRAMES := preload("res://assets/ui/parchment/battle_hud_frame.png")
const PORTRAIT_CROP := Rect2(149, 117, 146, 146)
const VITALS_FRAME_REGION := Rect2(22, 62, 1728, 452)
const FORM_FRAME_REGION := Rect2(16, 610, 1742, 218)
const INK := Color("#392515")
const SHADOW := Color("#291a3c")
const LIGHT := Color("#fff0bd")
const FORM_TRACK_SIZE := Vector2(216, 21)
const PLAYER_PANEL_WIDTH := 332.0
const FORM_FRAME_SIZE := Vector2(268, 39)

var _player: EclipsePlayer
var _player_panel: Control
var _portrait: TextureRect
var _health_bar: ProgressBar
var _health_text: Label
var _experience_bar: EXPERIENCE_BAR
var _shadow_clip: Control
var _form_text: Label
var _font: SystemFont

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	theme = Theme.new()
	theme.default_font = _font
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
	_experience_bar.update_progress(current, required)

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
	_add_frame(_player_panel, Rect2(15, 14, 317, 83), VITALS_FRAME_REGION)
	_health_bar = _progress_bar(_player_panel, Rect2(102, 32, 199, 23), Color("#67392d"), Color("#bd4136"))
	_health_text = _label(_health_bar, 16)
	_experience_bar = EXPERIENCE_BAR.new()
	_place(_player_panel, _experience_bar, Rect2(102, 60, 199, 16))

	var portrait_mask := _panel(_player_panel, Rect2(22, 22, 66, 66), _style(Color.WHITE, 33))
	portrait_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(portrait_mask, _portrait, Rect2(Vector2.ZERO, portrait_mask.size))

func _build_form_meter() -> void:
	var frame := _add_frame(self, Rect2(Vector2.ZERO, FORM_FRAME_SIZE), FORM_FRAME_REGION)
	frame.set_anchors_preset(Control.PRESET_CENTER_TOP)
	frame.offset_left = -FORM_FRAME_SIZE.x * 0.5
	frame.offset_right = FORM_FRAME_SIZE.x * 0.5
	frame.offset_top = 16
	frame.offset_bottom = frame.offset_top + FORM_FRAME_SIZE.y
	var track_origin := (FORM_FRAME_SIZE - FORM_TRACK_SIZE) * 0.5
	_panel(frame, Rect2(track_origin - Vector2.ONE, FORM_TRACK_SIZE + Vector2(2, 2)), _style(INK, 11))
	var track := _panel(frame, Rect2(track_origin, FORM_TRACK_SIZE), _style(LIGHT, 10))
	_shadow_clip = Control.new()
	_shadow_clip.clip_contents = true
	_place(track, _shadow_clip, Rect2(Vector2.ZERO, FORM_TRACK_SIZE))
	_panel(_shadow_clip, Rect2(Vector2.ZERO, FORM_TRACK_SIZE), _style(SHADOW, 10))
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

func _add_frame(parent: Control, rect: Rect2, region: Rect2) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = PARCHMENT_FRAMES
	atlas.region = region
	atlas.filter_clip = true
	var frame := TextureRect.new()
	frame.texture = atlas
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(parent, frame, rect)
	return frame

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
