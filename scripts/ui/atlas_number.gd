extends Control
const DIGITS := preload("res://assets/ui/stats/digits.png")
var text := "0"
var height := 38.0
var regions: Dictionary
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 regions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/stats/regions.json"))
 var width := 0.0
 for character in text:
  if not character.is_valid_int(): continue
  var region: Array=regions.digits[int(character)]
  width += float(region[2])/float(region[3])*height+3
 custom_minimum_size=Vector2(width,height+4)
 queue_redraw()
func _draw() -> void:
 if regions.is_empty(): return
 var x := 0.0
 for character in text:
  if not character.is_valid_int(): continue
  var source: Array=regions.digits[int(character)]
  var region := Rect2(source[0],source[1],source[2],source[3])
  var dimensions := Vector2(region.size.x/region.size.y*height,height)
  draw_texture_rect_region(DIGITS,Rect2(Vector2(x,2),dimensions),region)
  x += dimensions.x+3
