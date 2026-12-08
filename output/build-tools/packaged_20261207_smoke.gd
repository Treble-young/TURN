extends SceneTree
func _initialize(): run.call_deferred()
func run():
 assert(FileAccess.file_exists("res://assets/ui/stats/regions.json"))
 assert(not FileAccess.file_exists("res://tests/feedback_credits_test.gd"))
 var e = root.get_node("Expedition")
 e.SAVE_PATH = "user://packaged_export_test.save"
 change_scene_to_file("res://scenes/ui/main_menu.tscn")
 await scene_changed
 current_scene._open_credits()
 await process_frame
 e.start_run(20261207)
 assert(e.gold==3 and e.maps.size()==3)
 change_scene_to_file("res://scenes/expedition/route_map.tscn")
 await scene_changed
 assert(e.has_save())
 assert(e.load_checkpoint())
 e.current_kind=e.Kind.BOSS
 e.node_pending=true
 e.floor_number=3
 set_meta("battle_map_override","res://scenes/maps/levels/f3_boss.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 current_scene.set_process(false)
 var boss = get_nodes_in_group("enemies")[0]
 assert(boss.health==4096)
 assert(boss.sprite.sprite_frames.get_frame_count(&"light_attack")==16)
 current_scene.player.set_physics_process(false)
 current_scene._victory()
 await scene_changed
 await create_timer(0.6).timeout
 assert(current_scene.scene_file_path.ends_with("journey_result.tscn") and not e.has_save())
 e.start_run(20261207)
 e.current_kind=e.Kind.BATTLE
 e.node_pending=true
 var progress = load("res://scripts/characters/experience_progress.gd").new()
 e.win_battle(90,progress,true)
 progress.free()
 change_scene_to_file("res://scenes/expedition/battle_rewards.tscn")
 await scene_changed
 assert(current_scene.card_views.has("gold"))
 print("PACKAGED_SMOKE_PASS: main/credits/3 floors/save-load/third boss/ending/standalone rewards; ",OS.get_executable_path())
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
