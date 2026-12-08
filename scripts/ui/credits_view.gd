extends Control
signal closed
func _ready() -> void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 theme = preload("res://scripts/ui/parchment_theme.gd").make()
 var scroll := ScrollContainer.new()
 add_child(scroll)
 scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 var paper := PanelContainer.new()
 paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(paper)
 var style := StyleBoxTexture.new()
 style.texture = preload("res://assets/ui/parchment/credits_background.png")
 style.texture_margin_left = 0
 style.texture_margin_right = 0
 style.texture_margin_top = 0
 style.texture_margin_bottom = 0
 style.content_margin_left = 90
 style.content_margin_right = 90
 style.content_margin_top = 65
 style.content_margin_bottom = 65
 paper.add_theme_stylebox_override("panel",style)
 var list := VBoxContainer.new()
 list.add_theme_constant_override("separation",30)
 paper.add_child(list)
 var title := Label.new()
 title.text = "开发人员名单"
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size",34)
 list.add_child(title)
 var people := preload("res://scripts/ui/credits_data.gd").TEXT.strip_edges().split("\n\n",false)
 for index in people.size():
  var entry: String = people[index].strip_edges()
  var split := entry.find("\n")
  var heading := HBoxContainer.new()
  heading.add_theme_constant_override("separation",20)
  list.add_child(heading)
  var portrait := TextureRect.new()
  portrait.texture = load("res://assets/ui/credits/treble.jpg" if index == 0 else "res://assets/ui/credits/kairos.jpg")
  portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  portrait.custom_minimum_size = Vector2(76,76)
  heading.add_child(portrait)
  var name_label := Label.new()
  name_label.text = entry.substr(0,split) if split>=0 else entry
  name_label.add_theme_font_size_override("font_size",26)
  heading.add_child(name_label)
  var text := Label.new()
  text.text = entry.substr(split+1) if split>=0 else ""
  text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  text.add_theme_font_size_override("font_size",22)
  list.add_child(text)
 var back := Button.new()
 back.text = "返回主界面"
 back.custom_minimum_size = Vector2(320,60)
 back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 back.pressed.connect(func(): closed.emit())
 list.add_child(back)
