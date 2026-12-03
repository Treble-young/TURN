extends SceneTree
func _initialize(): run.call_deferred()
func shot(file):
 await process_frame
 await process_frame
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/"+file+".png")
func run():
 var e = root.get_node("Expedition")
 var varied := false
 for seed in range(20):
  e.start_run(seed)
  assert(e.maps.size()==3 and e.gold==6)
  for floor_map in e.maps:
   if not floor_map[5].has(-1): varied = true
 assert(varied)
 e.experience = 7
 change_scene_to_file("res://scenes/expedition/route_map.tscn")
 await scene_changed
 await shot("route-xp-fixed")
 var header = current_scene.shared_header
 assert(not header._experience_bar.visible)
 e.current_kind = e.Kind.SHOP
 e.node_pending = true
 e.offers.assign(["eclipse_shield","phoenix_feather","pilgrim_chalice"])
 change_scene_to_file("res://scenes/events/story_event.tscn")
 await scene_changed
 await shot("shop-wrapped-options")
 for card in current_scene.choices.get_children(): assert(card.size.x<=450.1)
 current_scene._shop_leave()
 assert(root.get_node("TideTransition").busy)
 await scene_changed
 await create_timer(0.6).timeout
 e.current_kind = e.Kind.BATTLE
 e.node_pending = true
 set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 current_scene.set_process(false)
 current_scene.player.set_physics_process(false)
 e.pending_upgrades = 1
 current_scene._victory()
 await scene_changed
 await create_timer(0.6).timeout
 assert(current_scene.scene_file_path.ends_with("battle_rewards.tscn"))
 await shot("standalone-rewards")
 current_scene._upgrade()
 assert(paused)
 await shot("upgrade-with-header")
 var picker = current_scene.picker
 picker._choose(e.upgrade_choices[0])
 assert(not paused)
 var headers = current_scene.find_children("ExpeditionHeader","Control",true,false)
 headers[0]._open_upgrade_history()
 await shot("rewards-upgrade-history")
 current_scene._leave()
 await scene_changed
 await create_timer(0.6).timeout
 assert(current_scene.scene_file_path.ends_with("route_map.tscn"))
 print("PASS: 3 floors, starting gold 6, gaps not fixed, route XP; bounded shop; node return transition; standalone rewards, header inventories, picker and return transition")
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream = null
 await process_frame
 quit()
