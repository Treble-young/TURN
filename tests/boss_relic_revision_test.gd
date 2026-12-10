extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var e=root.get_node("Expedition")
 e.start_run(1,1)
 e.SAVE_PATH="res://.godot/boss-revision-test.save"
 assert(e.gold==12 and e.journey_gold==12)
 assert(e.ITEMS.salvage_die.icon==18 and e.ITEMS.stone_bracer.icon==16)
 var smith=load("res://assets/events/blacksmith.tres")
 assert(smith.choices.size()==3 and smith.choices[0].gold_cost==9 and smith.choices[1].gold_cost==15)
 e.node_pending=true
 e.current_kind=e.Kind.ENCOUNTER
 e.event_followup=smith
 e.gold=14
 assert(not e.can_choose_event(1))
 e.gold=15
 assert(e.choose_event(1) and e.gold==0 and e.relics.has("fine_soft_armor"))
 e.start_run(1,1)
 e.floor_number=3
 e.current_kind=e.Kind.BOSS
 e.node_pending=true
 e.relics={"light_blessing":1,"shadow_blessing":1}
 set_meta("battle_map_override","res://scenes/maps/levels/f3_boss.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena=current_scene
 arena.set_process(false)
 var p=arena.player
 p.set_physics_process(false)
 assert(p.current_form==p.Form.SHADOW)
 p.health=100
 p.take_damage(20)
 assert(p.health==82)
 p._hurt_timer=0
 p.current_form=p.Form.LIGHT
 p.take_damage(20)
 assert(p.health==64)
 e.relics={"fine_soft_armor":1,"giant_armor":1,"light_blessing":1}
 p._hurt_timer=0
 p.take_damage(100)
 assert(p.health==55)
 p._hurt_timer=0
 p.take_damage(5)
 assert(is_equal_approx(p.health,51))
 e.relics={"fine_soft_armor":1,"arcane_scroll":1}
 p._hurt_timer=0
 p.take_damage(100)
 assert(is_equal_approx(p.health,50))
 var boss=get_nodes_in_group("enemies")[0]
 boss.set_physics_process(false)
 var before=get_nodes_in_group("enemies").size()
 boss.begin("to_shadow")
 boss._animation_finished()
 assert(get_nodes_in_group("enemies").size()==before+5)
 for enemy in get_nodes_in_group("enemies"):
  enemy.set_physics_process(false)
  if enemy!=boss:
   assert(enemy.stats.experience_reward==0 and not enemy.is_boss)
   assert(enemy.global_position.distance_to(boss.global_position)<150)
 boss.begin("to_light")
 boss._animation_finished()
 assert(get_nodes_in_group("enemies").size()==before+10)
 # Each spawned skeleton remains in the arena enemy group, so normal clearing waits for it.
 p.boss_stun_remaining=0
 boss.light=false
 boss.is_attacking=false
 boss.form_time=28
 boss.skill_one=9
 boss.skill_two=10
 boss.cooldown=2
 p.position=Vector2(450,380)
 boss.position=p.position+Vector2(200,0)
 boss._physics_process(0)
 assert(is_equal_approx(boss.velocity.length(),180))
 boss.begin("roar")
 boss.sprite.frame=4
 assert(p.boss_slow_remaining==3)
 Input.action_press("move_right")
 p._physics_process(.01)
 Input.action_release("move_right")
 assert(is_equal_approx(p.velocity.length(),p.move_speed*.2))
 current_scene.queue_free()
 await process_frame
 # New-run entry must start the shared black transition before changing scenes.
 change_scene_to_file("res://scenes/ui/main_menu.tscn")
 await scene_changed
 current_scene._enter_expedition(5,1)
 assert(root.get_node("TideTransition").busy)
 await create_timer(1.3).timeout
 assert(current_scene.scene_file_path.ends_with("route_map.tscn") and e.gold==12)
 e.delete_save()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 unload_current_scene()
 await process_frame
 print("PASS: icon mapping, 12 starting gold, smith costs/armor, form mitigation/cap/scroll, 5 skeletons each turn, 180 speed, 80% roar slow, new-run black transition")
 quit()
