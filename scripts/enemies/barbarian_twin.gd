class_name BarbarianTwin
extends EclipseEnemy

const BOLT := preload("res://scripts/projectiles/shaman_bolt.gd")
const PHASE_EFFECTS := preload("res://assets/enemies/barbarian_twins/phase_effects.png")
const SHIELD_REGION := Rect2(100, 45, 660, 800)
const AURA_REGION := Rect2(920, 125, 800, 660)
const SLAM_RADIUS := 96.0
const SLAM_OFFSET := 44.0
const BOLT_SPEED := 640.0
const BOLT_RANGE := 780.0
const VOLLEY_ANGLE := deg_to_rad(16.0)

enum Phase { OPENING, GUARDED, ENRAGED }

var ranged_twin := false
var partner: BarbarianTwin
var phase := Phase.OPENING
var _phase_effect: Sprite2D
var _slam_center := Vector2.ZERO
var _roam_direction := Vector2.ZERO
var _roam_remaining := 0.0

func _ready() -> void:
	is_boss = true
	super._ready()
	cooldown = 0.8 if ranged_twin else 0.35
	# The aligned atlases have padded rectangles around long weapons.
	health_bar.position.y = -126.0 if ranged_twin else -145.0
	_phase_effect = Sprite2D.new()
	_phase_effect.position.y = -52.0 if ranged_twin else -63.0
	_phase_effect.z_index = 1
	_phase_effect.hide()
	add_child(_phase_effect)
	sprite.play(&"idle")

func take_damage(amount: float, shadow_damage: bool = false) -> void:
	if phase == Phase.GUARDED or is_dead or amount <= 0.0:
		return
	if phase == Phase.OPENING and is_instance_valid(partner):
		var half_health := stats.max_health * 0.5
		if health - amount <= half_health:
			# Cap the threshold hit so bursts can't skip the linked phase.
			super.take_damage(health - half_health, shadow_damage)
			if partner.phase == Phase.GUARDED:
				partner._set_phase(Phase.ENRAGED)
				_set_phase(Phase.ENRAGED)
			else:
				_set_phase(Phase.GUARDED)
			return
	super.take_damage(amount, shadow_damage)
	if is_dead:
		sprite.speed_scale = 1.0
		_phase_effect.hide()
		queue_redraw()
		create_tween().tween_property(sprite, "modulate:a", 0.0, 0.36)

func _set_phase(next_phase: Phase) -> void:
	phase = next_phase
	is_attacking = false
	velocity = Vector2.ZERO
	cooldown = 0.55 if phase == Phase.ENRAGED else stats.attack_interval * 2.0
	sprite.speed_scale = 1.0
	sprite.play(&"idle")
	var guarded := phase == Phase.GUARDED
	var texture := AtlasTexture.new()
	texture.atlas = PHASE_EFFECTS
	texture.region = SHIELD_REGION if guarded else AURA_REGION
	texture.filter_clip = true
	_phase_effect.texture = texture
	var effect_size := Vector2(121, 117) if ranged_twin else Vector2(154, 133)
	if guarded:
		effect_size.y += 28.0
	_phase_effect.scale = effect_size / texture.region.size
	_phase_effect.show()
	_roam_remaining = 0.0
	queue_redraw()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not is_instance_valid(target) or target.is_dead or target.combat_locked:
		velocity = Vector2.ZERO
		sprite.pause()
		return
	movement_slow_remaining = maxf(0.0, movement_slow_remaining - delta)
	if movement_slow_remaining <= 0.0:
		movement_slow_fraction = 0.0
	if stun_remaining > 0.0:
		stun_remaining = maxf(0.0, stun_remaining - delta)
		velocity = Vector2.ZERO
		sprite.pause()
		return
	if not sprite.is_playing():
		sprite.play()
	if phase == Phase.ENRAGED:
		_phase_effect.rotation += delta * 0.8
	cooldown = maxf(0.0, cooldown - delta)
	if is_attacking:
		return
	var difference := target.global_position - global_position
	if ranged_twin:
		_process_ranged(difference, delta)
	else:
		_process_melee(difference)

func _process_melee(difference: Vector2) -> void:
	var enraged := phase == Phase.ENRAGED
	var reach := 115.0 if enraged else stats.attack_range
	if difference.length() > reach:
		var speed := stats.move_speed * (0.7 if phase == Phase.GUARDED else 1.0)
		_move(difference.normalized(), speed)
		return
	_face(difference.x)
	if cooldown > 0.0:
		sprite.speed_scale = 1.0
		sprite.play(&"idle")
		return
	if enraged:
		_slam_center = Vector2(SLAM_OFFSET if sprite.flip_h else -SLAM_OFFSET, 0.0)
		_begin_attack(&"slam", 2.35)
	else:
		var pace := 0.5 if phase == Phase.GUARDED else 1.0
		_begin_attack(&"attack", stats.attack_interval / pace, pace)

func _process_ranged(difference: Vector2, delta: float) -> void:
	if phase == Phase.GUARDED:
		_roam_remaining -= delta
		if _roam_remaining <= 0.0:
			if _roam_direction.is_zero_approx():
				_roam_direction = -difference.normalized()
				if _roam_direction.is_zero_approx():
					_roam_direction = Vector2.LEFT
			else:
				_roam_direction = _roam_direction.rotated(deg_to_rad(104.0))
			_roam_remaining = 1.15
		var last_position := global_position
		_move(_roam_direction, stats.move_speed * 1.32)
		if global_position.distance_to(last_position) < 0.5:
			_roam_remaining = 0.0
		return
	_face(difference.x)
	if cooldown <= 0.0 and difference.length() <= BOLT_RANGE:
		var enraged := phase == Phase.ENRAGED
		var interval := stats.attack_interval * (0.5 if enraged else 1.0)
		_begin_attack(&"attack", interval, 1.4 if enraged else 1.0)
	else:
		sprite.speed_scale = 1.0
		sprite.play(&"idle")

func _face(horizontal: float) -> void:
	if absf(horizontal) > 0.01:
		sprite.flip_h = horizontal > 0.0

func _move(direction: Vector2, speed: float) -> void:
	_face(direction.x)
	sprite.speed_scale = 0.7 if phase == Phase.GUARDED and not ranged_twin else 1.0
	sprite.play(&"move")
	velocity = direction * speed * (1.0 - movement_slow_fraction)
	move_and_slide()
	_constrain_to_map()

func _begin_attack(animation: StringName, interval: float, pace: float = 1.0) -> void:
	is_attacking = true
	attack_hit = false
	velocity = Vector2.ZERO
	cooldown = interval
	sprite.speed_scale = pace
	sprite.play(animation)
	queue_redraw()

func _frame_changed() -> void:
	if is_dead or not is_attacking or attack_hit or sprite.frame < stats.hit_frame:
		return
	attack_hit = true
	queue_redraw()
	if not is_instance_valid(target) or target.is_dead:
		return
	if ranged_twin:
		_cast()
	elif sprite.animation == &"slam":
		if target.global_position.distance_to(to_global(_slam_center)) <= SLAM_RADIUS:
			target.take_damage(stats.damage * 2.8)
	elif global_position.distance_to(target.global_position) <= stats.attack_range + 12.0:
		var offset := target.global_position - global_position
		var forward := 1.0 if sprite.flip_h else -1.0
		if offset.x * forward >= -8.0:
			target.take_damage(stats.damage)

func _cast() -> void:
	var origin := global_position + Vector2(22.0 if sprite.flip_h else -22.0, -24.0)
	var aim := origin.direction_to(target.global_position + STONE_ORIGIN_OFFSET)
	if aim.is_zero_approx():
		aim = Vector2.RIGHT if sprite.flip_h else Vector2.LEFT
	var angles := [-VOLLEY_ANGLE, 0.0, VOLLEY_ANGLE] if phase == Phase.ENRAGED else [0.0]
	var arena := get_parent() as Node2D
	for angle: float in angles:
		var bolt := BOLT.new()
		bolt.position = arena.to_local(origin)
		bolt.destination = origin + aim.rotated(angle) * BOLT_RANGE
		bolt.speed = BOLT_SPEED
		bolt.damage = stats.damage * 0.4 if phase == Phase.ENRAGED else stats.damage
		arena.add_child(bolt)

func _animation_finished() -> void:
	if is_dead:
		super._animation_finished()
		return
	is_attacking = false
	sprite.speed_scale = 1.0
	sprite.play(&"idle")
	queue_redraw()

func _draw() -> void:
	if is_dead or not is_attacking or sprite.animation != &"slam":
		return
	var fill := Color(0.87, 0.31, 0.11, 0.32 if attack_hit else 0.16)
	var edge := Color(1.0, 0.57, 0.23, 0.9 if attack_hit else 0.65)
	draw_circle(_slam_center, SLAM_RADIUS, fill, true, -1.0, true)
	draw_arc(_slam_center, SLAM_RADIUS, 0.0, TAU, 48, edge, 2.0, true)
