extends SceneTree
const SKILLS = preload("res://scripts/upgrades/skill_catalog.gd")
var e: Node
func _initialize(): run.call_deferred()
func run():
 e = root.get_node("Expedition")
 e.SAVE_PATH = "res://.godot/relic-v2-test.save"
 e.start_run(200,1)
 var ui = load("res://scripts/expedition/expedition_ui.gd")
 assert(e.ITEMS.size()==29)
 for id in e.ITEMS: assert(ui.relic_icon(id)!=null)
 assert(e.ITEMS.blade.name=="淬火长刃" and e.damage(1)==18)
 e._award_item("blade")
 assert(e.damage(1)==23)
 e._award_item("light_blessing")
 assert(e.initial_player_form()==0)
 e.pending_upgrades=1
 for i in 100:
  e.upgrade_choices.clear()
  e.run_seed=i
  var types=[]
  for id in e.next_upgrade_choices():
   var kind=SKILLS.SKILLS[id].type
   assert(not types.has(kind))
   types.append(kind)
  assert(types.has(0) and types.size()==3)
 e.start_run(200,1)
 e._award_item("shadow_blessing")
 e.upgrades={"light_damage":3}
 e.recalculate_light_shadow()
 assert(e.initial_player_form()==1)
 e.pending_upgrades=1
 assert(e.next_upgrade_choices().any(func(id): return SKILLS.SKILLS[id].type==1))
 for i in 1000: assert(not e._roll_item() in ["light_blessing","shadow_blessing"])
 e.start_run(200,1)
 var world=Node2D.new()
 root.add_child(world)
 var player=load("res://scenes/characters/player.tscn").instantiate()
 player.show_form_debug=false
 world.add_child(player)
 player.set_physics_process(false)
 e.relics={"arcane_scroll":1,"giant_armor":1}
 for i in 3:
  player._hurt_timer=0
  player.take_damage(20)
 assert(player.health==97 and player.protected_hits_used==3)
 player._hurt_timer=0
 player.take_damage(20)
 assert(player.health==79)
 # Invulnerability must not consume protected hits.
 player.protected_hits_used=0
 player.take_damage(20)
 assert(player.protected_hits_used==0)
 e.relics={"undying_flame":1}
 player.health=60
 assert(is_equal_approx(player.form_attack_damage(true),22.0))
 player.restore_health(20)
 assert(is_equal_approx(player.form_attack_damage(true),20.0))
 e.relics={"shadow_cloak":1,"holy_wings":1,"wind_boots":1,"dragon_fang":1}
 player.current_form=player.Form.SHADOW
 assert(is_equal_approx(player.relic_move_multiplier(),1.1))
 assert(is_equal_approx(player.form_attack_damage(true),25.2))
 player.current_form=player.Form.LIGHT
 assert(is_equal_approx(player.relic_move_multiplier(),1.1))
 assert(is_equal_approx(player.form_attack_damage(false),30.8))
 player.bind_with_web(60)
 player._physics_process(5.9)
 assert(player.web_health==60)
 player._physics_process(.11)
 assert(player.web_health==0 and not player.web_sprite.visible)
 player.bind_with_web(60)
 player._cut_web(60)
 assert(player.web_health==0)
 e.relics={"frailty_seal":1,"eternal_frost":1}
 var enemy=load("res://scenes/enemies/enemy.tscn").instantiate()
 var raw=load("res://assets/enemies/goblin.tres")
 enemy.stats=raw
 world.add_child(enemy)
 enemy.set_physics_process(false)
 assert(is_equal_approx(enemy.stats.max_health,raw.max_health*.9))
 assert(is_equal_approx(enemy.stats.move_speed,raw.move_speed*.9))
 var boss=load("res://scenes/enemies/enemy.tscn").instantiate()
 boss.stats=raw
 boss.is_boss=true
 world.add_child(boss)
 boss.set_physics_process(false)
 assert(boss.stats.max_health==raw.max_health and boss.stats.move_speed==raw.move_speed)
 world.queue_free()
 await process_frame
 # Event selection must remain stable across UI refreshes, never repeat, persist in save.
 e.start_run(200,1)
 var ids=[]
 for floor_no in range(1,4):
  e.floor_number=floor_no
  for row in 3:
   e.stage=row
   e.lane=0
   e.current_kind=e.Kind.ENCOUNTER
   e.node_pending=true
   e.current_event=null
   e.event_followup=null
   var ev=e.current_story_event()
   assert(e.current_story_event()==ev)
   if not ev.event_id.is_empty():
    assert(not ids.has(ev.event_id))
    ids.append(ev.event_id)
 e.node_pending=false
 assert(e.save_checkpoint())
 e.start_run(201,1)
 assert(e.seen_events.is_empty())
 assert(e.load_checkpoint() and e.seen_events==ids)
 e.delete_save()
 e.seen_events.clear()
 for ev in load("res://assets/events/catalog.tres").events: e.seen_events.append(ev.event_id)
 e.current_event=null
 e.event_followup=null
 e.node_pending=true
 assert(e.current_story_event().event_id.is_empty() and not e.node_pending)
 var order=load("res://assets/events/light_shadow_order.tres")
 for floor_no in range(1,4): assert(order.available_on(floor_no))
 e.current_kind=e.Kind.ENCOUNTER
 e.node_pending=true
 e.event_followup=order
 assert(e.choose_event(0) and e.relics.has("light_blessing"))
 assert(not e.relics.has("shadow_blessing"))
 # Rest-only ink reward, no event reward.
 e.start_run(1,1)
 e.relics={"traveler_ink":1}
 e.maps[0][0][0]=e.Kind.REST
 var before:int=e.gold
 assert(e.enter_node(0,0) and e.gold==before+5)
 assert(e._reward_event_completion().is_empty() and e.gold==before+5)
 print("PASS: catalog icons, form bonuses, scroll/armor, missing health attack, frost/boss immunity, web lifetime, blessing guarantees, event uniqueness/save, rest gold")
 # Check victory XP reaches progress and heals level-up in an actual arena.
 e.start_run(5,1)
 e.current_kind=e.Kind.BATTLE
 e.node_pending=true
 e.stage=0
 e.lane=0
 e.relics={"victory_badge":1,"coin":1,"light_blessing":1,"arcane_scroll":1}
 set_meta("battle_map_override","res://scenes/maps/events/rain_cave.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena=current_scene
 arena.set_process(false)
 arena.player.set_physics_process(false)
 assert(arena.player.current_form==arena.player.Form.SHADOW and arena.player.protected_hits_used==0)
 arena.progress.experience=13
 arena.player.health=40
 arena._victory()
 assert(e.total_experience==3 and e.level==2 and e.health==44)
 assert(e.battle_rewards.gold==5)
 await create_timer(1.5).timeout
 for child in root.get_node("MusicManager").get_children():
  if child is AudioStreamPlayer:
   child.stop()
   child.stream=null
 unload_current_scene()
 await process_frame
 print("PASS: victory XP, level healing, gold and settlement transition")
 quit()

