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

## Moves `host` by `step`, keeps it at `height` and inside the arena square of half-extent `arena_radius` (<= 0 means unbounded).
## The floor and the player's boundary colliders are square: a circular clamp left the corners unreachable for enemies, so a
## player parked there could never be attacked.
static func move_clamped(host: Node3D, step: Vector3, height: float, arena_radius: float) -> void:
	if host.has_meta(&"veyr_ground"):
		host.global_position = preload("res://game/campaign/veyr/ground.gd").step(host, step, height)
		return
	var p := host.global_position + step
	p.y = height
	if arena_radius > 0.0 and (absf(p.x) > arena_radius or absf(p.z) > arena_radius):
		p.x = clampf(p.x, -arena_radius, arena_radius)
		p.z = clampf(p.z, -arena_radius, arena_radius)
	host.global_position = p

## Distance from the arena centre in the same square metric as `move_clamped` (Chebyshev).
static func edge_distance(pos: Vector3) -> float:
	return maxf(absf(pos.x), absf(pos.z))

## Outward unit normal of the arena wall nearest `pos` (axis aligned).
static func edge_normal(pos: Vector3) -> Vector3:
	if absf(pos.x) >= absf(pos.z):
		return Vector3(signf(pos.x) if pos.x != 0.0 else 1.0, 0.0, 0.0)
	return Vector3(0.0, 0.0, signf(pos.z))

## One DEAD tick: lets a corpse still in the air fall, advances the dissolve and, at the end, hands the body to the
## recycler (or frees it). Returns the new death time; the enemy stores it.
static func tick_death(host: Node3D, air: AshAirborneBody, airborne: AshEnemyAirborne, look: AshEnemyBodyPresenter, recycler: Callable, death_time: float, death_seconds: float, sag_primitive_body: bool, delta: float) -> float:
	if air.airborne:
		air.force_fall()
		air.step(delta)
		host.global_position.y = float(host.get_meta(&"veyr_ground", 0.0)) + air.height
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
