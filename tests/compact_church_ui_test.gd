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
 e.SAVE_PATH="user://church-modal-test.save"
 e.start_run(2)
 e.save_checkpoint()
 change_scene_to_file("res://scenes/ui/main_menu.tscn")
 await scene_changed
 current_scene._on_start_game_pressed()
 await shot("resume-compact-paper")
 current_scene.resume_overlay.queue_free()
 current_scene._open_credits()
 await shot("credits-plain-paper")
 e._award_item("blade")
 e.current_kind=e.Kind.ENCOUNTER
 e.node_pending=true
 e.event_followup=load("res://assets/events/church.tres")
 change_scene_to_file("res://scenes/events/story_event.tscn")
 await scene_changed
 var view=current_scene
 view._open_exchange(0)
 view._confirm_exchange("blade")
 var modal=view.exchange_confirmation
 assert(not modal is Window)
 await shot("church-parchment-confirm")
 view._confirm_exchange("blade")
 assert(view.exchange_confirmation==modal)
 modal._resolve(false)
 assert(e.relics.has("blade") and e.node_pending)
 await process_frame
 view._confirm_exchange("blade")
 view.exchange_confirmation._resolve(true)
 assert(not e.node_pending and not e.relics.has("blade") and e.used_relic_slots()==1)
 print("PASS: compact resume, supplied credits background, church styled confirm/cancel/no duplicate grant")
 e.delete_save()
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
