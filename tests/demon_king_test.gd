extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var e = root.get_node("Expedition")
 e.start_run(1,1)
 e.floor_number = 3
 e.current_kind = e.Kind.BOSS
 e.node_pending = true
 set_meta("battle_map_override","res://scenes/maps/levels/f3_boss.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var arena = current_scene
 arena.set_process(false)
 var p = arena.player
 p.set_physics_process(false)
 var boss = get_nodes_in_group("enemies")[0]
 boss.set_physics_process(false)
 assert(boss.health==4096 and boss.light and boss.skill_one==5 and boss.skill_two==3)
 boss.position = p.position+Vector2(250,0)
 boss.begin("light_attack")
 boss.sprite.frame = 8
 var bolts = get_nodes_in_group("demon_effects")
 assert(bolts.size()==3)
 assert(is_equal_approx(abs(bolts[0].direction.angle_to(bolts[1].direction)),deg_to_rad(37)))
 for bolt in bolts: bolt.queue_free()
 boss._animation_finished()
 boss.begin("to_shadow")
 boss._animation_finished()
 assert(not boss.light and p.boss_stun_remaining==2 and boss.form_time==28)
 p.boss_stun_remaining=0
 boss.begin("roar")
 boss.sprite.frame=4
 assert(boss.empowered and p.boss_slow_remaining==3)
 boss._animation_finished()
 boss.position = p.position+Vector2(60,0)
 boss.combo_empowered = boss.empowered
 boss.empowered = false
 boss.begin("shadow_attack")
 p.health = 100
 for frame in [5,13,21]:
  p._hurt_timer=0
  boss.sprite.frame=frame
 assert(p.health==64)
 boss._animation_finished()
 p._hurt_timer=0
 boss.begin("to_light")
 boss._animation_finished()
 assert(boss.light and p.health==54)
 boss.position = p.position+Vector2(50,0)
 boss.begin("push")
 boss.sprite.frame=4
 assert(boss.global_position.distance_to(p.global_position)>300)
 boss._animation_finished()
 boss.skill_two=0
 boss._physics_process(0)
 assert(boss.sprite.animation==&"barrier_cast")
 var ring = boss.ring
 assert(not ring.active)
 boss._animation_finished()
 assert(ring.active)
 ring._physics_process(0)
 var old: Vector2 = p.global_position
 p.global_position += Vector2(300,0)
 ring._physics_process(0)
 assert(p.global_position==old)
 ring.age=5.9
 ring._physics_process(0.2)
 assert(ring.is_queued_for_deletion())
 boss.light = false
 boss.position = p.position+Vector2(400,0)
 boss.begin("teleport")
 boss.sprite.frame=4
 assert(is_equal_approx(boss.position.distance_to(p.position),80))
 boss._animation_finished()
 boss.light = true
 boss.position = Vector2(720,380)
 p.position = Vector2(450,380)
 boss._play_move()
 await process_frame
 await process_frame
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/demon-king-light.png")
 boss.take_damage(99999)
 assert(boss.is_dead and boss.sprite.animation==&"light_die")
 boss._animation_finished()
 await process_frame
 print("PASS: final boss integration, 4096HP, opposite form, 3 blades/37deg, turn stun/damage, empowered 9/12/15 combo, roar slow, knockback, barrier warning/activation/6s/blocking, death")
 current_scene.queue_free()
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer:
   sound.stop()
   sound.stream=null
 await process_frame
 quit()
