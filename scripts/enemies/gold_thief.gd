extends EclipseEnemy

signal caught(amount: int)

const GOLD_BOUNTY := 2
const HITS_AT_BASE_DAMAGE := 2.25
var travel_direction := Vector2.RIGHT

func _ready() -> void:
	super._ready()
	if is_instance_valid(target):
		# Scale against the attack on entry rather than the floor/difficulty multipliers.
		stats.max_health = maxf(1.0, target.attack_damage * HITS_AT_BASE_DAMAGE * Expedition.enemy_health_modifier())
		health = stats.max_health
		health_bar.update_health(health, stats.max_health)
	travel_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	sprite.flip_h = travel_direction.x > 0.0
	# Ignore combatants while retaining collisions with map props and walls.
	collision_layer = 0
	collision_mask = 4

func _physics_process(delta: float) -> void:
	if is_dead or not is_instance_valid(target) or target.is_dead:
		return
	movement_slow_remaining = maxf(0.0, movement_slow_remaining - delta)
	if movement_slow_remaining <= 0.0:
		movement_slow_fraction = 0.0
	if stun_remaining > 0:
		stun_remaining = maxf(0.0, stun_remaining - delta)
		velocity = Vector2.ZERO
		sprite.pause()
		return
	if not sprite.is_playing():
		sprite.play()
	if sprite.animation == &"turn":
		return
	velocity = travel_direction * stats.move_speed * (1.0 - movement_slow_fraction)
	var collision := move_and_collide(velocity * delta)
	if collision != null:
		_bounce(collision.get_normal())
	var before := global_position
	_constrain_to_map()
	var correction := global_position - before
	if not correction.is_zero_approx():
		_bounce(correction.normalized())
	sprite.flip_h = travel_direction.x > 0.0

func _bounce(normal: Vector2) -> void:
	if travel_direction.dot(normal) >= 0.0: return
	travel_direction = travel_direction.bounce(normal).normalized()
	velocity = Vector2.ZERO
	sprite.play(&"turn")

func _animation_finished() -> void:
	if sprite.animation == &"turn":
		sprite.play(&"move")
	else:
		super._animation_finished()

func take_damage(amount: float, shadow_damage: bool = false) -> void:
	if is_dead or is_queued_for_deletion():
		return
	super.take_damage(amount, shadow_damage)
	if is_dead:
		caught.emit(GOLD_BOUNTY)
		var notice := DAMAGE_NUMBER.new()
		notice.caption = "+%d 金币" % GOLD_BOUNTY
		notice.position = position + Vector2(0, -75)
		get_parent().add_child(notice)
