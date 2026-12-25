class_name AshLancer
extends AshGrunt
## Spear skirmisher: holds a longer distance than the grunt, plants and makes one long, narrow, straight thrust along a
## heading locked before the strike. Backing away stays in the lane; a sidestep leaves it; hugging the body is inside
## the spear head. Crowded, it back-pedals one short burst and then has to stand. One director token from the close-in
## until the recovery ends. The body never travels with the attack. No randomness.
##
## The drawn lane, the hit test, strike_contains and get_threat all go through _in_lane / _lane_far.

const Lane := preload("res://game/enemy/lancer/lancer_lane.gd")
const Player := preload("res://game/player/player.gd")
## The answer-now warning for a player beyond True Issen reach (the lane goes to Mode.WARN with it).
const WARN_COLOR := Color(1.0, 0.08, 0.12)
const WARN_OUTLINE := Color(1.0, 1.0, 1.0)
const WARN_TINT := 0.9
const CHEST := 0.82
const STEER_PROBE := 0.7
const PROBE_STEP := 0.25
## Headings tried (degrees off the wanted one) when the way is blocked.
const STEER_ANGLES: Array[float] = [0.0, 40.0, -40.0, 80.0, -80.0, 120.0, -120.0]

## Inherited puppet scenes replace the base script before entering the tree.
## Construct the five warning strips only for the final, live script.
@onready var lane: Lane = Lane.new()
var _locked := false
var _lane_dir := Vector3.FORWARD
var _hit_done := false
var _retreat_left := 0.0
var _retreat_rest := 0.0
## Whether the player was in True Issen reach when this attack's cue started: -1 until then.
var _cue_in_reach := -1
## Set by whoever spawns this body to teach the attack: until one thrust has left, a light hit damages but does not stop
## the windup. Heavy, launch, stagger, grapple and Issen still do. Off by default; reset_for_reuse() clears it.
var first_attack_forced := false

func _init() -> void:
	tuning = preload("res://game/enemy/lancer/lancer_tuning.tres")
	_windup_len = tuning.windup_seconds
	last_windup_seconds = tuning.windup_seconds

func _ready() -> void:
	super._ready()
	lane.name = "Lane"
	add_child(lane)
	receiver.max_health = _t().max_health
	receiver.reset_health()

func _t() -> AshLancerTuning:
	return tuning as AshLancerTuning

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	first_attack_forced = false
	_clear_attack()
	_retreat_rest = 0.0
	_strafe_sign = 1.0

func _clear_attack() -> void:
	_locked = false
	_lane_dir = Vector3.FORWARD
	_hit_done = false
	_retreat_left = 0.0
	_cue_in_reach = -1
	if is_instance_valid(lane):  # pooled actors can reset before first tree entry
		lane.visible = false

## Every interruption (hit, stagger, launch, grapple, death, park, timeout) comes through here and frees the token.
func _end_attack() -> void:
	super._end_attack()
	_clear_attack()

# ---- public contracts -------------------------------------------------------

func is_retreating() -> bool:
	return _retreat_left > 0.0

func get_state_label() -> String:
	if state == State.CIRCLE and is_retreating():
		return "retreat"
	return String(State.keys()[state]).to_lower()

func _attack_tag() -> String:
	return "lunge" # the animator's thrust clip

func _in_armor() -> bool:
	return state == State.WINDUP and first_attack_forced

## A threat only while the lane covers the player and the one blow is still to come.
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	if not (state == State.WINDUP or (state == State.ACTIVE and not _hit_done)):
		return out
	var target: Variant = _player_position()
	if target == null or not _in_lane(target as Vector3):
		return out
	var secs := maxf(_windup_len - _timer, 0.0) if state == State.WINDUP else 0.0
	out["threatening"] = true
	out["seconds_to_strike"] = secs
	out["in_cue"] = secs <= tuning.cue_seconds
	return out

func strike_contains(target_position: Vector3) -> bool:
	return _in_lane(target_position)

## The cream flash promises True Issen: only for a player the lane covers and the sword can answer from.
func _cue_lit() -> bool:
	return bool(get_threat()["in_cue"]) and _judge_reach() == 1

## The other half of the same window: covered by the lane, but too far off to True Issen.
func _warn_lit() -> bool:
	return bool(get_threat()["in_cue"]) and _judge_reach() == 0

## Judged once, on the first tick of the cue, so the look never changes halfway. The reach is the held weapon's.
func _judge_reach() -> int:
	if _cue_in_reach < 0:
		var target: Variant = _player_position()
		if target == null:
			return -1
		var weapon: WeaponDef = _player.active_weapon() if _player.has_method("active_weapon") else null
		var reach: float = weapon.issen_range_m if weapon != null else Player.ISSEN_RANGE
		_cue_in_reach = 1 if _flat_strike_offset(target as Vector3).length() <= reach else 0
	return _cue_in_reach

## Where the arena tests the screen (Endless), no thrust starts off it. Invalid in the Campaign and ENTER LAB.
func _on_screen() -> bool:
	if has_meta(&"veyr_ground") or _director == null or not _director.ranged_view.is_valid():
		return true
	return bool(_director.ranged_view.call(global_position + Vector3.UP * CHEST))

# ---- presentation -----------------------------------------------------------

func _update_telegraph(progress: float) -> void:
	super._update_telegraph(progress)
	var mark := telegraph.get_child(0) as Label3D if telegraph != null and telegraph.get_child_count() > 0 else null
	if mark != null and state == State.WINDUP and _warn_lit():
		mark.modulate = WARN_COLOR
		mark.outline_modulate = WARN_OUTLINE
		mark.scale *= 1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.04)

func _apply_visuals() -> void:
	if state != State.WINDUP or _look.mats.is_empty() or not _warn_lit():
		super._apply_visuals()
		return
	_look.apply(WARN_COLOR, WARN_TINT, WARN_COLOR, AshEnemyBodyPresenter.CUE_GLOW_ENERGY, status, false, false)

# ---- the lane ---------------------------------------------------------------

func _heading() -> Vector3:
	return _lane_dir if _locked else -global_transform.basis.z

## Where the lane ends: its reach, or the first wall in front of the spear.
func _lane_far() -> float:
	var reach := _t().lane_reach
	var from := global_position + Vector3.UP * CHEST
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + _heading() * reach, 1))
	return reach if hit.is_empty() else from.distance_to(hit.position as Vector3)

## `slack` widens and lengthens the lane (used only to report a dodged thrust).
func _in_lane(target: Vector3, slack: float = 0.0) -> bool:
	var t := _t()
	if absf(target.y - global_position.y) > t.strike_height:
		return false
	var heading := _heading()
	var offset := _flat_strike_offset(target)
	var ahead := heading.dot(offset)
	if ahead < t.lane_near or (offset - heading * ahead).length() > t.lane_half_width + slack:
		return false
	var far := _lane_far()
	if ahead > far + (slack if far >= t.lane_reach else 0.0):
		return false
	return _sight_clear(target)

func _sight_clear(target: Vector3) -> bool:
	var from := global_position + Vector3.UP * CHEST
	var to := Vector3(target.x, from.y, target.z)
	return from.is_equal_approx(to) or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()

func _show_lane(progress: float, mode: Lane.Mode) -> void:
	var t := _t()
	lane.show_lane(t.lane_near, _lane_far(), t.lane_half_width, progress, mode)

# ---- walkable ground --------------------------------------------------------

## How far a straight move along `dir` stays on walkable ground, clear of walls, up to `distance` (the assassin's probe).
func _walk_length(dir: Vector3, distance: float) -> float:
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
	if dir.length_squared() < 0.0001:
		return Vector3.ZERO
	for angle: float in STEER_ANGLES:
		var candidate := dir.rotated(Vector3.UP, deg_to_rad(angle * _strafe_sign))
		if _walk_length(candidate, STEER_PROBE) >= STEER_PROBE - 0.001:
			return candidate
	return Vector3.ZERO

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
			_face(dir, delta)
			if practice_dummy or target == null or player_dead:
				_end_attack()
				state = State.CIRCLE
			else:
				move = _locomotion(delta, dir, dist) * speed_mult
		State.WINDUP:
			# Dashed off screen: drop the thrust and the turn, but never once the cue has lit.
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
			var mode := Lane.Mode.LOCKED if _locked else Lane.Mode.TRACKING
			_show_lane(_timer / _windup_len, Lane.Mode.WARN if _warn_lit() else mode)
			if _timer >= _windup_len:
				_begin_thrust(target)
		State.ACTIVE:
			_timer += delta
			_tick_thrust(target)
			if state == State.ACTIVE and _timer >= tuning.active_seconds:
				state = State.RECOVERY
				_timer = 0.0
				telegraph.visible = false
				lane.visible = false
		State.RECOVERY:
			_timer += delta
			if _timer >= tuning.recovery_seconds:
				_end_attack()
				state = State.CIRCLE
		State.HITSTUN, State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.CIRCLE
	if state == State.HITSTUN:
		move += _knock_velocity
		_knock_velocity = _knock_velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	if _yank_time > 0.0:
		move += _yank_step(delta)
	elif not practice_dummy and state != State.WINDUP and state != State.ACTIVE:
		move += _separation() # never while committed: the lane the player read must not drift
	_move_clamped(move * delta)
	_apply_visuals()

func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	var t := _t()
	if state == State.CLOSE:
		return _close(delta, dir, dist)
	if is_retreating():
		_retreat_left -= delta
		var away := _steer(-dir)
		if _retreat_left <= 0.0 or dist >= t.hold_range or away.is_zero_approx():
			_retreat_left = 0.0
			_retreat_rest = t.retreat_rest_seconds
		return away * t.retreat_speed
	_retreat_rest = maxf(_retreat_rest - delta, 0.0)
	if dist < t.crowd_range:
		state = State.CIRCLE
		if _retreat_rest <= 0.0:
			_retreat_left = t.retreat_seconds
		return Vector3.ZERO # winded: it can only stand there
	if state == State.APPROACH:
		if dist <= t.hold_range + 0.3:
			state = State.CIRCLE
		return _steer(dir) * t.approach_speed
	if dist > t.hold_range + 1.5:
		state = State.APPROACH
		return Vector3.ZERO
	if not _on_screen():
		return _steer(dir) * t.approach_speed # it may not attack from here, so it walks into view
	if _director == null or _director.request_token(self):
		_has_token = _director != null
		state = State.CLOSE
		_close_time = 0.0
		return Vector3.ZERO
	var wanted := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
	if absf(dist - t.hold_range) > 0.3:
		wanted += dir * signf(dist - t.hold_range)
	var heading := wanted.normalized()
	if _walk_length(heading, STEER_PROBE) < STEER_PROBE - 0.001:
		_strafe_sign = -_strafe_sign # that side is walled off or a drop: take the other one
		heading = _steer(heading)
	return heading * t.circle_speed

func _close(delta: float, dir: Vector3, dist: float) -> Vector3:
	var t := _t()
	_close_time += delta
	if dist < t.crowd_range or _close_time > t.close_timeout:
		_end_attack()
		state = State.CIRCLE
		return Vector3.ZERO
	var target := _player_position() as Vector3
	if dist <= t.thrust_start_range and absf(target.y - global_position.y) <= t.strike_height and _sight_clear(target) \
			and _on_screen():
		_begin_windup(dir)
		return Vector3.ZERO
	return _steer(dir) * t.approach_speed

func _begin_windup(dir: Vector3) -> void:
	state = State.WINDUP
	_timer = 0.0
	_locked = false
	_windup_len = tuning.windup_seconds
	last_windup_seconds = _windup_len
	last_was_punish = false
	last_was_string = false
	attacks_started += 1
	if dir.length_squared() > 0.0001:
		rotation.y = atan2(-dir.x, -dir.z)
	_update_telegraph(0.0)
	_show_lane(0.0, Lane.Mode.TRACKING)
	attack_telegraphed.emit(self, _windup_len)

func _lock_heading(dir: Vector3) -> void:
	if dir.length_squared() > 0.0001:
		rotation.y = atan2(-dir.x, -dir.z)
	_lane_dir = -global_transform.basis.z
	_locked = true

func _begin_thrust(target: Variant) -> void:
	state = State.ACTIVE
	_timer = 0.0
	_hit_done = false
	first_attack_forced = false
	last_attack_result = "miss"
	telegraph.set_strike()
	_show_lane(1.0, Lane.Mode.STRIKE)
	_tick_thrust(target)

## One blow per thrust: the first active tick on which the lane holds the player. A dodge that only just clears the
## lane still counts as a dodged strike.
func _tick_thrust(target: Variant) -> void:
	if _hit_done or target == null or _player == null or not _player.has_method("receive_enemy_attack"):
		return
	if not _in_lane(target as Vector3, tuning.dodge_through_slack if _player_dodging_through() else 0.0):
		return
	_hit_done = true
	var result := String(_player.receive_enemy_attack({"damage": tuning.attack_damage, "attacker_position": global_position, "attacker_id": stable_id, "attack": "lancer_thrust"}))
	last_attack_result = result
	if result == "hit":
		attacks_landed += 1
	elif result == "perfect_guard":
		stagger(tuning.perfect_guard_stagger)
