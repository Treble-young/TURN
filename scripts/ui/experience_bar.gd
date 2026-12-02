extends ProgressBar

const UI := preload("res://scripts/expedition/expedition_ui.gd")
const INK := Color("#392515")
const FILL := Color("#b6de43")

var _caption: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_percentage = false
	step = 0.0
	add_theme_stylebox_override("background", UI.box(Color("#3b3c22"), INK, 2, 8))
	add_theme_stylebox_override("fill", UI.box(FILL, FILL.darkened(0.3), 1, 8))
	_caption = UI.label("", 12, Color("#fff6df"))
	_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_outline_color", INK)
	_caption.add_theme_constant_override("outline_size", 4)
	add_child(_caption)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func update_progress(current: int, required: int) -> void:
	max_value = maxi(1, required)
	value = current if required > 0 else 1
	_caption.text = "%d / %d" % [current, required] if required > 0 else "已满级"
