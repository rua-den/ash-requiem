extends RefCounted
## Owns the Ultimate: its press buffer, the start from a full Demon Energy meter, the action every weapon slot
## carries for it and the single strike around the player. The action runs on the weapon's ActionRunner, so it
## has an attack instance ID, a swing clip and the usual commitment. The strike goes through each target's
## HitReceiver, so armor, wards and health gates answer it as they answer a swing.

## "heavy" and "spin" pick the body's spinning sweep and the heavy lunge/trail roles.
const ACTION_ID := &"ultimate_heavy_spin"
## Read by substring: "heavy" breaks brace, cuts strings and dents plates, "finisher" gets the big impact.
const STYLE_EVENT := &"ultimate_heavy_finisher"
## Receivers in this group are copies of one actor: the strike may only try the nearest of them.
const PROJECTION_GROUP := &"ash_projection"
const HURTBOX_MASK := 1 << 4
const MAX_RESULTS := 32

var _p: Object
var _press_tick := -1000
var _struck_instance := 0

func _init(player: Object) -> void:
	_p = player

## The Ultimate as this weapon swings it: its heaviest ground clip, timed by the demon tuning.
static func action_for(actions: Array[CombatAction], def: WeaponDef) -> CombatAction:
	var tuning := AshDemonTuning.shared()
	var wanted: StringName = &""
	if def != null:
		wanted = def.heavy_by_step.back() if not def.heavy_by_step.is_empty() else def.neutral_heavy_id
	var base: CombatAction = actions[0]
	for action in actions:
		if action.action_id == wanted or (def == null and action.action_id == &"heavy_neutral"):
			base = action
	var out := CombatAction.new()
	out.action_id = ACTION_ID
	out.animation_key = base.animation_key
	out.startup_seconds = tuning.startup_ticks / 60.0
	out.active_seconds = tuning.active_ticks / 60.0
	out.recovery_seconds = tuning.recovery_ticks / 60.0
	out.hit_windows = [Vector2(out.startup_seconds, out.startup_seconds + out.active_seconds)]
	# It ends like the ground heavy it is swung from: the same follow-ups and cancel rules, from recovery only.
	out.source_constraint = CombatAction.SourceConstraint.GROUND
	out.destination_constraint = base.destination_constraint
	out.follow_up_ids = base.follow_up_ids.duplicate()
	if def != null:
		out.follow_up_ids = [def.opener_id]
	out.queue_windows = [Vector2(out.startup_seconds + out.active_seconds, out.startup_seconds + out.active_seconds + out.recovery_seconds)]
	out.whiff_cancelable = base.whiff_cancelable
	out.hit_cancel_delay = base.hit_cancel_delay
	out.tags = [&"heavy", &"ultimate"]
	out.payload = {
		&"damage": tuning.damage,
		&"poise_damage": tuning.damage,
		&"hitstun_seconds": tuning.hitstun_seconds,
		&"knockback_speed_mps": tuning.knockback_mps,
		&"hitstop_seconds": tuning.hitstop_seconds,
		&"launch_velocity_mps": Vector3.ZERO,
		&"style_event": STYLE_EVENT,
	}
	return out

func reset() -> void:
	_press_tick = -1000

func pull_press() -> void:
	while _p._consume_edge(&"ultimate"):
		if not _p.demon_energy.is_full():
			_p.ultimate_denied.emit()
			continue
		_press_tick = _p.physics_tick

## Starts a buffered press once the player stands free of a committed action. True when it started.
func try_start() -> bool:
	if _p.physics_tick - _press_tick > _p.INPUT_BUFFER_TICKS or _p._dodge_left > 0 or not _p.motor.is_on_floor():
		return false
	var runner: ActionRunner = _p.action_runner
	if runner == null or not runner.has_action(ACTION_ID) or not _p._can_interrupt_action() or not _p.demon_energy.spend():
		return false
	_press_tick = -1000
	_struck_instance = 0 # a rebuilt loadout restarts its runners' instance numbers
	var facing: Vector3 = _p._release_facing()
	_p._runner_reset("ultimate")
	_p._guard_state.reset()
	_p._dodge_buffer_tick = -1000
	_p._hit_instance_id = -1
	_p._lunge_speed = 0.0
	_p.motor.facing = facing
	runner.force_start(ACTION_ID)
	_p.weapon_log.emit("ultimate", {"instance": runner.instance_id})
	_p.ultimate_started.emit()
	return true

func running() -> bool:
	var runner: ActionRunner = _p.action_runner
	return runner != null and runner.current_action_id == ACTION_ID

## Windup and strike: rooted, no jump, and nothing can hurt the player.
func committed() -> bool:
	if not running():
		return false
	var tuning := AshDemonTuning.shared()
	return _p.action_runner.elapsed_ticks < tuning.startup_ticks + tuning.active_ticks

## One strike per attack instance, on the first active tick, around the player. Returns the accepted events.
func strike(action: CombatAction, snapshot: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var instance := int(snapshot.get("instance_id", 0))
	if instance <= 0 or instance == _struck_instance or String(snapshot.get("phase", "")) != "active":
		return events
	_struck_instance = instance
	var data := action.payload.duplicate(true)
	data["posture_gain"] = AshDemonTuning.shared().posture_gain
	return strike_area(_p.motor, _p.melee_hitbox, data, instance, AshDemonTuning.shared().radius_m)

## One hit on every live enemy within `radius` of the player, under the walls and projection rules. Area weapon
## skills strike through here too, so they answer the same way the Ultimate does.
static func strike_area(motor: CharacterBody3D, hitbox: MeleeHitbox, data: Dictionary, instance: int, radius: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for receiver: HitReceiver in _targets(motor, hitbox, radius):
		var target := receiver.get_parent() as Node3D
		var to: Vector3 = target.global_position - motor.global_position if target != null else motor.facing
		to.y = 0.0
		var payload := data.duplicate(true)
		payload["attack_instance"] = instance
		payload["receiver_id"] = receiver.receiver_id
		payload["window_index"] = 0
		payload["latched_direction"] = to.normalized() if to.length_squared() > 0.000001 else motor.facing
		payload.make_read_only()
		var event := receiver.apply_damage(payload)
		if event.is_empty():
			continue
		events.append(event)
		var hold := float(event.get("hitstop_seconds", 0.0))
		hitbox.local_hitstop.request(hold, Engine.get_physics_frames())
		receiver.request_feedback(hold, Engine.get_physics_frames())
	return events

## Live enemy receivers inside the radius with no wall between, in receiver-id order.
static func _targets(motor: CharacterBody3D, hitbox: MeleeHitbox, radius: float) -> Array[HitReceiver]:
	var found: Array[HitReceiver] = []
	var space := motor.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = radius
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis.IDENTITY, motor.global_position)
	params.collision_mask = HURTBOX_MASK
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var projection: HitReceiver = null
	var projection_distance := INF
	for result in space.intersect_shape(params, MAX_RESULTS):
		var hurtbox := result.get("collider") as Hurtbox
		var receiver: HitReceiver = hurtbox.get_hit_receiver() if hurtbox != null else null
		if receiver == null or receiver.receiver_id <= 0 or receiver.team_id <= 0 or not receiver.is_alive() \
				or receiver.receiver_id == hitbox.attacker_receiver_id or receiver.team_id == hitbox.attacker_team or found.has(receiver):
			continue
		var line := PhysicsRayQueryParameters3D.create(motor.global_position, hurtbox.global_position, 1, [motor.get_rid()])
		if not space.intersect_ray(line).is_empty():
			continue
		if receiver.is_in_group(PROJECTION_GROUP):
			var distance := motor.global_position.distance_squared_to(hurtbox.global_position)
			if distance < projection_distance:
				projection = receiver
				projection_distance = distance
			continue
		found.append(receiver)
	if projection != null:
		found.append(projection)
	found.sort_custom(func(a: HitReceiver, b: HitReceiver) -> bool: return a.receiver_id < b.receiver_id)
	return found
