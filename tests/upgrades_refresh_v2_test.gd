extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var e=root.get_node("Expedition")
 e.start_run(30,1)
 e.SAVE_PATH="res://.godot/refresh-skills-test.save"
 assert(e.SKILLS.SKILLS.size()==28 and e.SKILLS.SKILLS.size.max==1)
 e.pending_upgrades=2
 e.gold=100
 e.relics={"light_blessing":1}
 var seen=[]
 var count=0
 while true:
  var choices=e.next_upgrade_choices()
  var types=[]
  for id in choices:
   assert(not seen.has(id))
   seen.append(id)
   var kind=e.SKILLS.SKILLS[id].type
   assert(not types.has(kind))
   types.append(kind)
  assert(types.has(0))
  if not e.can_refresh_upgrades(): break
  var gold_before:int=e.gold
  assert(e.refresh_upgrades())
  count+=1
  assert(e.gold==gold_before-count)
 assert(count>1 and not e.refresh_upgrades())
 e.node_pending=false
 assert(e.save_checkpoint())
 var saved_count:int=e.upgrade_refresh_count
 e.start_run(31,1)
 assert(e.load_checkpoint() and e.upgrade_refresh_count==saved_count)
 assert(e.choose_upgrade(e.upgrade_choices[0]))
 assert(e.refresh_upgrade_price()==1 and e.upgrade_seen.is_empty())
 e.delete_save()
 e.upgrades={"falloff":2,"slow":3,"charge_guard":2,"dark_moon":2,"execute":1,"shadow_aura":3,"heal_turn":3,"flow":3}
 e.relics={}
 var world=Node2D.new()
 root.add_child(world)
 var p=load("res://scenes/characters/player.tscn").instantiate()
 p.show_form_debug=false
 world.add_child(p)
 p.set_physics_process(false)
 var enemy=load("res://scenes/enemies/enemy.tscn").instantiate()
 enemy.stats=load("res://assets/enemies/goblin.tres").duplicate()
 enemy.stats.max_health=1000
 enemy.position=p.position+Vector2(40,0)
 world.add_child(enemy)
 enemy.set_physics_process(false)
 p.current_form=p.Form.LIGHT
 assert(is_equal_approx(enemy.movement_slow_fraction,.15))
 p.deal_skill_hit(enemy,1,false)
 assert(enemy.stun_remaining==1)
 p.health=100
 p.is_charging=true
 p.take_damage(20)
 assert(p.health==90)
 p.is_charging=false
 p._hurt_timer=0
 p.current_form=p.Form.SHADOW
 assert(enemy.movement_slow_fraction==0)
 enemy.health=400
 p.deal_skill_hit(enemy,10,true)
 assert(is_equal_approx(enemy.health,388))
 enemy.health=1000
 p.aura_remaining=1
 p._process_shadow_aura(1)
 assert(is_equal_approx(enemy.health,1000-p.form_attack_damage(true)*.6))
 e.upgrades.erase("execute")
 p.health=20
 for i in 12: p._finish_transformation()
 assert(p.health==40 and p.turn_heals==5 and p.flow_stacks==5)
 assert(is_equal_approx(p.relic_move_multiplier(),1.45))
 e.upgrades={"mark":3}
 enemy.health=1000
 enemy.form_mark=-1
 p.deal_skill_hit(enemy,1,false)
 p.deal_skill_hit(enemy,1,true)
 assert(is_equal_approx(enemy.health,1000-2-p.form_attack_damage(true)*1.5))
 e.upgrades={"size":1,"falloff":2}
 enemy.health=1000
 var blade=load("res://scripts/projectiles/light_blade.gd").new()
 blade.owner_player=p
 blade.damage=10
 blade.full_health_bonus=.2
 blade.position=enemy.position
 world.add_child(blade)
 blade._physics_process(0)
 assert(is_equal_approx(enemy.health,988))
 e.upgrades={"dark_moon":2}
 p.current_form=p.Form.SHADOW
 p.facing_right=true
 p.is_attacking=true
 p._attack_hit=false
 p.combo_stage=3
 p._play_animation(&"attack")
 p.sprite.frame=2
 enemy.stun_remaining=0
 p._attack_hit=false
 p._on_attack_frame()
 assert(enemy.stun_remaining==1)
 world.queue_free()
 await process_frame
 # UI remains paused, shows incrementing cost and supports sequential selections.
 e.start_run(32,1)
 e.pending_upgrades=2
 e.gold=12
 var picker=load("res://scripts/upgrades/upgrade_picker.gd").new()
 root.add_child(picker)
 picker.begin()
 assert(paused and picker.choosing)
 picker._refresh()
 assert(e.gold==11 and e.refresh_upgrade_price()==2)
 if DisplayServer.get_name()!="headless":
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/upgrade-refresh.png")
 picker._choose(e.upgrade_choices[0])
 assert(paused and e.refresh_upgrade_price()==1 and e.pending_upgrades==1)
 picker._choose(e.upgrade_choices[0])
 assert(not paused and not picker.choosing)
 picker.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer: sound.stop(); sound.stream=null
 await process_frame
 print("PASS: 28 skills, cumulative exclusion, escalating price/reset, blessing/type guarantees, save, light aura/stun/charge guard, execute, 60% shadow aura, capped healing/flow, mark and refresh UI")
 quit()
