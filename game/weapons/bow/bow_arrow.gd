class_name BowArrow
extends Node3D
## One arrow in flight. Fixed 60 Hz simulation (ballistic: velocity + gravity), swept hit queries against
## enemy hurtboxes (layer 5) and arena statics (layer 1). Damage goes through HitReceiver.apply_damage like
## every melee hit; each arrow keeps its own hit registry (one hit per enemy per arrow). Frees itself after
## it sticks and fades. Presentation (mesh, trail) lives in game/vfx/weapons/bow and only reads this node.

signal hit(event: Dictionary, receiver: HitReceiver)

enum State { FLYING, STUCK, FADING, DONE }

const BossLimits := preload("res://game/weapons/framework/boss_limits.gd")
const GROUP := &"bow_arrows"
const TICK_DT := 1.0 / 60.0
const WORLD_MASK := 1
const HURT_MASK := 1 << 4
const SAMPLE_SPACING := 0.2
const MAX_RESULTS := 8
const MAX_WORLD_RETRIES := 4
const MAX_REGISTRY := 16

var state: State = State.FLYING
var velocity := Vector3.ZERO
var spec: BowShotSpec
var payload: Dictionary = {}
var attacker_receiver_id := 0
var attacker_team := 0
## Attack instance of the action that fired this arrow (stamped into every payload).
var instance_id := 0
var arrow_index := 0
var accepted_receiver_ids: Dictionary = {}
var hits_left := 1
## Shared by the arrows of one volley: receiver id -> arrows that hit it.
var volley_hits: Dictionary = {}
var age_ticks := 0
var stuck_in_world := false
var last_events: Array[Dictionary] = []
var _state_ticks := 0
var _shape := SphereShape3D.new()
var _visual: Node3D
var _fade_scale := 1.0

## Adds the arrow to `parent` and starts it. Returns the arrow.
static func spawn(parent: Node, origin: Vector3, launch_velocity: Vector3, shot: BowShotSpec, hit_payload: Dictionary, attacker_id: int, team: int, instance: int, index := 0) -> BowArrow:
	var arrow := BowArrow.new()
	arrow.name = "BowArrow"
	arrow.spec = shot
	arrow.payload = hit_payload
	arrow.attacker_receiver_id = attacker_id
	arrow.attacker_team = team
	arrow.instance_id = instance
	arrow.arrow_index = index
	arrow.hits_left = maxi(shot.pierce, 1)
	arrow.velocity = launch_velocity
	parent.add_child(arrow)
	arrow.global_position = origin
	arrow._orient()
	# Presentation snapshots the actual launch after the original transform.
	AshArrowVisual.begin_launch(arrow, index == 0)
	return arrow

func _ready() -> void:
	add_to_group(GROUP)
	_shape.radius = spec.radius_m if spec != null else 0.12
	_visual = AshArrowVisual.attach(self, spec.glow if spec != null else 1.0)

func _physics_process(_delta: float) -> void:
	step()

## One simulation tick. Public so tests can drive an arrow without the scene tree clock.
func step() -> void:
	match state:
		State.FLYING:
			_step_flight()
		State.STUCK:
			_state_ticks += 1
			if _state_ticks >= spec.stick_ticks:
				state = State.FADING
				_state_ticks = 0
		State.FADING:
			_state_ticks += 1
			_fade_scale = 1.0 - clampf(float(_state_ticks) / float(maxi(spec.fade_ticks, 1)), 0.0, 1.0)
			if _visual != null:
				_visual.scale = Vector3.ONE * maxf(_fade_scale, 0.001)
			if _state_ticks >= spec.fade_ticks:
				state = State.DONE
				queue_free()

func _step_flight() -> void:
	age_ticks += 1
	last_events.clear()
	var from := global_position
	velocity.y -= spec.gravity_mps2 * TICK_DT
	var to := from + velocity * TICK_DT
	var space := get_world_3d().direct_space_state if is_inside_tree() and get_world_3d() != null else null
	var end := to
	var world_hit := false
	if space != null:
		var world := sweep_world_sphere(space, from, to, spec.radius_m) if spec.parallel_offset_m > 0.0 else _world_hit(space, from, to)
		if not world.is_empty():
			end = world["position"]
			world_hit = true
		var stop_at := -1.0 if spec.parallel_offset_m > 0.0 and world_hit and from.is_equal_approx(end) else _hit_enemies(space, from, end)
		if stop_at >= 0.0:
			end = from.lerp(end, stop_at)
			world_hit = false
			_stick(false)
	global_position = end
	_orient()
	if world_hit:
		_stick(true)
	elif state == State.FLYING and age_ticks >= spec.max_flight_ticks:
		state = State.FADING
		_state_ticks = 0

func _stick(in_world: bool) -> void:
	state = State.STUCK
	_state_ticks = 0
	stuck_in_world = in_world
	velocity = Vector3.ZERO

func _orient() -> void:
	var dir := velocity
	if dir.length_squared() < 0.0001:
		return
	dir = dir.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	global_basis = Basis.looking_at(dir, up)

## Exact sphere motion for optional rails only, including initial/endpoint overlap.
## World layer also includes non-static actors. Ignore these by RID; a saturated or ambiguous
## query fails closed rather than allowing a rail to clip through geometry.
static func sweep_world_sphere(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3,
		radius: float, ignored: Array[RID] = []) -> Dictionary:
	if space == null or not from.is_finite() or not to.is_finite() or not is_finite(radius) or radius <= 0.0:
		return {"position": from}
	var shape := SphereShape3D.new()
	shape.radius = radius
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = WORLD_MASK
	params.collide_with_areas = false
	params.collide_with_bodies = true
	var excluded: Array[RID] = ignored.duplicate()
	for attempt: int in MAX_WORLD_RETRIES:
		params.exclude = excluded
		params.motion = Vector3.ZERO
		params.transform = Transform3D(Basis.IDENTITY, from)
		var initial := space.intersect_shape(params, MAX_RESULTS)
		if initial.size() >= MAX_RESULTS:
			return {"position": from}
		for row: Dictionary in initial:
			if row.collider is StaticBody3D:
				return {"position": from}
			excluded.append(row.rid)
		params.exclude = excluded
		params.motion = to - from
		var motion := space.cast_motion(params)
		if motion.size() < 2:
			return {"position": from}
		var safe := from.lerp(to, motion[0])
		var blocked := motion[0] < 1.0 or motion[1] < 1.0
		var probe := from.lerp(to, motion[1]) if blocked else to
		# Probe just beyond contact to identify its collider (the unsafe fraction can be tangent).
		if blocked:
			probe += (to - from).normalized() * 0.001
		params.motion = Vector3.ZERO
		params.transform = Transform3D(Basis.IDENTITY, probe)
		var touched := space.intersect_shape(params, MAX_RESULTS)
		if touched.size() >= MAX_RESULTS:
			return {"position": safe}
		var skipped := false
		for row: Dictionary in touched:
			if row.collider is StaticBody3D:
				return {"position": safe}
			excluded.append(row.rid)
			skipped = true
		if not skipped:
			return {"position": safe} if blocked else {}
	return {"position": from}

## First arena static on the segment (enemy bodies share layer 1 and are skipped).
func _world_hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var excluded: Array[RID] = []
	for attempt in MAX_WORLD_RETRIES:
		var params := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
		params.exclude = excluded
		params.collide_with_areas = false
		params.collide_with_bodies = true
		var result := space.intersect_ray(params)
		if result.is_empty():
			return {}
		if result["collider"] is StaticBody3D:
			return result
		excluded.append(result["rid"])
	return {}

## Applies damage to hurtboxes on the segment (nearest first). Returns the segment fraction at which the
## arrow ran out of pierce, or -1 when it kept flying.
func _hit_enemies(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> float:
	var length := from.distance_to(to)
	var count := ceili(length / SAMPLE_SPACING) + 1
	var found: Dictionary = {}
	for index in count:
		var t := float(index) / float(count - 1) if count > 1 else 1.0
		var params := PhysicsShapeQueryParameters3D.new()
		params.shape = _shape
		params.transform = Transform3D(Basis.IDENTITY, from.lerp(to, t))
		params.collision_mask = HURT_MASK
		params.collide_with_areas = true
		params.collide_with_bodies = false
		for result in space.intersect_shape(params, MAX_RESULTS):
			var hurtbox := result.get("collider") as Hurtbox
			var receiver: HitReceiver = hurtbox.get_hit_receiver() if hurtbox != null else null
			if receiver == null or receiver.receiver_id <= 0 or receiver.team_id <= 0:
				continue
			if not receiver.is_alive() and not _volley_capped(receiver.receiver_id):
				continue
			if receiver.receiver_id == attacker_receiver_id or receiver.team_id == attacker_team:
				continue
			if accepted_receiver_ids.has(receiver.receiver_id) or found.has(receiver.receiver_id):
				continue
			found[receiver.receiver_id] = {"receiver": receiver, "t": t}
	if found.is_empty():
		return -1.0
	var ordered: Array = found.values()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(a["t"], b["t"]):
			return a["t"] < b["t"]
		return (a["receiver"] as HitReceiver).receiver_id < (b["receiver"] as HitReceiver).receiver_id)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.normalized() if flat.length_squared() > 0.000001 else Vector3.FORWARD
	for entry in ordered:
		if accepted_receiver_ids.size() >= MAX_REGISTRY:
			return float(entry["t"])
		var receiver := entry["receiver"] as HitReceiver
		var on_boss := spec.boss_arrow_cap > 0 and BossLimits.boss_of(receiver) != null
		if _volley_capped(receiver.receiver_id) or (on_boss and int(volley_hits.get(receiver.receiver_id, 0)) >= spec.boss_arrow_cap):
			# This receiver has had its share of this volley; contact still stops the arrow.
			accepted_receiver_ids[receiver.receiver_id] = true
			hits_left -= 1
			if hits_left <= 0:
				return float(entry["t"])
			continue
		var data := payload.duplicate(true)
		data["attack_instance"] = instance_id
		data["receiver_id"] = receiver.receiver_id
		data["window_index"] = 0
		data["latched_direction"] = flat
		data["arrow_index"] = arrow_index
		data.make_read_only()
		var event := receiver.apply_damage(data)
		if event.is_empty():
			continue
		accepted_receiver_ids[receiver.receiver_id] = true
		if on_boss or spec.volley_receiver_cap > 0:
			volley_hits[receiver.receiver_id] = int(volley_hits.get(receiver.receiver_id, 0)) + 1
		last_events.append(event)
		receiver.request_feedback(float(event.get("hitstop_seconds", 0.0)), Engine.get_physics_frames())
		hit.emit(event, receiver)
		hits_left -= 1
		if hits_left <= 0:
			return float(entry["t"])
	return -1.0

func _volley_capped(receiver_id: int) -> bool:
	return spec.volley_receiver_cap > 0 and int(volley_hits.get(receiver_id, 0)) >= spec.volley_receiver_cap
