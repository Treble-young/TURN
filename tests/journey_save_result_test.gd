extends SceneTree
func _initialize(): run.call_deferred()
func capture(name):
 await process_frame
 await process_frame
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/"+name+".png")
func run():
 var e = root.get_node("Expedition")
 e.SAVE_PATH = "user://automated_journey_test.save"
 e.delete_save()
 e.start_run(4)
 assert(e.gold==3)
 e.pending_upgrades=3
 e.upgrade_choices.assign(["light_damage"])
 e.choose_upgrade("light_damage")
 assert(e.light_shadow_value==1)
 e.upgrade_choices.assign(["shadow_damage"])
 e.choose_upgrade("shadow_damage")
 e.upgrade_choices.assign(["shadow_damage"])
 e.choose_upgrade("shadow_damage")
 assert(e.light_shadow_value==-1)
 e._award_item("blade")
 e.gold+=10
 assert(e.journey_gold==13 and e.journey_relics==1)
 assert(e.save_checkpoint())
 assert(e.save_checkpoint())
 var expected_maps: Array = e.maps.duplicate(true)
 e.enter_node(0,0)
 e.gold+=100
 assert(not e.save_checkpoint())
 assert(e.load_checkpoint())
 assert(e.gold==13 and e.stage==-1 and not e.node_pending and e.maps==expected_maps and e.light_shadow_value==-1 and e.journey_gold==13)
 change_scene_to_file("res://scenes/ui/main_menu.tscn")
 await scene_changed
 current_scene._on_start_game_pressed()
 assert(is_instance_valid(current_scene.resume_overlay))
 await capture("continue-journey-dialog")
 e.current_kind = e.Kind.BATTLE
 e.node_pending = true
 set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena = current_scene
 arena.set_process(false)
 arena.player.set_physics_process(false)
 assert(arena.player.current_form==arena.player.Form.SHADOW and is_equal_approx(arena.player.form_attack_damage(false),30))
 var enemy = get_nodes_in_group("enemies")[0]
 var hp: float = enemy.health
 enemy.take_damage(100000)
 assert(e.journey_kills==1 and e.journey_damage==hp)
 arena._defeat()
 await scene_changed
 await create_timer(0.5).timeout
 assert(current_scene.scene_file_path.ends_with("journey_result.tscn") and not e.has_save())
 await capture("journey-defeat")
 e.won=true
 change_scene_to_file("res://scenes/expedition/journey_result.tscn")
 await scene_changed
 await capture("journey-ending-one")
 e.start_run(2)
 e.SAVE_PATH = "user://automated_journey_test.save"
 var progress = load("res://scripts/characters/experience_progress.gd").new()
 for pair in [[e.Kind.BATTLE,3],[e.Kind.ELITE,5],[e.Kind.BOSS,7]]:
  e.current_kind=pair[0]
  e.node_pending=true
  e.floor_number=1
  e.win_battle(100,progress,true)
  assert(e.battle_rewards.gold==pair[1])
 progress.free()
 e.start_run(2)
 e.floor_number=3
 e.current_kind=e.Kind.BOSS
 e.node_pending=true
 set_meta("battle_map_override","res://scenes/maps/levels/f3_boss.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 current_scene.set_process(false)
 current_scene.player.set_physics_process(false)
 current_scene._victory()
 await scene_changed
 await create_timer(0.5).timeout
 assert(e.won and current_scene.scene_file_path.ends_with("journey_result.tscn") and e.battle_rewards.is_empty())
 print("PASS: checkpoint rollback/exact route/RNG and typed state, totals, specialization initial form, damage cap and kill count, death ending, resume dialog and victory result UI")
 e.delete_save()
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
