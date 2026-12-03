extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var e = root.get_node("Expedition")
 e.start_run(1)
 var total := 0
 for file in DirAccess.get_files_at("res://scenes/maps/levels"):
  if not file.ends_with(".tscn"): continue
  var map = load("res://scenes/maps/levels/"+file).instantiate()
  root.add_child(map)
  assert(map._background_texture != null)
  var counts := {}
  for child in map.get_children():
   if child is TileMapLayer:
    counts[child] = child.get_used_cells().size()
    assert(not child.enabled)
  var markers = map.spawn_markers().size()
  map.background_style = 0
  for child in counts:
   assert(child.enabled and child.get_used_cells().size() == counts[child])
  assert(map.spawn_markers().size() == markers)
  for index in range(1,9):
   map.background_style = index
   assert(map._background_texture != null)
  map.queue_free()
  total += 1
 await process_frame
 e.current_kind = e.Kind.BATTLE
 e.node_pending = true
 set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 current_scene.set_process(false)
 current_scene.player.set_physics_process(false)
 await process_frame
 await process_frame
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/image-map-battle.png")
 print("PASS: ",total," maps use image backgrounds; 8 presets load, TileMap roundtrip preserves cells and spawn markers; live battle rendering")
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream = null
 await process_frame
 quit()
