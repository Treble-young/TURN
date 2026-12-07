extends SceneTree
func _initialize(): run.call_deferred()
func shot(name):
 await process_frame
 await process_frame
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/"+name+".png")
func run():
 var e = root.get_node("Expedition")
 e.SAVE_PATH = "user://preview-presentation-test.save"
 e.start_run(1)
 for data in [{},{"shadow_damage":2},{"light_damage":2}]:
  e.upgrades=data
  var player = load("res://scenes/characters/player.tscn").instantiate()
  root.add_child(player)
  player.set_physics_process(false)
  assert(player.current_form == (player.Form.SHADOW if e.light_shadow_value<=0 else player.Form.LIGHT))
  player.queue_free()
 e.upgrades.clear()
 e.recalculate_light_shadow()
 assert(e.save_checkpoint())
 change_scene_to_file("res://scenes/ui/main_menu.tscn")
 await scene_changed
 current_scene._on_start_game_pressed()
 await shot("resume-portrait-paper")
 current_scene.resume_overlay.queue_free()
 current_scene._open_credits()
 await shot("credits-new-background")
 change_scene_to_file("res://scenes/expedition/route_map.tscn")
 await scene_changed
 current_scene.selected=Vector2i(0,0)
 current_scene._update_details()
 for label in current_scene.details.find_children("*","Label",true,false):
  assert(not label.text.contains("战斗地图") and not label.text.contains("地图预览"))
 assert(current_scene.details.find_children("*","TextureRect",true,false).is_empty())
 await shot("battle-preview-no-map")
 print("PASS: zero/negative shadow and positive light entry, both supplied backgrounds, battle preview hides map section")
 e.delete_save()
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
