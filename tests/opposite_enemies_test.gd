extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var e=root.get_node("Expedition")
 e.start_run(10,1)
 e.current_kind=e.Kind.BATTLE
 e.node_pending=true
 set_meta("battle_map_override","res://scenes/maps/events/rain_cave.tscn")
 change_scene_to_file("res://scenes/expedition/arena.tscn")
 await scene_changed
 var a=current_scene
 a.set_process(false)
 var p=a.player
 p.set_physics_process(false)
 var inv=a._spawn("invader",p.position+Vector2(120,0))
 var hunter=a._spawn("shadow_hunter",p.position+Vector2(500,0))
 inv.set_physics_process(false)
 hunter.set_physics_process(false)
 assert(inv.light and hunter.light)
 assert(inv.stats.damage==8 and inv.stats.move_speed==90 and inv.stats.attack_interval==1.5)
 var hp:float=inv.health
 inv.take_damage(50)
 assert(is_equal_approx(inv.health,hp-10))
 hunter._physics_process(0)
 hunter.sprite.frame=3
 assert(get_nodes_in_group("hunter_arrows").size()==3)
 hunter._animation_finished()
 hunter.position=p.position+Vector2(200,0)
 hunter.cooldown=0
 hunter._physics_process(.01)
 assert(not hunter.is_attacking and hunter.velocity.x>0)
 hunter.position=p.position+Vector2(800,0)
 hunter._physics_process(.01)
 assert(hunter.velocity.x<0)
 p._begin_transformation()
 assert(inv.changing and hunter.changing and inv.sprite.animation==&"to_shadow")
 p._finish_transformation()
 assert(not inv.light and not hunter.light and not inv.changing)
 assert(inv.stats.damage==3 and inv.stats.move_speed==180 and inv.stats.attack_interval==.7)
 assert(hunter.stats.damage==3 and hunter.stats.attack_interval==.8)
 hp=inv.health
 inv.take_damage(10)
 assert(is_equal_approx(inv.health,hp-10))
 for arrow in get_nodes_in_group("hunter_arrows"): arrow.queue_free()
 await process_frame
 hunter.position=p.position+Vector2(500,0)
 hunter.cooldown=0
 hunter._physics_process(0)
 hunter.sprite.frame=3
 assert(get_nodes_in_group("hunter_arrows").size()==1)
 # At the ellipse edge retreat is blocked, so close-range pursuit turns into firing.
 hunter._animation_finished()
 hunter.global_position=a.battle_map.to_global(a.battle_map.constrain_point(Vector2(-10000,0),hunter.stats.body_radius))
 p.position=hunter.position+Vector2(100,0)
 hunter.cooldown=0
 hunter._physics_process(.016)
 assert(hunter.is_attacking and hunter.velocity==Vector2.ZERO)
 p.boss_stun_remaining=0
 hunter.sync_player_form(0)
 inv.sync_player_form(0)
 p.position=Vector2(600,400)
 inv.position=Vector2(400,400)
 hunter.position=Vector2(800,400)
 await process_frame
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://output/event-ui/opposite-enemies.png")
 inv.take_damage(99999)
 assert(inv.is_dead and inv.sprite.animation==&"light_die")
 inv._animation_finished()
 assert(inv.is_queued_for_deletion())
 print("PASS: opposing forms, exact damage/speed/interval, 80% light mitigation, synchronized transition, 3/1 arrows, approach/retreat/boundary attack, death")
 for sound in root.get_node("MusicManager").get_children():
  if sound is AudioStreamPlayer: sound.stop(); sound.stream=null
 unload_current_scene()
 await process_frame
 quit()
