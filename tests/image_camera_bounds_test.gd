extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var e = root.get_node("Expedition")
 e.start_run(1)
 e.current_kind = e.Kind.BATTLE
 e.node_pending = true
 set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena = current_scene
 arena.set_process(false)
 arena.player.set_physics_process(false)
 var map = arena.battle_map
 var enlarged: Rect2 = map.image_bounds()
 var movement: Rect2 = map.movement_bounds()
 map.image_map_scale = 1
 assert(enlarged.size.is_equal_approx(map.image_bounds().size*1.25))
 assert(movement.size.is_equal_approx(map.movement_bounds().size*1.25))
 map.image_map_scale = 1.25
 var camera = arena.follow_camera
 for dimensions in [Vector2i(1152,648),Vector2i(1600,900),Vector2i(1200,900),Vector2i(1920,800)]:
  root.size = dimensions
  await process_frame
  for index in range(72):
   var angle := TAU*index/72.0
   arena.player.position = map.constrain_point(movement.get_center()+Vector2.from_angle(angle)*3000,16)
   camera._process(1)
   var half: Vector2 = camera.get_viewport_rect().size/camera.zoom/2
   var view := Rect2(camera.global_position-half,half*2)
   assert(view.position.x>=enlarged.position.x-0.01 and view.position.y>=enlarged.position.y-0.01)
   assert(view.end.x<=enlarged.end.x+0.01 and view.end.y<=enlarged.end.y+0.01)
 root.size = Vector2i(1152,648)
 arena.player.position = map.constrain_point(movement.get_center()-Vector2(0,3000),16)
 camera._process(1)
 await process_frame
 await process_frame
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/enlarged-map-top-edge.png")
 print("PASS: map and ellipse +25%, 72 boundary directions across 4 aspect ratios never expose outside image")
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream = null
 await process_frame
 quit()
