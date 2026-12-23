class_name AshPlayerMotor
extends CharacterBody3D

const LOCOMOTION_SPEED := 5.0

## Per-character run speed (Player.apply_character_stats); defaults to the constant.
var locomotion_speed := LOCOMOTION_SPEED
const LOCOMOTION_ACCELERATION := 30.0
const BRAKE_ACCELERATION := 40.0
const GRAVITY := 24.0
const FALL_SPEED := 35.0
const AIR_ACCELERATION := 20.0
const TURN_SPEED := TAU * 2.0
const AIR_TURN_SPEED := TAU * 2.5
const MAX_REQUEST_SPEED := 8.0
## Ceiling for a request marked "dodge" only: the skill tree caps dodge distance at 3.6 m over the 0.3 s dodge
## (12 m/s), plus float32 rounding. Every other unmarked request keeps MAX_REQUEST_SPEED.
const MAX_DODGE_REQUEST_SPEED := 12.001
## Ceiling for a request marked "attack": the fastest authored move is the gauntlet counter lunge
## (0.8 m over its 0.05 s startup less one tick, 24 m/s), plus rounding. dodge_distance_smoke checks every attack.
const MAX_ATTACK_REQUEST_SPEED := 24.001
const FLOOR_SNAP := 0.15

@export var reset_position := Vector3(0.0, 0.9, 0.0)
var facing := Vector3.FORWARD
var last_step_tick := -1
var last_step_reason := ""
var step_count := 0
var _override_active := false
## Aerial hooks (set by the player each tick; defaults keep the ground behaviour unchanged).
## Gravity multiplier (hang time = reduced gravity).
var gravity_scale := 1.0
## Planar velocity the body steers toward while airborne.
var air_drift := Vector3.ZERO
## Overrides vertical velocity while finite (slam dive). NAN = normal gravity.
var vertical_override := NAN
var _launch_pending := false
var _launch_speed := 0.0

func _ready() -> void:
	up_direction = Vector3.UP
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = FLOOR_SNAP
	floor_constant_speed = true
	safe_margin = 0.001
	max_slides = 4
	collision_layer = 1 << 1
	collision_mask = 1

func reset_motion(reset_facing := Vector3.FORWARD, preserve_tick := true) -> void:
	velocity = Vector3.ZERO
	position = reset_position
	facing = _planar(reset_facing, Vector3.FORWARD)
	if not preserve_tick:
		last_step_tick = -1
	_override_active = false
	gravity_scale = 1.0
	air_drift = Vector3.ZERO
	vertical_override = NAN
	_launch_pending = false
	last_step_reason = "reset"

## Next step starts moving up at `speed` m/s even from the floor.
func launch(speed: float) -> void:
	_launch_pending = true
	_launch_speed = speed

## Scripted ground traversals use the same collision shape and mask as regular locomotion.
## Check mode leaves position unchanged; advance mode stops at safe travel on a collision.
func sweep_planar_motion(destination: Vector3, advance: bool = false) -> bool:
	var displacement := destination - global_position
	displacement.y = 0.0
	if displacement.is_zero_approx():
		return true
	var collision := KinematicCollision3D.new() if advance else null
	var blocked := test_move(global_transform, displacement, collision, safe_margin)
	if advance:
		var travel := collision.get_travel() if blocked else displacement
		# Movement recovery can include a small perpendicular correction; keep this traversal on its path.
		var direction := displacement.normalized()
		global_position += direction * clampf(travel.dot(direction), 0.0, displacement.length())
	return not blocked

func classify_slope(normal: Vector3) -> Dictionary:
	if not normal.is_finite() or normal.length_squared() < 0.000001:
		return {"valid": false, "walkable": false, "angle": INF}
	var angle := acos(clampf(normal.normalized().dot(Vector3.UP), -1.0, 1.0))
	return {"valid": true, "walkable": angle <= floor_max_angle + 0.0001, "angle": angle}

func step_motor(delta: float, tick: int, intent: Vector2, camera_right: Vector3, camera_back: Vector3, motion_request: Dictionary = {}) -> Dictionary:
	if not is_finite(delta) or delta <= 0.0 or tick <= last_step_tick:
		last_step_reason = "invalid_step"
		return _snapshot(false, false)
	last_step_reason = "normal"
	var basis := _camera_basis(camera_right, camera_back)
	var invalid_basis := basis.is_empty()
	if invalid_basis:
		basis = [Vector3.ZERO, Vector3.ZERO]
	var direction := _intent_world(intent, basis[0], basis[1])
	var invalid_intent := not intent.is_finite()
	var request_valid := not motion_request.is_empty()
	var accepted_request := false
	var rejected_request := false
	var was_override := _override_active
	if request_valid:
		var raw_velocity: Variant = motion_request.get("velocity", Vector3.INF)
		var raw_facing: Variant = motion_request.get("facing", Vector3.ZERO)
		var requested_velocity := raw_velocity as Vector3 if raw_velocity is Vector3 else Vector3.INF
		var requested_facing := raw_facing as Vector3 if raw_facing is Vector3 else Vector3.ZERO
		var max_speed := MAX_DODGE_REQUEST_SPEED if motion_request.get("dodge", false) else MAX_REQUEST_SPEED
		if motion_request.get("attack", false):
			max_speed = MAX_ATTACK_REQUEST_SPEED
		if is_on_floor() and _valid_request(requested_velocity, max_speed):
			velocity.x = requested_velocity.x
			velocity.z = requested_velocity.z
			accepted_request = true
			last_step_reason = "motion_request"
			if requested_facing.length_squared() > 0.000001:
				facing = _planar(requested_facing, facing)
		else:
			rejected_request = true
			last_step_reason = "rejected_motion_request"
	_override_active = accepted_request
	if not accepted_request:
		if is_on_floor():
			if was_override:
				velocity.x = 0.0
				velocity.z = 0.0
			var desired := direction * locomotion_speed
			var acceleration := BRAKE_ACCELERATION if direction == Vector3.ZERO else LOCOMOTION_ACCELERATION
			var planar_velocity := Vector3(velocity.x, 0.0, velocity.z).move_toward(desired, acceleration * delta)
			velocity.x = planar_velocity.x
			velocity.z = planar_velocity.z
			if direction != Vector3.ZERO:
				facing = _turn_facing(facing, direction, TURN_SPEED * delta)
	var launching := _launch_pending
	if launching:
		_launch_pending = false
		velocity.y = _launch_speed
		floor_snap_length = 0.0
	elif is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y = move_toward(velocity.y, -FALL_SPEED, GRAVITY * gravity_scale * delta)
	if is_finite(vertical_override):
		velocity.y = vertical_override
	if not is_on_floor() or launching:
		var planar := Vector3(velocity.x, 0.0, velocity.z).move_toward(air_drift, AIR_ACCELERATION * delta)
		velocity.x = planar.x
		velocity.z = planar.z
	var was_floor := is_on_floor()
	move_and_slide()
	floor_snap_length = FLOOR_SNAP
	if not was_floor and is_on_floor():
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = 0.0
	# A lunge that runs off a ledge must not keep its burst speed through the fall.
	if accepted_request and motion_request.get("attack", false) and not is_on_floor():
		var carried := Vector3(velocity.x, 0.0, velocity.z).limit_length(MAX_REQUEST_SPEED)
		velocity.x = carried.x
		velocity.z = carried.z
	last_step_tick = tick
	step_count += 1
	if invalid_intent:
		last_step_reason = "invalid_intent"
	elif invalid_basis:
		last_step_reason = "invalid_camera_basis"
	elif rejected_request:
		last_step_reason = "rejected_motion_request"
	return _snapshot(true, _override_active)

func _snapshot(accepted: bool, request_accepted: bool) -> Dictionary:
	return {"accepted": accepted, "step_accepted": accepted, "motion_request_accepted": request_accepted, "motion_request_rejected": last_step_reason == "rejected_motion_request", "tick": last_step_tick, "position": global_position, "velocity": velocity, "facing": facing, "grounded": is_on_floor(), "reason": last_step_reason}

func _camera_basis(camera_right: Vector3, camera_back: Vector3) -> Array:
	var right := Vector3(camera_right.x, 0.0, camera_right.z)
	var back := Vector3(camera_back.x, 0.0, camera_back.z)
	if not right.is_finite() or not back.is_finite() or right.length_squared() < 0.000001 or back.length_squared() < 0.000001:
		return []
	right = right.normalized()
	back = (back - right * right.dot(back))
	if back.length_squared() < 0.000001:
		return []
	return [right, back.normalized()]

func _intent_world(intent: Vector2, right: Vector3, back: Vector3) -> Vector3:
	if not intent.is_finite():
		return Vector3.ZERO
	var clamped := intent.limit_length(1.0)
	var world := right * clamped.x + back * clamped.y
	return world.limit_length(1.0)

func _valid_request(requested_velocity: Vector3, max_speed := MAX_REQUEST_SPEED) -> bool:
	return requested_velocity.is_finite() and absf(requested_velocity.y) <= 0.000001 and Vector2(requested_velocity.x, requested_velocity.z).length() <= max_speed + 0.000001

func _planar(value: Vector3, fallback: Vector3) -> Vector3:
	var result := Vector3(value.x, 0.0, value.z)
	if not result.is_finite() or result.length_squared() < 0.000001:
		result = Vector3(fallback.x, 0.0, fallback.z)
	return result.normalized() if result.length_squared() > 0.000001 else Vector3.FORWARD

## Turns the facing toward a planar direction at the air turn rate (airborne steering; no-op without input).
func steer_facing_in_air(direction: Vector3, delta: float) -> void:
	if direction.length_squared() > 0.000001:
		facing = _turn_facing(facing, direction, AIR_TURN_SPEED * delta)

func _turn_facing(current: Vector3, target: Vector3, amount: float) -> Vector3:
	var from_angle := atan2(current.x, current.z)
	var to_angle := atan2(target.x, target.z)
	var difference := angle_difference(from_angle, to_angle)
	if is_zero_approx(absf(difference) - PI):
		difference = PI
	var next_angle := from_angle + clampf(difference, -amount, amount)
	return Vector3(sin(next_angle), 0.0, cos(next_angle)).normalized()
