class_name BowShooter
extends RefCounted
## Gameplay half of the Ashen Longbow. Driven by BowRig.on_action (the weapon framework's per-tick hook), so
## the player needs no bow code. When a bow action reaches its fire time it spawns BowArrow nodes (once per
## attack instance), auto-aimed at the current target when there is one. Also runs the dash backstep hop and
## the close-range bash of the light shot. Tick based; no presentation here.

signal arrow_hit(event: Dictionary)

const TICKS_PER_SECOND := 60
const MIN_AIM_PITCH_DEG := -60.0
const TRACK_TICKS := 5
const LEAD_ITERATIONS := 3
const MAX_LEAD_SPEED_MPS := 8.0

var tuning: BowTuning
var arrows_fired := 0
var bashes := 0
## Last shot, for tests and the playtest logger: {action, instance, arrows, aimed, pitch_deg, bash}.
var last_shot: Dictionary = {}
var _p: Node
var _instance := 0
var _fired := false
var _hop_left := 0
var _hop_step := Vector3.ZERO
var _parallel_heading := Vector3.ZERO
var _parallel_pitch := 0.0
var _parallel_aimed := false
var _parallel_spec: BowShotSpec
## Recent positions of the locked target (one per tick), for the lead estimate.
var _track_id := 0
var _track: Array[Vector3] = []
## Lock the player held last tick, so a lock lost between ticks can be reported with its reason.
var _prev_lock_id := 0
var _lost_reason := ""
var _lost_tick := -100000

func _init(player: Node, p_tuning: BowTuning = null) -> void:
	_p = player
	tuning = p_tuning if p_tuning != null else BowTuning.shared()

## Same arguments as WeaponRig.on_action.
func on_action(action_id: StringName, phase: String, elapsed: float) -> void:
	_track_lock()
	var runner: ActionRunner = _p.get("action_runner") as ActionRunner
	if runner == null or runner.current_action == null or phase == "neutral":
		_instance = 0
		_parallel_spec = null
		_hop_left = 0
		return
	var spec := tuning.shot_for(action_id)
	if spec == null:
		return
	if runner.instance_id != _instance:
		_instance = runner.instance_id
		_fired = false
		_begin(spec)
	_hop()
	if not _fired and elapsed + 1e-6 >= spec.fire_time_s:
		_fired = true
		_fire(runner.current_action, spec)

func _begin(spec: BowShotSpec) -> void:
	_hop_left = 0
	_parallel_heading = Vector3.ZERO
	_parallel_spec = null
	if spec.lock_parallel_cast_heading and spec.parallel_offset_m > 0.0:
		_parallel_spec = spec
		var motor: CharacterBody3D = _p.motor
		var flat: Vector3 = motor.facing
		flat.y = 0.0
		if not flat.is_finite() or flat.length_squared() <= 0.000001:
			return # Invalid cast facing: fail closed at release, never recenter.
		_parallel_heading = flat.normalized()
		_parallel_pitch = deg_to_rad(spec.pitch_deg)
		_parallel_aimed = false
		var target := _locked_target()
		if target == null:
			target = _target()
		if target != null:
			var point := _target_point(target)
			var origin := motor.global_position + Vector3.UP * tuning.muzzle_up_m
			var run := (point - origin).dot(_parallel_heading) - tuning.muzzle_forward_m
			if run > 0.05:
				_parallel_pitch = solve_pitch(run, point.y - origin.y, spec.speed_mps, spec.gravity_mps2,
					deg_to_rad(spec.max_aim_pitch_deg))
				_parallel_aimed = true
		return
	if spec.hop_ticks <= 0 or spec.hop_distance_m <= 0.0:
		return
	var aim := _aim_flat()
	_p.motor.facing = aim
	_hop_step = -aim * (spec.hop_distance_m / float(spec.hop_ticks))
	_hop_left = spec.hop_ticks

## Backstep: slides the body away from the aim direction, stopping at walls.
func _hop() -> void:
	if _hop_left <= 0:
		return
	_hop_left -= 1
	var motor: CharacterBody3D = _p.motor
	motor.move_and_collide(_hop_step)

func _fire(action: CombatAction, spec: BowShotSpec) -> void:
	var motor: CharacterBody3D = _p.motor
	var runner: ActionRunner = _p.action_runner
	last_shot = {"action": action.action_id, "instance": runner.instance_id, "arrows": 0, "aimed": false, "pitch_deg": 0.0, "bash": false}
	if spec.lock_parallel_cast_heading and spec.parallel_offset_m > 0.0:
		_fire_parallel(action, spec)
		return
	if spec.bash_range_m > 0.0 and _bash(action, spec, runner.instance_id):
		last_shot["bash"] = true
		return
	var locked := _locked_target()
	var target := locked if locked != null else _target()
	var origin := motor.global_position + Vector3.UP * tuning.muzzle_up_m
	var flat := _aim_flat()
	var dir := flat
	var pitch := deg_to_rad(spec.pitch_deg)
	var lead := Vector3.ZERO
	if target != null:
		var point := _target_point(target)
		if locked != null:
			lead = _lead_offset(origin, point, spec)
			point += lead
		var solved := _solve_shot(origin, point, spec)
		if not solved.is_empty():
			flat = solved["flat"]
			pitch = float(solved["pitch"])
			motor.facing = flat
			last_shot["aimed"] = true
	last_shot["lock"] = _lock_state(locked)
	last_shot["lead_m"] = lead.length()
	dir = Vector3(flat.x * cos(pitch), sin(pitch), flat.z * cos(pitch))
	# A wall nearer than the muzzle: loose from the chest, so the arrow's own sweep sticks in it.
	if not _wall_between(origin, origin + flat * tuning.muzzle_forward_m):
		origin += flat * tuning.muzzle_forward_m
	var parent := _p.get_parent() if _p.get_parent() != null else _p.get_tree().root
	var melee: MeleeHitbox = _p.get("melee_hitbox") as MeleeHitbox
	var attacker_id := melee.attacker_receiver_id if melee != null else 0
	var team := melee.attacker_team if melee != null else 0
	var spread_scale := tuning.lock_spread_scale if locked != null else 1.0
	# A skill's "+" version carries its extra arrows and pierce on the action it was cast as.
	var arrows := spec.arrows + int(action.get_meta(&"extra_arrows", 0))
	var extra_pierce := int(action.get_meta(&"extra_pierce", 0))
	var volley: Dictionary = {} # receiver id -> arrows of this volley that hit it (boss_arrow_cap)
	for i in arrows:
		var yaw := (float(i) - float(arrows - 1) * 0.5) * deg_to_rad(spec.spread_deg) * spread_scale
		var arrow := BowArrow.spawn(parent, origin, dir.rotated(Vector3.UP, yaw) * spec.speed_mps, spec, _scaled_payload(action), attacker_id, team, runner.instance_id, i)
		arrow.hits_left += extra_pierce
		arrow.volley_hits = volley
		arrow.hit.connect(_on_arrow_hit)
	arrows_fired += arrows
	last_shot["arrows"] = arrows
	last_shot["pitch_deg"] = rad_to_deg(pitch)
	if _p.has_signal("weapon_log"):
		_p.emit_signal("weapon_log", "bow_shot", {"action": String(action.action_id), "arrows": arrows, "aimed": last_shot["aimed"], "lock": last_shot["lock"], "lead_m": snappedf(float(last_shot["lead_m"]), 0.01)})

## Left then right, in cast-local coordinates. No fallback to the center rail.
static func parallel_launch_points(center: Vector3, flat: Vector3, offset_m: float) -> Array[Vector3]:
	var planar := Vector3(flat.x, 0.0, flat.z)
	if not center.is_finite() or not planar.is_finite() or planar.length_squared() <= 0.000001 or not is_finite(offset_m) or offset_m <= 0.0:
		return []
	planar = planar.normalized()
	var right := Vector3(-planar.z, 0.0, planar.x)
	return [center - right * offset_m, center + right * offset_m]

## The actual cast/launch record. T13 presentation reads it without changing gameplay.
func parallel_snapshot() -> Dictionary:
	if _parallel_spec == null:
		return {}
	if _fired:
		return last_shot.duplicate(true) if last_shot.has("rail_origins") else {}
	var flat := _parallel_heading
	var chest: Vector3 = _p.motor.global_position + Vector3.UP * tuning.muzzle_up_m
	var center := chest + flat * tuning.muzzle_forward_m
	# During windup these are planned paths only. Occlusion is resolved at actual release.
	return {"instance":_instance, "released":false, "rail_heading":flat,
		"rail_direction":Vector3(flat.x * cos(_parallel_pitch), sin(_parallel_pitch), flat.z * cos(_parallel_pitch)),
		"rail_origins":parallel_launch_points(center, flat, _parallel_spec.parallel_offset_m),
		"rail_offset_m":_parallel_spec.parallel_offset_m}

func _fire_parallel(action: CombatAction, spec: BowShotSpec) -> void:
	var motor: CharacterBody3D = _p.motor
	var runner: ActionRunner = _p.action_runner
	var chest := motor.global_position + Vector3.UP * tuning.muzzle_up_m
	var flat := _parallel_heading
	var center := chest + flat * tuning.muzzle_forward_m
	var origins := parallel_launch_points(center, flat, spec.parallel_offset_m)
	var lateral := parallel_launch_points(chest, flat, spec.parallel_offset_m)
	var dir := Vector3(flat.x * cos(_parallel_pitch), sin(_parallel_pitch), flat.z * cos(_parallel_pitch))
	var blocked: Array[int] = []
	var spawned: Array[Vector3] = []
	var spawned_indices: Array[int] = []
	var parent := _p.get_parent() if _p.get_parent() != null else _p.get_tree().root
	var melee := _p.get("melee_hitbox") as MeleeHitbox
	var attacker_id := melee.attacker_receiver_id if melee != null else 0
	var team := melee.attacker_team if melee != null else 0
	var volley: Dictionary = {}
	var space := motor.get_world_3d().direct_space_state
	var ignored: Array[RID] = [motor.get_rid()]
	for i: int in 2:
		# Validate the full chest-to-spawn route including sideways clearance, not just a central ray.
		if origins.size() != 2 or not BowArrow.sweep_world_sphere(space, chest, origins[i], spec.radius_m, ignored).is_empty() \
				or not BowArrow.sweep_world_sphere(space, chest, lateral[i], spec.radius_m, ignored).is_empty() \
				or not BowArrow.sweep_world_sphere(space, lateral[i], origins[i], spec.radius_m, ignored).is_empty():
			blocked.append(i)
			continue
		var arrow := BowArrow.spawn(parent, origins[i], dir * spec.speed_mps, spec, _scaled_payload(action), attacker_id, team, runner.instance_id, i)
		# This opt-in sidegrade never inherits + metadata or a fan/pierce upgrade.
		arrow.hits_left = 1
		arrow.volley_hits = volley
		arrow.hit.connect(_on_arrow_hit)
		spawned.append(origins[i])
		spawned_indices.append(i)
	arrows_fired += spawned.size()
	last_shot.merge({"arrows":spawned.size(), "aimed":_parallel_aimed, "pitch_deg":rad_to_deg(_parallel_pitch),
		"lock":"cast", "lead_m":0.0, "rail_heading":flat, "rail_direction":dir,
		"released":true, "rail_origins":origins, "rail_spawned":spawned, "rail_indices":spawned_indices,
		"rail_blocked":blocked, "rail_offset_m":spec.parallel_offset_m}, true)
	if _p.has_signal("weapon_log"):
		_p.emit_signal("weapon_log", "bow_shot", {"action":String(action.action_id), "arrows":spawned.size(),
			"aimed":_parallel_aimed,"lock":"cast","lead_m":0.0, "rail_blocked":blocked, "rail_indices":spawned_indices})

func _on_arrow_hit(event: Dictionary, _receiver: HitReceiver) -> void:
	arrow_hit.emit(event)

## Weak melee bash on the nearest enemy inside the spec's range. False when nobody is that close.
func _bash(action: CombatAction, spec: BowShotSpec, instance: int) -> bool:
	var motor: CharacterBody3D = _p.motor
	var reachable: Array = []  # [distance, candidate]
	var minimum := spec.bash_range_m
	for candidate in _p.call("_valid_candidates"):
		var c := candidate as Node3D
		if c == null or not bool(c.get("alive")) or not bool(c.get("enabled")):
			continue
		var d := Vector2(c.global_position.x - motor.global_position.x, c.global_position.z - motor.global_position.z).length()
		if d < spec.bash_range_m and _bash_reaches(c):
			reachable.append([d, c])
			minimum = minf(minimum, d)
	# Equally near bodies: the hard-locked one, then the lowest stable ID, never roster order.
	var locked := _locked_target()
	var best: Node3D = null
	for row: Array in reachable:
		if float(row[0]) - minimum > AshTargetSelector.DISTANCE_TIE_EPSILON:
			continue
		var c := row[1] as Node3D
		if best == null or c == locked or (best != locked and int(c.get("stable_id")) < int(best.get("stable_id"))):
			best = c
	if best == null:
		return false
	var receiver := best.get_node_or_null("HitReceiver") as HitReceiver
	if receiver == null or not receiver.is_alive():
		return false
	var flat := best.global_position - motor.global_position
	flat.y = 0.0
	flat = flat.normalized() if flat.length_squared() > 0.000001 else _aim_flat()
	motor.facing = flat
	var data := tuning.bash_payload.duplicate(true)
	data["damage"] = float(data.get("damage", 0.0)) * _damage_mult()
	data["attack_instance"] = instance
	data["receiver_id"] = receiver.receiver_id
	data["window_index"] = 0
	data["latched_direction"] = flat
	data.make_read_only()
	var event := receiver.apply_damage(data)
	if event.is_empty():
		return false
	receiver.request_feedback(float(event.get("hitstop_seconds", 0.0)), Engine.get_physics_frames())
	bashes += 1
	var events: Array[Dictionary] = [event]
	_p.set("_hit_instance_id", instance)
	_p.call("_after_hit_events", action, (_p.action_runner as ActionRunner).snapshot(), events)
	return true

## A live body at melee height (the melee sphere at the player's level touches its hurtbox) with no wall between.
func _bash_reaches(target: Node3D) -> bool:
	var motor: CharacterBody3D = _p.motor
	var receiver := target.get_node_or_null("HitReceiver") as HitReceiver
	var hurtbox := target.get_node_or_null("Hurtbox") as Hurtbox
	if receiver == null or not receiver.is_alive() or hurtbox == null:
		return false
	var probe := SphereShape3D.new()
	probe.radius = MeleeHitbox.HITBOX_RADIUS
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = probe
	params.transform = Transform3D(Basis.IDENTITY, Vector3(hurtbox.global_position.x, motor.global_position.y, hurtbox.global_position.z))
	params.collision_mask = BowArrow.HURT_MASK
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var level := motor.get_world_3d().direct_space_state.intersect_shape(params, BowArrow.MAX_RESULTS)
	if not level.any(func(hit: Dictionary) -> bool: return hit["collider"] == hurtbox):
		return false
	return not _wall_between(motor.global_position, hurtbox.global_position)

## True when an arena static crosses the segment (enemy bodies share the layer and are skipped).
func _wall_between(from: Vector3, to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = _p.motor.get_world_3d().direct_space_state
	var excluded: Array[RID] = []
	for attempt in BowArrow.MAX_WORLD_RETRIES:
		var params := PhysicsRayQueryParameters3D.create(from, to, BowArrow.WORLD_MASK)
		params.exclude = excluded
		var result := space.intersect_ray(params)
		if result.is_empty():
			return false
		if result["collider"] is StaticBody3D:
			return true
		excluded.append(result["rid"])
	return false

func _target() -> Node3D:
	if not bool(_p.get("_target_available")):
		return null
	var snapshot: Dictionary = _p.get("_target_snapshot")
	return _p.call("_find_candidate", int(snapshot.get("selected_id", 0))) as Node3D

## Hard-locked live target, or null (a soft auto-aim target is not a lock).
func _locked_target() -> Node3D:
	if not bool(_p.get("_target_available")):
		return null
	var snapshot: Dictionary = _p.get("_target_snapshot")
	var locked_id := int(snapshot.get("locked_id", 0))
	if locked_id <= 0:
		return null
	return _p.call("_find_candidate", locked_id) as Node3D

## "locked", "soft" (auto-aim cone), "none", or "lost:<reason>" when a lock dropped in the last half second.
func _lock_state(locked: Node3D) -> String:
	if locked != null:
		return "locked"
	if _prev_lock_id == 0 and not _lost_reason.is_empty() and int(_p.get("physics_tick")) - _lost_tick <= 30:
		return "lost:" + _lost_reason
	return "soft" if _target() != null else "none"

## Per tick: remember the locked target's recent positions and note when a lock drops.
func _track_lock() -> void:
	var snapshot: Dictionary = _p.get("_target_snapshot")
	var locked := _locked_target()
	var id := int(snapshot.get("locked_id", 0)) if locked != null else 0
	if id == 0 and _prev_lock_id > 0:
		_lost_reason = String(snapshot.get("reason", "unknown"))
		_lost_tick = int(_p.get("physics_tick"))
	elif id > 0:
		_lost_reason = ""
	_prev_lock_id = id
	if id != _track_id:
		_track_id = id
		_track.clear()
	if locked == null:
		return
	_track.append(_target_point(locked))
	if _track.size() > TRACK_TICKS:
		_track.pop_front()

## Average target velocity over the tracked ticks (m/s), clamped.
func _track_velocity() -> Vector3:
	if _track.size() < 2:
		return Vector3.ZERO
	var v := (_track[_track.size() - 1] - _track[0]) * (float(TICKS_PER_SECOND) / float(_track.size() - 1))
	return v.limit_length(MAX_LEAD_SPEED_MPS)

## Where the locked target will have moved to by the time the arrow arrives, minus where it is now.
func _lead_offset(origin: Vector3, point: Vector3, spec: BowShotSpec) -> Vector3:
	var vel := _track_velocity()
	if vel.length_squared() < 0.0001:
		return Vector3.ZERO
	var predicted := point
	for i in LEAD_ITERATIONS:
		var solved := _solve_shot(origin, predicted, spec)
		if solved.is_empty():
			break
		var speed_h := maxf(spec.speed_mps * cos(float(solved["pitch"])), 1.0)
		predicted = point + vel * (float(solved["planar"]) / speed_h)
	return predicted - point

## Flat heading, pitch and horizontal distance that carry an arrow from the bow muzzle to `point`.
func _solve_shot(origin: Vector3, point: Vector3, spec: BowShotSpec) -> Dictionary:
	var to := point - origin
	var planar := Vector2(to.x, to.z).length()
	if planar <= 0.05:
		return {}
	var flat := Vector3(to.x, 0.0, to.z) / planar
	var muzzle := origin + flat * tuning.muzzle_forward_m
	var dy := point.y - muzzle.y
	var run := maxf(planar - tuning.muzzle_forward_m, 0.05)
	return {"flat": flat, "planar": run, "pitch": solve_pitch(run, dy, spec.speed_mps, spec.gravity_mps2, deg_to_rad(spec.max_aim_pitch_deg))}

func _target_point(target: Node3D) -> Vector3:
	var hurtbox := target.get_node_or_null("Hurtbox") as Node3D
	if hurtbox != null:
		return hurtbox.global_position
	return target.global_position + Vector3.UP * tuning.chest_height_m

## Horizontal aim: toward the current target, else the facing.
func _aim_flat() -> Vector3:
	var motor: CharacterBody3D = _p.motor
	var target := _target()
	var dir: Vector3 = motor.facing
	if target != null:
		dir = target.global_position - motor.global_position
	dir.y = 0.0
	return dir.normalized() if dir.length_squared() > 0.000001 else Vector3.FORWARD

## Lowest launch pitch (radians) that lands a projectile `dy` above the muzzle at horizontal `distance`.
## Falls back to the 45-degree max-range angle when out of reach; clamped to [-60 deg, max_pitch].
static func solve_pitch(distance: float, dy: float, speed: float, gravity: float, max_pitch: float) -> float:
	var v2 := speed * speed
	var disc := v2 * v2 - gravity * (gravity * distance * distance + 2.0 * dy * v2)
	var pitch := PI * 0.25
	if disc >= 0.0 and distance > 0.001:
		pitch = atan((v2 - sqrt(disc)) / (gravity * distance))
	return clampf(pitch, deg_to_rad(MIN_AIM_PITCH_DEG), max_pitch)

## Outgoing payload with the character's damage multiplier (Player._scaled), as melee hits get.
func _scaled_payload(action: CombatAction) -> Dictionary:
	var scaled: CombatAction = action
	if _p != null and _p.has_method("_scaled"):
		scaled = _p.call("_scaled", action) as CombatAction
	return scaled.payload.duplicate(true)

func _damage_mult() -> float:
	if _p == null:
		return 1.0
	var mult: Variant = _p.get("damage_mult")
	var skills: Variant = _p.get("skills")
	return (float(mult) if mult != null else 1.0) * (float(skills.weapon_damage_mult()) if skills != null else 1.0)
