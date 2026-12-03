extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var e = root.get_node("Expedition")
 e.start_run(1)
 var map = load("res://scenes/maps/levels/f1_level_01.tscn").instantiate()
 root.add_child(map)
 for style in range(1,9):
  map.background_style = style
  var region = map.movement_bounds()
  var radii: Vector2 = region.size/2-Vector2.ONE*16
  for angle in range(360):
   var point: Vector2 = region.get_center()+Vector2.from_angle(deg_to_rad(angle))*2000
   var constrained: Vector2 = map.constrain_point(point,16)
   assert(((constrained-region.get_center())/radii).length()<=1.00001)
   assert(map.constrain_point(constrained,16).distance_to(constrained)<0.001)
  assert(map.constrain_point(region.get_center(),16)==region.get_center())
 map.background_style = 0
 assert(map.constrain_point(Vector2(-999,-999),16)==map.arena_bounds.position+Vector2(16,16))
 map.queue_free()
 await process_frame
 e.current_kind = e.Kind.BATTLE
 e.node_pending = true
 set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena = current_scene
 arena.player.set_physics_process(false)
 arena.player.position = Vector2(-500,-500)
 arena._process(0)
 var bounds: Rect2 = arena.battle_map.movement_bounds()
 assert(((arena.player.position-bounds.get_center())/(bounds.size/2-Vector2.ONE*16)).length()<=1.00001)
 for enemy in get_nodes_in_group("enemies"):
  enemy.position = Vector2(-1000,1000)
  enemy._constrain_to_map()
  var center: Vector2 = enemy.to_global(enemy.get_node("CollisionShape2D").position)
  assert(((center-bounds.get_center())/(bounds.size/2-Vector2.ONE*enemy.stats.body_radius)).length()<=1.00001)
 print("PASS: 8 image styles, 360-direction ellipse projection, radius margins, rectangular TileMap fallback, player and enemy bounds")
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream = null
 await process_frame
 quit()
