class_name AshChainbearer
extends AshGrunt
## Chain skeleton (Garden kind "R"): holds off at mid range, plants and sweeps one low fan with its chain. Stepping
## inside the fan, jumping, dodging and guarding answer it; a step back or aside does not. Crowded, it back-pedals one
## short burst and then has to stand. One director token from the close-in until the recovery ends. No randomness.
##
## The first sweep of each life is the lesson (tuning.first_sweep_forced): it starts even against a player who has
## crowded in, and a light hit does not stop it. Heavy, launch, stagger, grapple and Issen still do, and it stays owed
## until one blow has fallen.
##
## The hit and the sweep's clock are AshGardenLowArc's: it is spawned at the start of the windup, facing
## locked, and this body steps it with its own delta, so hitstop, chill, a still zone and slow motion all reach it.
## Every interruption goes through _end_attack, which removes the arc.

const Chain := preload("res://game/enemy/chainbearer/chainbearer_chain.gd")
const CHEST := 0.82

var _arc: AshGardenLowArc
## Holds the arc: top level, so the fan stays where it was laid however the body is moved or turned.
var _arc_mount: Node3D
var _chain: Chain
var _retreat_left := 0.0
var _retreat_rest := 0.0
## True until the first blow of this life has fallen.
var _lesson_owed := true

func _init() -> void:
	tuning = preload("res://game/enemy/chainbearer/chainbearer_tuning.tres")
	_windup_len = _warn_seconds()
	last_windup_seconds = _windup_len

func _ready() -> void:
	super._ready()
	_arc_mount = Node3D.new()
	_arc_mount.name = "ArcMount"
	_arc_mount.top_level = true
	add_child(_arc_mount)
	_chain = Chain.new()
	_chain.name = "Chain"
	add_child(_chain)
	_chain.setup(self, _look.mats, _look.all_mats)
	receiver.max_health = _t().max_health * AshDifficulty.enemy_hp()
	receiver.reset_health()

## Freed or removed without park() (a retry, a despawn): the fan goes and the token comes back.
func _exit_tree() -> void:
	_end_attack()

func _t() -> AshChainbearerTuning:
	return tuning as AshChainbearerTuning

func _warn_ticks() -> float:
	return AshDifficulty.windup_ticks(_t().arc.warn_ticks)

func _warn_seconds() -> float:
	return _warn_ticks() / AshGardenClock.PER_SECOND

func reset_for_reuse() -> void:
	_end_attack() # before the base forgets the token: a body reset without park() must still hand it back
	super.reset_for_reuse()
	_retreat_rest = 0.0
	_lesson_owed = true
	_windup_len = _warn_seconds()
	last_windup_seconds = _windup_len
	_chain.reset()

func _clear_attack() -> void:
	_cancel_arc()
	_retreat_left = 0.0


func _cancel_arc() -> void:
	if is_instance_valid(_arc):
		_arc.cancel()
	_arc = null

## Every interruption (hit, stagger, launch, grapple, death, park, timeout) comes through here and frees the token.
func _end_attack() -> void:
	super._end_attack()
	_clear_attack()

# ---- public contracts -------------------------------------------------------

## The sweep on the ground, or null. Read only.
func sweep_arc() -> AshGardenLowArc:
	return _arc if is_instance_valid(_arc) and _arc.phase != AshGardenLowArc.Phase.DONE else null

## Logical ticks around the strike of the current sweep: negative before it, positive after.
func ticks_past_strike() -> float:
	if state == State.WINDUP:
		return (_timer - _windup_len) * AshGardenClock.PER_SECOND
	var since := _timer + (tuning.active_seconds if state == State.RECOVERY else 0.0)
	return since * AshGardenClock.PER_SECOND

func is_retreating() -> bool:
	return _retreat_left > 0.0

func get_state_label() -> String:
	if state == State.CIRCLE and is_retreating():
		return "retreat"
	return String(State.keys()[state]).to_lower()

func _attack_tag() -> String:
	return "combo_2" # the animator's horizontal slice

## Only the lesson sweep shrugs off light hits.
func _in_armor() -> bool:
	return state == State.WINDUP and _forced()

func _forced() -> bool:
	return _lesson_owed and _t().first_sweep_forced

## A threat only while the fan covers the player and the one blow is still to come.
func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	var target: Variant = _player_position()
	if state != State.WINDUP or sweep_arc() == null or target == null or not strike_contains(target as Vector3):
		return out
	var scale := status.speed_scale() if status != null else 1.0
	var secs := _arc.seconds_to_strike() / maxf(scale, 0.01) # real seconds: a chill stretches them
	out["threatening"] = true
	out["seconds_to_strike"] = secs
	out["in_cue"] = secs <= tuning.cue_seconds
	return out

## The arc's own shape and jump height. With no sweep down, where one would land along the current heading.
func strike_contains(target_position: Vector3) -> bool:
	var def := _t().arc
	if target_position.y - AshPlayerAerial.STAND_HEIGHT - global_position.y >= def.clear_height_m:
		return false
	var arc := sweep_arc()
	if arc != null:
		return arc.contains(target_position)
	return AshGardenShape.sector_contains(target_position, global_position, -global_transform.basis.z,
		def.inner_radius_m, def.outer_radius_m, def.angle_degrees * 0.5)

func _cue_lit() -> bool:
	return bool(get_threat()["in_cue"])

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
				move = _locomotion(delta, dir, dist) * _walk_scale()
		State.WINDUP:
			_tick_windup(delta)
		State.ACTIVE:
			_timer += delta
			_step_arc(delta)
			if _timer >= tuning.active_seconds:
				state = State.RECOVERY
				_timer = 0.0
				telegraph.visible = false
		State.RECOVERY:
			_timer += delta
			_step_arc(delta)
			if _timer >= AshDifficulty.recovery(tuning.recovery_seconds):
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
		move += _separation() # never while committed: the body stays at the centre of its fan
	_move_clamped(move * delta)
	_apply_visuals()

func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	var t := _t()
	if state == State.CLOSE:
		return _close(delta, dir, dist)
	if is_retreating():
		_retreat_left -= delta
		if _retreat_left <= 0.0 or dist >= t.hold_range:
			_retreat_left = 0.0
			_retreat_rest = t.retreat_rest_seconds
		return -dir * t.retreat_speed
	_retreat_rest = maxf(_retreat_rest - delta, 0.0)
	if dist < t.crowd_range:
		if _forced() and _take_turn():
			return Vector3.ZERO
		state = State.CIRCLE
		if _retreat_rest <= 0.0:
			_retreat_left = t.retreat_seconds
		return Vector3.ZERO # winded: it can only stand there
	if state == State.APPROACH:
		if dist <= t.hold_range + 0.3:
			state = State.CIRCLE
		return dir * t.approach_speed
	if dist > t.hold_range + 1.5:
		state = State.APPROACH
		return Vector3.ZERO
	if _take_turn():
		return Vector3.ZERO
	var wanted := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
	if absf(dist - t.hold_range) > 0.3:
		wanted += dir * signf(dist - t.hold_range)
	return wanted.normalized() * t.circle_speed

## Asks for the attack token and, with it, starts closing in.
func _take_turn() -> bool:
	if _director != null and not _director.request_token(self):
		return false
	_has_token = _director != null
	state = State.CLOSE
	_close_time = 0.0
	return true

func _close(delta: float, dir: Vector3, dist: float) -> Vector3:
	var t := _t()
	_close_time += delta
	if (dist < t.crowd_range and not _forced()) or _close_time > t.close_timeout:
		_end_attack()
		state = State.CIRCLE
		return Vector3.ZERO
	if dist > t.sweep_start_range:
		return dir * t.approach_speed
	if _can_sweep_at(_player_position() as Vector3) and _slot_free([_warn_seconds()]):
		_begin_sweep(dir)
	return Vector3.ZERO

## Never from off screen, through a wall or across levels.
func _can_sweep_at(target: Vector3) -> bool:
	if absf(target.y - AshPlayerAerial.STAND_HEIGHT - global_position.y) > _t().strike_height:
		return false
	var chest := global_position + Vector3.UP * CHEST
	if not _on_screen(chest):
		return false
	var to := Vector3(target.x, chest.y, target.z)
	return chest.is_equal_approx(to) or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chest, to, 1)).is_empty()

func _on_screen(point: Vector3) -> bool:
	if _director != null and _director.ranged_view.is_valid():
		return bool(_director.ranged_view.call(point))
	var camera := get_viewport().get_camera_3d()
	return camera == null or camera.is_position_in_frustum(point)

func _begin_sweep(dir: Vector3) -> void:
	state = State.WINDUP
	_timer = 0.0
	_windup_len = _warn_seconds()
	last_windup_seconds = _windup_len
	last_was_punish = false
	last_was_string = false
	attacks_started += 1
	if dir.length_squared() > 0.0001:
		rotation.y = atan2(-dir.x, -dir.z)
	_arc = AshGardenLowArc.spawn(_arc_mount, _t().arc, global_position, -global_transform.basis.z, _player, self, _warn_ticks())
	_arc.auto_step = false
	_update_telegraph(0.0)
	attack_telegraphed.emit(self, _windup_len)

func _step_arc(delta: float) -> void:
	if is_instance_valid(_arc):
		_arc.step(delta)

func _tick_windup(delta: float) -> void:
	if sweep_arc() == null: # removed from outside: there is no blow left to wind up to
		_end_attack()
		state = State.CIRCLE
		return
	var arc := _arc
	arc.step(delta)
	if _arc != arc or state != State.WINDUP:
		return # the blow's own signals ended this attack (parked, killed, reset): it must not carry on
	_timer = arc.age_ticks / AshGardenClock.PER_SECOND
	if arc.phase == AshGardenLowArc.Phase.WARN:
		_update_telegraph(_timer / _windup_len)
		return
	state = State.ACTIVE
	_timer = 0.0
	_lesson_owed = false
	telegraph.set_strike()
	last_attack_result = arc.outcome
	if arc.outcome == "hit":
		attacks_landed += 1
	elif arc.outcome == "perfect_guard":
		stagger(tuning.perfect_guard_stagger)
