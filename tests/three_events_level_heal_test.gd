extends SceneTree
func _initialize(): run.call_deferred()
func prepare(e,id):
 e.current_kind=e.Kind.ENCOUNTER
 e.node_pending=true
 e.event_followup=load("res://assets/events/"+id+".tres")
func run():
 var e=root.get_node("Expedition")
 e.SAVE_PATH="user://three-events-test.save"
 e.start_run(1,1)
 var rain=load("res://assets/events/rain_cave.tres")
 var snow=load("res://assets/events/blizzard_village.tres")
 var town=load("res://assets/events/peaceful_town.tres")
 for floor_number in range(1,4):
  assert(rain.available_on(floor_number)==(floor_number<=2))
  assert(snow.available_on(floor_number)==(floor_number>=2))
  assert(town.available_on(floor_number))
 assert(load("res://assets/events/catalog.tres").events.has(town))
 prepare(e,"rain_cave")
 e.health=95
 assert(e.choose_event(1) and e.health==100 and not e.node_pending)
 prepare(e,"peaceful_town")
 e.gold=11
 assert(not e.choose_event(0) and e.gold==11)
 e.gold=20
 e.health=40
 assert(e.choose_event(0) and e.gold==8 and e.health==58)
 prepare(e,"peaceful_town")
 e.gold=10
 assert(e.choose_event(1) and e.gold in [0,8] and e.relics.size()==1)
 prepare(e,"peaceful_town")
 var guild_before: int = e.gold
 assert(e.choose_event(2) and e.gold==guild_before+8)
 prepare(e,"blizzard_village")
 e.health=8
 assert(not e.can_choose_event(1))
 e.health=20
 assert(e.choose_event(1) and e.health==12)
 prepare(e,"blizzard_village")
 assert(e.choose_event(0) and e.node_pending and e.current_story_event().choices.size()==1)
 assert(e.choose_event(0) and e.current_kind==e.Kind.BATTLE and e.event_battle_pending)
 assert(get_meta("battle_map_override")=="res://scenes/maps/events/yeti_village.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena=current_scene
 arena.set_process(false)
 arena.player.set_physics_process(false)
 assert(arena.battle_map.scene_file_path.ends_with("yeti_village.tscn"))
 var hp:float=arena.player.health
 var maximum:float=arena.player.max_health
 arena.progress.add_experience(37)
 assert(arena.player.max_health==maximum+8 and arena.player.health==hp+8)
 arena.player.health=arena.player.max_health-1
 arena.progress.add_experience(arena.progress.experience_required())
 assert(arena.player.health==arena.player.max_health-1)
 var p=arena.player
 e._award_item("sun_covenant")
 assert(is_equal_approx(p.form_attack_damage(false),(p.attack_damage+4)*1.5))
 assert(is_equal_approx(p.form_attack_damage(true),p.attack_damage*0.75))
 prepare(e,"rain_cave")
 assert(e.choose_event(0) and get_meta("battle_map_override").ends_with("rain_cave.tscn"))
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 assert(current_scene.battle_map.scene_file_path.ends_with("rain_cave.tscn"))
 current_scene.set_process(false)
 e.start_run(3)
 e.current_kind=e.Kind.REST
 e.node_pending=true
 e.experience=14
 e.health=40
 assert(e.study_swordsmanship() and e.level==2 and e.health==44)
 for id in e.ITEMS:e._award_item(id)
 prepare(e,"peaceful_town")
 e.gold=10
 assert(not e.choose_event(1) and e.gold==10)
 print("PASS: floor eligibility, heal/cost/relic/commission, low HP guard, single-choice ambush, both event battle scenes, multi-level heal/cap, rest level heal, covenant 1.5/0.75, exhausted relic guard")
 e.delete_save()
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
