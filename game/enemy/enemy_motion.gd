class_name AshEnemyMotion
extends RefCounted
## The movement / death-fade helpers every enemy body shares (grunt, elite, caster): turn toward a direction, step inside
## the arena circle, run the death dissolve. Stateless and parameterised by the enemy's tuning values; the enemy keeps
## what is specific to it (its separation rule, its state machine) and calls these from thin wrappers.

## Turns `host` about Y toward `dir` (flat). A near-zero `dir` leaves the heading alone.
static func face(host: Node3D, dir: Vector3, delta: float, turn_rate: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var want := atan2(-dir.x, -dir.z)
	host.rotation.y = lerp_angle(host.rotation.y, want, clampf(turn_rate * delta, 0.0, 1.0))

## Moves `host` by `step`, keeps it at `height` and inside the arena circle (arena_radius <= 0 means unbounded).
static func move_clamped(host: Node3D, step: Vector3, height: float, arena_radius: float) -> void:
	var p := host.global_position + step
	p.y = height
	if arena_radius > 0.0 and Vector2(p.x, p.z).length() > arena_radius:
		var c := Vector2(p.x, p.z).normalized() * arena_radius
		p = Vector3(c.x, 0.0, c.y)
	host.global_position = p

## One DEAD tick: lets a corpse still in the air fall, advances the dissolve and, at the end, hands the body to the
## recycler (or frees it). Returns the new death time; the enemy stores it.
static func tick_death(host: Node3D, air: AshAirborneBody, airborne: AshEnemyAirborne, look: AshEnemyBodyPresenter, recycler: Callable, death_time: float, death_seconds: float, sag_primitive_body: bool, delta: float) -> float:
	if air.airborne:
		air.force_fall()
		air.step(delta)
		host.global_position.y = air.height
		airborne.update_marker(host)
	death_time += delta
	var k := clampf(death_time / death_seconds, 0.0, 1.0)
	look.death_tick(k, sag_primitive_body) # a rigged body plays its own death clip; the primitive one sags
	if k >= 1.0:
		if recycler.is_valid():
			recycler.call(host)
		else:
			host.queue_free()
	return death_time
