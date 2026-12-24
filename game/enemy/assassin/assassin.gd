class_name AshAssassin
extends AshGrunt
## Fragile skirmisher: orbits to the player's flank, telegraphs, lunges through along a heading locked before the
## strike, stands open in recovery, then retreats. One director token from the close-in until the recovery ends.
## In Veyr (veyr_ground) moves are probed against walls and ledges first; the arena has no inner walls, so there only
## its square is checked (a wall in the lane still blocks sight and so the blade). No randomness.

const PROBE_STEP := 0.25
const CHEST := 0.82
## Headings tried (degrees off the wanted one) when the way ahead is blocked.
const STEER_ANGLES: Array[float] = [0.0, 40.0, -40.0, 80.0, -80.0, 120.0, -120.0]
const STEER_PROBE := 0.7

var _flank_side := 1.0
var _flank_time := 0.0
var _side_picked := false
var _retreat_left := 0.0
var _locked := false
var _lunge_dir := Vector3.FORWARD
var _lunge_left := 0.0
var _lunge_hit_done := false
var _cue_rim_on := false

func _init() -> void:
	tuning = preload("res://game/enemy/assassin/assassin_tuning.tres")
	_windup_len = tuning.windup_seconds
	last_windup_seconds = tuning.windup_seconds

func _ready() -> void:
	super._ready()
	receiver.max_health = _t().max_health
	receiver.reset_health()

func _t() -> AshAssassinTuning:
	return tuning as AshAssassinTuning

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_clear_moves()
	_flank_side = 1.0
	_set_cue_rim(false)

func _clear_moves() -> void:
	_flank_time = 0.0
	_side_picked = false
	_retreat_left = 0.0
	_locked = false
	_lunge_dir = Vector3.FORWARD
	_lunge_left = 0.0
	_lunge_hit_done = false

## Every interruption (hit, stagger, launch, grapple, death, park, timeout) comes through here and frees the token.
func _end_attack() -> void:
	super._end_attack()
	_clear_moves()
	_set_cue_rim(false) # a corpse never reaches _apply_visuals again

# ---- public contracts -------------------------------------------------------

func is_retreating() -> bool:
	return _retreat_left > 0.0

func get_state_label() -> String:
	if state == State.CIRCLE and is_retreating():
		return "retreat"
	return String(State.keys()[state]).to_lower()

func _attack_tag() -> String:
	return "strike_2" # the animator's slash clip

func _in_armor() -> bool:
	return false

## A threat only while the blade can still reach: once the heading is locked, a target off the remaining path gets no
## cue. seconds_to_strike includes the travel, so the cue opens cue_seconds before the blow, not before the windup ends.
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	var target: Variant = _player_position()
	if target == null or not (state == State.WINDUP or (state == State.ACTIVE and not _lunge_hit_done)):
		return out
	var committed := state == State.ACTIVE or _locked
	var heading := _lunge_dir if committed else -global_transform.basis.z
	var travel := _lunge_left if committed else _t().lunge_distance
	if committed and not _in_path(target as Vector3, travel, _t().lunge_half_width):
		return out
	var ahead := heading.dot(_flat_strike_offset(target as Vector3))
	var secs := clampf(ahead - _t().lunge_reach, 0.0, travel) / _t().lunge_speed
	if state == State.WINDUP:
		secs += maxf(_windup_len - _timer, 0.0)
	out["threatening"] = true
	out["seconds_to_strike"] = secs
	out["in_cue"] = secs <= tuning.cue_seconds
	return out

## The flash follows the Issen window, so pressing on it is never early.
func _cue_lit() -> bool:
	return bool(get_threat()["in_cue"])

## The shared windup cue and strike flash whiten the whole body, which swallowed this dark figure for the length of
## the lunge. Same moments here, but the body stays dark and a bright rim carries the cue. Hit flash, armor and status
## tints still come from the presenter.
func _apply_visuals() -> void:
	var lit := state == State.ACTIVE or (state == State.WINDUP and _cue_lit())
	_set_cue_rim(lit)
	if not lit:
		super._apply_visuals()
	elif not _look.mats.is_empty():
		var t := _t()
		_look.apply(t.cue_color, t.cue_tint_weight, t.cue_color, t.cue_glow_energy, status, false, false)

func _set_cue_rim(on: bool) -> void:
	if on == _cue_rim_on or model == null:
		return
	_cue_rim_on = on
	var t := _t()
	var color := t.cue_color if on else model.rim_color
	for entry: Dictionary in model.body_materials:
		var material := entry["mat"] as ShaderMaterial
		material.set_shader_parameter(&"rim_color", Vector3(color.r, color.g, color.b))
		material.set_shader_parameter(&"rim_strength", t.cue_rim_strength if on else model.rim_strength)
		material.set_shader_parameter(&"rim_power", t.cue_rim_power if on else model.rim_power)

## The lane the lunge sweeps from here: the locked heading once committed, else the current facing.
func strike_contains(target_position: Vector3) -> bool:
	var heading := _lunge_dir if _locked else -global_transform.basis.z
	var offset := _flat_strike_offset(target_position)
	var ahead := heading.dot(offset)
	return ahead >= -0.1 and ahead <= _t().lunge_distance + _t().lunge_reach \
		and (offset - heading * ahead).length() <= _t().lunge_half_width

# ---- walkable ground --------------------------------------------------------

## How far a straight move along `dir` stays on walkable ground, clear of walls, up to `distance`.
func _walk_length(dir: Vector3, distance: float) -> float:
	if dir.length_squared() < 0.0001:
		return 0.0
	if not has_meta(&"veyr_ground"):
		var reach := distance
		if _arena_radius > 0.0:
			for axis: int in [0, 2]:
				if absf(dir[axis]) > 0.0001:
					reach = minf(reach, maxf((signf(dir[axis]) * _arena_radius - global_position[axis]) / dir[axis], 0.0))
		return reach
	var space := get_world_3d().direct_space_state
	var origin := global_position
	origin.y = float(get_meta(&"veyr_ground"))
	var floor_y := origin.y
	var walked := 0.0
	while walked < distance - 0.001:
		var next := minf(walked + PROBE_STEP, distance)
		var from := origin + dir * walked
		from.y = floor_y + CHEST
		# The same look-ahead margin as the campaign ground step, so a probed move is never slid off its line.
		var wall := PhysicsRayQueryParameters3D.create(from, from + dir * (next - walked + 0.34), 1)
		if not space.intersect_ray(wall).is_empty():
			break
		var dest := origin + dir * next
		dest.y = floor_y
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(dest + Vector3.UP * 0.46, dest - Vector3.UP * 0.51, 1))
		if ground.is_empty() or (ground.normal as Vector3).y < 0.70:
			break
		floor_y = (ground.position as Vector3).y
		walked = next
	return walked

## The wanted heading, or the nearest open one; zero when boxed in.
func _steer(dir: Vector3) -> Vector3:
	for angle: float in STEER_ANGLES:
		var candidate := dir.rotated(Vector3.UP, deg_to_rad(angle * _flank_side))
		if _walk_length(candidate, STEER_PROBE) >= STEER_PROBE - 0.001:
			return candidate
	return Vector3.ZERO

func _sight_clear(target: Vector3) -> bool:
	var from := global_position + Vector3.UP * CHEST
	var to := Vector3(target.x, from.y, target.z)
	return from.is_equal_approx(to) or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()

## Where the arena tests the screen (Endless), no lunge starts off it. Invalid in the Campaign and ENTER LAB.
func _on_screen() -> bool:
	if has_meta(&"veyr_ground") or _director == null or not _director.ranged_view.is_valid():
		return true
	return bool(_director.ranged_view.call(global_position + Vector3.UP * CHEST))

# ---- brain ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	delta = _step_prologue(delta)
	if delta < 0.0:
		return
	var target: Variant = _player_position()
	var player_dead: bool = _player != null and _player.has_method("is_dead") and _player.is_dead()
	var dist := INF
	var dir := Vector3.ZERO
	if target != null:
		var to_player := _flat_strike_offset(target as Vector3)
		dist = to_player.length()
		if dist > 0.0001:
			dir = to_player / dist
	var move := Vector3.ZERO
	match state:
		State.APPROACH, State.CIRCLE, State.CLOSE:
			if practice_dummy or target == null or player_dead:
				_end_attack()
				state = State.CIRCLE
				_face(dir, delta)
			else:
				_face(dir, delta)
				move = _locomotion(delta, dir, dist) * speed_mult
		State.WINDUP:
			# Dashed off screen: drop the lunge and the turn, but never once the cue can have lit.
			if _windup_len - _timer > tuning.cue_seconds and not _on_screen():
				_end_attack()
				state = State.CIRCLE
				_apply_visuals()
				return
			if not _locked:
				_face(dir, delta)
			_timer += delta
			if not _locked and _windup_len - _timer <= _t().lock_seconds:
				_lock_heading(dir)
			_update_telegraph(_timer / _windup_len)
			if _timer >= _windup_len:
				_begin_lunge()
		State.ACTIVE:
			move = _tick_lunge(delta, target)
		State.RECOVERY:
			_timer += delta
			if _timer >= tuning.recovery_seconds:
				_end_attack()
				state = State.CIRCLE
				_retreat_left = _t().retreat_seconds
		State.HITSTUN, State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.CIRCLE
	if state == State.HITSTUN:
		move += _knock_velocity
		_knock_velocity = _knock_velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	if _yank_time > 0.0:
		var yank_dt := minf(delta, _yank_time)
		_yank_time -= yank_dt
		if _yank_time < 0.0001:
			_yank_time = 0.0
		move += _yank_vec / tuning.yank_seconds * (yank_dt / maxf(delta, 0.0001))
	elif not practice_dummy and state != State.WINDUP and state != State.ACTIVE:
		move += _separation() # never while committed: the lane the player read must not drift
	var before := global_position
	_move_clamped(move * delta)
	# A lunge that runs into something stops there instead of sliding along it.
	if state == State.ACTIVE and _lunge_left > 0.0 and Vector2(global_position.x - before.x, global_position.z - before.z).length() < move.length() * delta * 0.5:
		_lunge_left = 0.0
	_apply_visuals()

func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	var t := _t()
	if state == State.CLOSE:
		return _close(delta, dir, dist)
	if is_retreating():
		_retreat_left -= delta
		var away := _steer(-dir)
		if dist >= t.retreat_distance or away.is_zero_approx():
			_retreat_left = 0.0
		return away * t.retreat_speed
	if state == State.APPROACH:
		if dist <= t.flank_engage_range:
			state = State.CIRCLE
		return _steer(dir) * t.approach_speed
	if dist > t.flank_engage_range + 1.5:
		state = State.APPROACH
		_side_picked = false
		return Vector3.ZERO
	if not _on_screen():
		return _steer(dir) * t.approach_speed # it may not attack from here, so it walks into view
	return _flank(delta, dir, dist)

## Orbit toward a point beside the player; ask for the attack token once there (or after flank_timeout).
func _flank(delta: float, dir: Vector3, dist: float) -> Vector3:
	var t := _t()
	var from_player := -dir
	var facing := _player_facing(from_player)
	if not _side_picked:
		var cross := facing.signed_angle_to(from_player, Vector3.UP)
		_flank_side = _strafe_sign if absf(cross) < 0.01 else signf(cross)
		_side_picked = true
		_flank_time = 0.0
	_flank_time += delta
	var error := from_player.signed_angle_to(facing.rotated(Vector3.UP, deg_to_rad(t.flank_angle_degrees) * _flank_side), Vector3.UP)
	var in_place := absf(error) <= deg_to_rad(t.flank_tolerance_degrees) and dist <= t.flank_radius + 0.8
	if (in_place or _flank_time >= t.flank_timeout) and (_director == null or _director.request_token(self)):
		_has_token = _director != null
		state = State.CLOSE
		_close_time = 0.0
		return Vector3.ZERO
	var tangent := from_player.rotated(Vector3.UP, PI * 0.5 * signf(error))
	var wanted := tangent * clampf(absf(error) / deg_to_rad(t.flank_tolerance_degrees), 0.0, 1.0)
	wanted += dir * clampf(dist - t.flank_radius, -1.0, 1.0)
	if wanted.length_squared() < 0.01:
		return Vector3.ZERO
	var heading := wanted.normalized()
	if _walk_length(heading, STEER_PROBE) < STEER_PROBE - 0.001:
		_flank_side = -_flank_side # that side is walled off or a drop: take the other one
		heading = _steer(heading)
	return heading * t.flank_speed * minf(wanted.length(), 1.0)

func _player_facing(fallback: Vector3) -> Vector3:
	if _player != null and "motor" in _player:
		var motor: Variant = _player.get("motor")
		if motor is Object and (motor as Object).get("facing") is Vector3:
			var facing: Vector3 = (motor as Object).get("facing")
			facing.y = 0.0
			if facing.length_squared() > 0.0001:
				return facing.normalized()
	return fallback

func _close(delta: float, dir: Vector3, dist: float) -> Vector3:
	var t := _t()
	_close_time += delta
	var target: Variant = _player_position()
	if dist <= t.lunge_start_range and _sight_clear(target as Vector3) \
			and _walk_length(dir, dist - t.lunge_reach) >= dist - t.lunge_reach - 0.01 and _on_screen():
		_begin_windup()
		return Vector3.ZERO
	if _close_time > t.close_timeout:
		_end_attack()
		state = State.CIRCLE
		return Vector3.ZERO
	return _steer(dir) * t.approach_speed

func _begin_windup() -> void:
	state = State.WINDUP
	_timer = 0.0
	_locked = false
	_windup_len = tuning.windup_seconds
	last_windup_seconds = _windup_len
	last_was_punish = false
	last_was_string = false
	attacks_started += 1
	_update_telegraph(0.0)
	attack_telegraphed.emit(self, _windup_len)

func _lock_heading(dir: Vector3) -> void:
	_locked = true
	if dir.length_squared() > 0.0001:
		rotation.y = atan2(-dir.x, -dir.z)
	_lunge_dir = -global_transform.basis.z
	_lunge_left = _walk_length(_lunge_dir, _t().lunge_distance)

func _begin_lunge() -> void:
	state = State.ACTIVE
	_timer = 0.0
	_lunge_hit_done = false
	_lunge_left = _walk_length(_lunge_dir, _t().lunge_distance)
	last_attack_result = "miss"
	if telegraph != null and telegraph.has_method("set_strike"):
		telegraph.set_strike()

func _tick_lunge(delta: float, target: Variant) -> Vector3:
	var step := minf(_t().lunge_speed * delta, _lunge_left)
	if target != null and not _lunge_hit_done and _lunge_reaches(target as Vector3, step):
		_lunge_hit_done = true
		_strike(target, 0.0)
		if state != State.ACTIVE:
			return Vector3.ZERO # a perfect guard staggered us on the spot
	_lunge_left -= step
	if _lunge_left <= 0.001:
		_lunge_left = maxf(_lunge_left, 0.0)
		_timer += delta
		if _timer >= tuning.active_seconds:
			state = State.RECOVERY
			_timer = 0.0
			if telegraph != null:
				telegraph.visible = false
	return _lunge_dir * (step / maxf(delta, 0.0001))

## Does this tick's stretch of the blade path reach the player? A dodge through the edge of the lane still counts as one.
func _lunge_reaches(target: Vector3, step: float) -> bool:
	var slack := tuning.dodge_through_slack if _player_dodging_through() else 0.0
	return _in_path(target, step, _t().lunge_half_width + slack)

## Is the target inside the blade's sweep over the next `travel` metres of the locked heading?
func _in_path(target: Vector3, travel: float, half_width: float) -> bool:
	var t := _t()
	var offset := _flat_strike_offset(target)
	var ahead := _lunge_dir.dot(offset)
	if absf(target.y - global_position.y) > t.strike_height or ahead < -0.1 or ahead > travel + t.lunge_reach:
		return false
	return (offset - _lunge_dir * ahead).length() <= half_width and _sight_clear(target)

## One blow per lunge; the lane test above already decided it reaches.
func _strike(_target: Variant, _dist: float) -> void:
	if _player == null or not _player.has_method("receive_enemy_attack"):
		return
	var result := String(_player.receive_enemy_attack({"damage": tuning.attack_damage, "attacker_position": global_position, "attacker_id": stable_id, "attack": "assassin_lunge"}))
	last_attack_result = result
	if result == "hit":
		attacks_landed += 1
	elif result == "perfect_guard":
		stagger(tuning.perfect_guard_stagger)
