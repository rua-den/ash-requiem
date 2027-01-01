extends SmokeBase
## Real overlapping Area3D/Hurtbox/HitReceiver fixtures in the physics world. No synthetic damage.
## The action fixture is authored here, independent of any alternate weapon resource or presentation.

class RefusingReceiver extends HitReceiver:
	func apply_damage(_payload: Dictionary) -> Dictionary:
		return {}

var _stage: Node3D
var _hitbox: MeleeHitbox
var _origin := Vector3(0, 1, 0)
var _prepared: Array[Dictionary] = []
var _accepted: Array[Dictionary] = []
var _retire: HitReceiver

func _run() -> void:
	_new_stage()
	await _frames(2)
	var stock := _action()
	_check(_hitbox.sample_offsets(stock, Vector3.FORWARD) == [Vector3.FORWARD], "legacy single sphere stays at 1m")
	var contract := stock.get_property_list().any(func(p: Dictionary) -> bool: return p.name == "window_sample_offsets")
	_check(contract and _hitbox.has_method("sample_radius") and _hitbox.has_method("set_r2_hit_hooks")
		and _hitbox.has_method("clear_r2_hit_hooks"), "optional window geometry and actual-hit hook API exists")
	if not contract or not _hitbox.has_method("set_r2_hit_hooks") or not _hitbox.has_method("sample_radius"):
		await _clean()
		_finish("R2_WINDOW_GEOMETRY_SMOKE")
		return
	_check(is_equal_approx(_hitbox.call("sample_radius", stock), 0.25), "legacy sphere radius")
	stock.arc_angle_samples = 3
	stock.arc_distance_samples = 2
	stock.arc_half_angle_degrees = 30.0
	stock.arc_min_distance = 1.0
	stock.arc_max_distance = 2.0
	stock.arc_radius = 0.4
	var arc: Array[Vector3] = _hitbox.sample_offsets(stock, Vector3.FORWARD)
	_check(arc.size() == 6 and arc[0].is_equal_approx(Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(-30.0)))
		and arc[-1].is_equal_approx(Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(30.0)) * 2.0)
		and is_equal_approx(_hitbox.call("sample_radius", stock), 0.4), "legacy arc samples and radius unchanged")
	_validation()
	await _clean()
	await _windows()
	await _walls()
	await _hooks()
	await _legacy_hooks()
	await _freed_candidate()
	_finish("R2_WINDOW_GEOMETRY_SMOKE")

func _new_stage() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_hitbox = MeleeHitbox.new()
	_hitbox.attacker_receiver_id = 1
	_hitbox.attacker_team = 1
	_hitbox.feedback_enabled = false
	_stage.add_child(_hitbox)

func _clean() -> void:
	_stage.queue_free()
	await process_frame
	await _frames(2)

func _action() -> CombatAction:
	var action := CombatAction.new()
	action.action_id = &"r2_fixture"
	action.animation_key = &"r2_fixture_anim"
	action.startup_seconds = 0.0
	action.active_seconds = 0.5
	action.recovery_seconds = 0.15
	action.hit_windows = [Vector2(0.1, 0.2), Vector2(0.3, 0.4)]
	action.multi_hit = true
	action.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	action.payload[&"damage"] = 10.0
	return action

func _geometry(action: CombatAction, first: PackedVector3Array, second: PackedVector3Array, radius := 0.25) -> CombatAction:
	var offsets: Array[PackedVector3Array] = [first, second]
	action.set("window_sample_offsets", offsets)
	action.set("window_sample_radii", PackedFloat32Array([radius, radius]))
	return action

func _cross() -> CombatAction:
	return _geometry(_action(), PackedVector3Array([Vector3(-1, 0, 1), Vector3(0, 0, 2), Vector3(1, 0, 3)]),
		PackedVector3Array([Vector3(1, 0, 1), Vector3(0, 0, 2), Vector3(-1, 0, 3)]))

func _straight(radius := 0.25) -> CombatAction:
	var points := PackedVector3Array([Vector3(0, 0, 2)])
	return _geometry(_action(), points, points, radius)

func _library() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	library.add_animation(&"r2_fixture_anim", Animation.new())
	return library

func _valid(action: CombatAction) -> Array[Dictionary]:
	return CombatActionValidator.new().validate([action], _library())

func _invalid(action: CombatAction, field: String) -> void:
	var errors := _valid(action)
	_check(errors.any(func(row: Dictionary) -> bool: return String(row.field).begins_with(field)), "validator rejects " + field)

func _validation() -> void:
	var good := _cross()
	_check(_valid(good).is_empty(), "valid two-window action")
	_check(_hitbox.call("sample_offsets", good, Vector3.RIGHT, 0) == [Vector3(1, 0, -1), Vector3(2, 0, 0), Vector3(3, 0, 1)],
		"local x right and positive z forward rotate to planar facing")
	_check(is_equal_approx(_hitbox.call("sample_radius", good, 1), 0.25), "exact per-window radius")
	var bad := _cross()
	bad.set("window_sample_radii", PackedFloat32Array([0.25]))
	_invalid(bad, "window_sample_radii")
	_check(_hitbox.call("sample_offsets", bad, Vector3.FORWARD, 0).is_empty(), "invalid whole geometry does not fall back")
	bad = _cross()
	var short: Array[PackedVector3Array] = [PackedVector3Array([Vector3.ZERO])]
	bad.set("window_sample_offsets", short)
	_invalid(bad, "window_sample_offsets")
	for point: PackedVector3Array in [PackedVector3Array(), PackedVector3Array([Vector3(NAN, 0, 1)]),
			PackedVector3Array([Vector3(0, 0.1, 1)]), PackedVector3Array([Vector3(4.01, 0, 0)])]:
		bad = _geometry(_action(), point, PackedVector3Array([Vector3.ZERO]))
		_invalid(bad, "window_sample_offsets")
	var many := PackedVector3Array()
	many.resize(17)
	_invalid(_geometry(_action(), many, PackedVector3Array([Vector3.ZERO])), "window_sample_offsets")
	for radius: float in [0.0, -0.2, NAN, INF]:
		_invalid(_straight(radius), "window_sample_radii")
	bad = _cross()
	bad.payload[&"posture_gain"] = 1.0
	_invalid(bad, "payload")
	_check(_hitbox.call("sample_offsets", good, Vector3.FORWARD, 4).is_empty() and _hitbox.call("sample_radius", good, 4) == 0.0,
		"nonexistent override window is closed")

func _target(id: int, at: Vector3, refusing := false, socket_offset := Vector3.ZERO) -> HitReceiver:
	var target := Node3D.new()
	_stage.add_child(target)
	target.position = at
	var receiver: HitReceiver = RefusingReceiver.new() if refusing else HitReceiver.new()
	receiver.name = "HitReceiver"
	receiver.receiver_id = id
	receiver.team_id = 2
	target.add_child(receiver)
	_hurt(receiver, Vector3.ZERO, socket_offset)
	return receiver

func _hurt(receiver: HitReceiver, at: Vector3, socket_offset := Vector3.ZERO) -> void:
	var box := Hurtbox.new()
	box.receiver_path = NodePath("../HitReceiver")
	box.collision_layer = 1 << 4
	box.collision_mask = 0
	receiver.get_parent().add_child(box)
	box.position = at
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.1
	shape.shape = sphere
	box.add_child(shape)
	shape.position = socket_offset

func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	_stage.add_child(wall)
	wall.position = at
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	wall.add_child(shape)

func _strike(action: CombatAction, instance: int, time: float = 0.15, dir: Vector3 = Vector3.FORWARD) -> Array[Dictionary]:
	return _hitbox.step_hit(action, {"instance_id": instance, "elapsed_seconds": time}, _origin, dir)

func _ids(events: Array[Dictionary]) -> Array:
	return events.map(func(event: Dictionary) -> int: return event.receiver_id)

func _windows() -> void:
	_new_stage()
	var first := _target(103, Vector3(-1, 1, -1))
	var cross := _target(101, Vector3(0, 1, -2))
	var second := _target(102, Vector3(1, 1, -1))
	var legacy_only := _target(104, Vector3(0, 1, -1))
	await _frames(3)
	var action := _cross()
	var events := _strike(action, 1)
	_check(_ids(events) == [101, 103] and first.health == 90.0 and cross.health == 90.0 and second.health == 100.0,
		"window 1 hits its diagonal and crossing, sorted")
	_check(_strike(action, 1, 0.17, Vector3.RIGHT).is_empty(), "same window cannot hit twice")
	events = _strike(action, 1, 0.35, Vector3.RIGHT)
	_check(_ids(events) == [101, 102] and second.health == 90.0 and cross.health == 80.0 and first.health == 90.0
		and legacy_only.health == 100.0, "window 2 retains latched direction, only second and intersection")
	_check(events.all(func(event: Dictionary) -> bool: return event.is_read_only() and event.window_index == 1 and event.latched_direction == Vector3.FORWARD), "exact immutable per-window events")
	_check(_strike(action, 1, 0.37).is_empty(), "second window deduplicates")
	var runner := ActionRunner.new()
	_check(runner.configure([action], _library(), action.action_id).is_empty() and runner.force_start(action.action_id), "fixture runner starts")
	_hitbox.reset()
	runner.elapsed_ticks = 9
	events = _hitbox.step_hit(runner.current_action, runner.snapshot(), _origin, Vector3.FORWARD)
	_check(_ids(events) == [101, 103], "runner first window")
	runner.interrupt("fixture_interruption")
	await _frames(15)
	_check(_hitbox.step_hit(runner.current_action, runner.snapshot(), _origin, Vector3.FORWARD).is_empty() and second.health == 90.0,
		"interrupt before second window produces no second hit")
	var bad := _straight()
	bad.set("window_sample_radii", PackedFloat32Array([NAN, 0.25]))
	_check(_strike(bad, 2).is_empty() and cross.health == 70.0, "invalid runtime override does not hit")
	await _clean()

func _walls() -> void:
	_new_stage()
	var target := _target(201, Vector3(0, 1, -2))
	_wall(Vector3(0, 1, -1), Vector3(0.7, 0.9, 0.1))
	await _frames(3)
	var action := _straight()
	action.set("requires_world_clear", true)
	_check(_strike(action, 1).is_empty() and target.health == 100.0, "opt-in direct wall blocks actual contact")
	action.set("requires_world_clear", false)
	_check(_ids(_strike(action, 2)) == [201] and target.health == 90.0, "non-opt-in legacy contact still lands")
	await _clean()
	# Shape center is raised relative to the Hurtbox AND receiver owner. A root-center ray is wrong.
	for blocked: bool in [true, false]:
		_new_stage()
		target = _target(201, Vector3(0, 0, -2), false, Vector3(0, 1.6, 0))
		_wall(Vector3(0, 1.3 if blocked else 0.5, -1), Vector3(0.7, 0.15, 0.1))
		_wall(Vector3(0, -0.2, -1), Vector3(5, 0.4, 5))
		await _frames(3)
		action = _straight(0.75)
		action.set("requires_world_clear", true)
		var events := _strike(action, 1)
		_check(events.is_empty() if blocked else _ids(events) == [201],
			"raised socket ray from the actual contact height, root center opposite: blocked=%s" % blocked)
		_check(target.health == (100.0 if blocked else 90.0), "raised socket outcome matches its actual shape")
		await _clean()
	_new_stage()
	target = _target(201, Vector3(-1, 1, -2))
	_hurt(target, Vector3(2, 0, 0))
	_wall(Vector3(-0.5, 1, -1), Vector3(0.4, 0.8, 0.1))
	await _frames(3)
	var points := PackedVector3Array([Vector3(-1, 0, 2), Vector3(1, 0, 2)])
	action = _geometry(_action(), points, points)
	action.set("requires_world_clear", true)
	_check(_ids(_strike(action, 1)) == [201] and target.health == 90.0, "two hurtboxes, one clear overlap accepts once")
	await _clean()

func _prepare(_action: CombatAction, receiver: HitReceiver, payload: Dictionary, origin: Vector3, facing: Vector3, clear: bool) -> Dictionary:
	_prepared.append({"id": receiver.receiver_id, "clear": clear, "origin": origin, "facing": facing,
		"mutable": not payload.is_read_only()})
	if receiver.receiver_id == 304:
		return {}
	if receiver.receiver_id == 305:
		receiver.receiver_id = 306 # pooled identity changed during the pre-hit boundary
	if clear:
		payload["posture_gain"] = 7.0
	return payload

func _accept(_action: CombatAction, receiver: HitReceiver, event: Dictionary, origin: Vector3, facing: Vector3, clear: bool) -> void:
	_accepted.append({"id": receiver.receiver_id, "clear": clear, "origin": origin, "facing": facing,
		"immutable": event.is_read_only(), "posture": event.get("posture_gain"), "health": receiver.health})

func _hooks() -> void:
	_new_stage()
	# Deliberately reverse insertion. All receivers overlapped; one real wall, one refusal, one hook veto, one stale identity.
	var stale := _target(305, Vector3(0, 1, -2))
	var veto := _target(304, Vector3(0, 1, -2))
	var refused := _target(303, Vector3(0, 1, -2), true)
	var clear := _target(302, Vector3(1, 1, -2))
	var blocked := _target(301, Vector3(-1, 1, -2))
	_wall(Vector3(-0.5, 1, -1), Vector3(0.4, 0.8, 0.1))
	await _frames(3)
	var points := PackedVector3Array([Vector3(-1, 0, 2), Vector3(0, 0, 2), Vector3(1, 0, 2)])
	var action := _geometry(_action(), points, points)
	_hitbox.call("set_r2_hit_hooks", _prepare, _accept)
	var events := _strike(action, 1)
	_check(_prepared.map(func(row: Dictionary) -> int: return row.id) == [301, 302, 303, 304, 305], "prepare is sorted once per attempted receiver")
	_check(_ids(events) == [301, 302] and blocked.health == 90.0 and clear.health == 90.0
		and refused.health == 100.0 and veto.health == 100.0 and stale.health == 100.0, "legacy through-wall damage preserved; veto/refusal/stale token never damage")
	_check(_accepted.size() == 2 and not _accepted[0].clear and _accepted[0].posture == null
		and _accepted[1].clear and _accepted[1].posture == 7.0 and _accepted.all(func(row: Dictionary) -> bool: return row.immutable),
		"accepted callback observes real immutable receipt and actual clearance")
	_check(_prepared.all(func(row: Dictionary) -> bool: return row.mutable and row.origin == _origin and row.facing == Vector3.FORWARD),
		"prepare receives mutable data and cast origin/facing")
	_check(action.payload.size() == 7, "runtime enrichment never alters authored shared payload")
	_hitbox.call("clear_r2_hit_hooks")
	var count := _accepted.size()
	events = _strike(action, 2)
	_check(_accepted.size() == count and blocked.health == 80.0 and clear.health == 80.0 and not events[0].has("posture_gain"),
		"cleared hooks restore ordinary immutable events")
	# Invalid target-bound callable after its object was freed, should neither invoke nor block legacy.
	var owner := Node.new()
	var invalid := Callable(owner, "get_name")
	owner.free()
	_hitbox.call("set_r2_hit_hooks", invalid, invalid)
	events = _strike(action, 3)
	_check(blocked.health == 70.0 and not events.is_empty() and _accepted.size() == count, "invalid callback safe")
	await _clean()

## Actual original geometry, not merely an alternate with its optional wall gate disabled.
func _legacy_hooks() -> void:
	_new_stage()
	_prepared.clear()
	_accepted.clear()
	var blocked := _target(401, Vector3(0, 1, -1))
	_wall(Vector3(0, 1, -0.5), Vector3(0.4, 0.8, 0.1))
	await _frames(3)
	var legacy := _action()
	_hitbox.call("set_r2_hit_hooks", _prepare, _accept)
	var events := _strike(legacy, 1)
	_check(_ids(events) == [401] and blocked.health == 90.0 and _accepted.size() == 1 and not _accepted[0].clear,
		"original single sphere still deals its normal damage through a wall with contact_clear=false")
	legacy.set("requires_world_clear", true)
	_check(_strike(legacy, 2).is_empty() and _prepared.size() == 1 and _accepted.size() == 1,
		"opt-in wall rejection does not call prepare or accepted")
	await _clean()
	_new_stage()
	var clear := _target(401, Vector3(0, 1, -1))
	# The motor is world layer 1, starts under the ray, and is excluded just as the native ultimate does.
	var motor := CharacterBody3D.new()
	motor.name = "Motor"
	motor.collision_layer = 1
	_stage.add_child(motor)
	motor.position = _origin
	var shape := CollisionShape3D.new()
	var body := SphereShape3D.new()
	body.radius = 0.3
	shape.shape = body
	motor.add_child(shape)
	_wall(Vector3(0, -0.2, 0), Vector3(5, 0.4, 5))
	await _frames(3)
	_hitbox.call("set_r2_hit_hooks", _prepare, _accept)
	legacy.payload[&"damage"] = 0.0
	events = _strike(legacy, 1)
	_check(_ids(events) == [401] and clear.health == 100.0 and clear.hit_count == 1
		and _accepted.size() == 2 and _accepted[-1].clear and _accepted[-1].health == 100.0,
		"clear motor exclusion and floor; accepted zero-HP event is still the receiver's actual receipt")
	await _clean()

func _retire_prepare(_action: CombatAction, receiver: HitReceiver, payload: Dictionary, _origin: Vector3, _facing: Vector3, _clear: bool) -> Dictionary:
	if receiver.receiver_id == 401 and is_instance_valid(_retire):
		_retire.free()
	return payload

func _freed_candidate() -> void:
	_new_stage()
	_accepted.clear()
	_retire = _target(402, Vector3(0, 1, -2))
	var first := _target(401, Vector3(0, 1, -2))
	await _frames(3)
	_hitbox.call("set_r2_hit_hooks", _retire_prepare, _accept)
	var events := _strike(_straight(), 1)
	_check(_ids(events) == [401] and first.health == 90.0 and _accepted.size() == 1 and _accepted[0].id == 401,
		"stale candidate freed by earlier callback does not invoke or consume a late hit")
	await _clean()
