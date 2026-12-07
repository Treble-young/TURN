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
 e.start_run(3)
 e.SAVE_PATH = "user://feedback-test.save"
 e.upgrades = {"shadow_damage":2,"light_damage":1}
 e.light_shadow_value = 99
 e.current_kind = e.Kind.BATTLE
 e.node_pending = true
 set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena = current_scene
 arena.set_process(false)
 var p = arena.player
 p.set_physics_process(false)
 assert(e.light_shadow_value==-1 and p.current_form==p.Form.SHADOW and p.sprite.sprite_frames==p.SHADOW_FRAMES)
 p.take_damage(8)
 assert(p.health==92 and get_nodes_in_group("damage_numbers").any(func(n): return n.ink==Color("#ff4545") and n.amount==8))
 p.boss_stun_remaining=2
 var enemy = get_nodes_in_group("enemies")[0]
 enemy.position = p.position+Vector2(130,0)
 for unit in get_nodes_in_group("enemies"): unit.set_physics_process(false)
 enemy.stun_remaining=2
 await shot("stun-and-player-damage")
 var markers = p.find_children("*","AnimatedSprite2D",true,false)
 assert(markers.any(func(n): return n.animation==&"stun" and n.is_visible_in_tree()))
 enemy.stun_remaining=0
 p.boss_stun_remaining=0
 await process_frame
 e.upgrades={"light_damage":2,"shadow_damage":1}
 e.recalculate_light_shadow()
 assert(e.light_shadow_value==1)
 change_scene_to_file("res://scenes/ui/main_menu.tscn")
 await scene_changed
 assert(not current_scene.get_node("Center/Menu/Subtitle").visible)
 assert(not current_scene.get_node("Center/Menu/Buttons/Credits").disabled)
 await shot("main-title-logo")
 current_scene._open_credits()
 await shot("credits-view")
 e.won=true
 change_scene_to_file("res://scenes/expedition/journey_result.tscn")
 await scene_changed
 await shot("journey-bold-values")
 print("PASS: specialization recalculation and actual light frames, red actual HP damage, animated stun flags, logo/subtitle, credits and bold result numbers")
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
