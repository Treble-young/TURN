extends SceneTree
func _initialize(): run.call_deferred()
func shot(name):
 await process_frame
 await process_frame
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/"+name+".png")
func run():
 var e=root.get_node("Expedition")
 e.SAVE_PATH="user://feedback-v2-test.save"
 for difficulty in range(3):
  e.start_run(1,difficulty)
  var enemy=load("res://scenes/enemies/enemy.tscn").instantiate()
  enemy.stats=load("res://assets/enemies/goblin.tres")
  root.add_child(enemy)
  enemy.set_physics_process(false)
  assert(is_equal_approx(enemy.stats.max_health,load("res://assets/enemies/goblin.tres").max_health*[0.8,1.0,1.2][difficulty]))
  assert(e.EXPERIENCE_PERCENT[difficulty]==100)
  enemy.take_damage(1)
  assert(enemy.sprite.modulate.g<0.3)
  enemy.queue_free()
 await process_frame
 e.start_run(4,1)
 e.current_kind=e.Kind.BATTLE
 e.node_pending=true
 set_meta("battle_map_override","res://scenes/maps/levels/f1_level_01.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena=current_scene
 arena.set_process(false)
 arena.player.set_physics_process(false)
 for unit in get_nodes_in_group("enemies"):unit.set_physics_process(false)
 var necro=arena._spawn("necromancer",Vector2(750,350))
 necro.set_physics_process(false)
 necro._begin_special(&"summon")
 necro.sprite.frame=4
 assert(necro.summoned_count==2)
 var vignette
 for node in arena.find_children("*","Control",true,false):
  if node.get_script()==load("res://scripts/ui/low_health_vignette.gd"):vignette=node
 arena.player.health=15
 vignette._process(0)
 assert(not vignette.visible)
 arena.player.health=14
 arena.battle_hud.update_health(14,100)
 vignette._process(0)
 assert(vignette.visible)
 await shot("critical-health-vignette")
 arena.player.health=25
 vignette._process(0)
 assert(not vignette.visible)
 e.journey_damage=123456
 e.journey_kills=99
 e.won=true
 change_scene_to_file("res://scenes/expedition/journey_result.tscn")
 await scene_changed
 await shot("journey-atlas-digits")
 assert(current_scene.find_children("*","HBoxContainer",true,false).size()==7)
 change_scene_to_file("res://scenes/ui/main_menu.tscn")
 await scene_changed
 current_scene._open_credits()
 await shot("credits-with-avatars")
 assert(current_scene.find_children("*","TextureRect",true,false).any(func(n):return n.texture.resource_path.ends_with("kairos.jpg")))
 print("PASS: 0.8/1/1.2 difficulty, equal XP, hit flash, two skeletons, strict low-health edge indicator, atlas result numbers and updated credits avatars")
 e.delete_save()
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
