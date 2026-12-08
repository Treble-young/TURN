extends Control
var player: Node
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shader := Shader.new()
 shader.code = """shader_type canvas_item;
 render_mode unshaded;
 uniform float strength = 0.0;
 void fragment(){
  float edge = min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y));
  float alpha = (1.0-smoothstep(0.0,0.19,edge))*0.65*strength;
  COLOR = vec4(0.85,0.015,0.025,alpha);
 }
 """
 var ink := ShaderMaterial.new()
 ink.shader=shader
 material=ink
func _process(_delta: float) -> void:
 var active: bool = is_instance_valid(player) and not player.is_dead and not player.combat_locked and player.health/player.max_health<0.15
 visible=active
 material.set_shader_parameter("strength",1.0 if active else 0.0)
 queue_redraw()
func _draw() -> void: draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)
