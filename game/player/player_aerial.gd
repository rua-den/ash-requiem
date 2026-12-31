class_name AshPlayerAerial
extends RefCounted
## Player-side aerial combat: launcher start, follow-jump, hang time per air hit, air drift, slam dive and landing
## shockwave. Owned by player.gd (combat_extras only). Actions are CombatActions run by the ActionRunner; this
## class only decides when to start them and feeds gravity/velocity hooks to the motor. Sim-tick based.

const BUFFER_TICKS := 10
## A launcher pressed during a Heavy waits this long (from the press) for the Heavy to open.
const LAUNCHER_HOLD_TICKS := 60
const TICKS_PER_SECOND := 60
## Motor origin height when standing on the ground (capsule centre).
const STAND_HEIGHT := 0.9

var tuning: AshAerialTuning
var jump_tuning: AshJumpTuning
var airborne := false
var slam_active := false
var hang_ticks := 0
var air_hits := 0
var slams := 0
var follow_jumps := 0
var launchers := 0
var jumps := 0
## True from a dedicated jump until landing (presentation reads it; the air chain works the same either way).
var jumping := false
var last_slam_events: Array[Dictionary] = []
## Committed dive of the air Heavy: unit planar direction (latched on the first active tick) and pitch below horizontal.
var dive_direction := Vector3.ZERO
var dive_pitch_degrees := 0.0
var dive_landing_position := Vector3.ZERO
var dives := 0
var _dive_latched_instance := -1
var _p: Object
var _launcher_press_tick := -1000
var _launcher_first_tick := -1000
var _slam_press_tick := -1000
var _launcher_runner: ActionRunner
var _launcher_instance := -1
var _launcher_last_running_tick := -1000
var _launcher_hit_tick := -1000
var _launcher_jump_queued := false
var _floor_y := 0.0
var _marker: AshGroundMarker
var _jump_press_tick := -1000
var _jump_used := false
var _jump_rising := false
var _last_ground_tick := -1000
var _last_vy := 0.0

func _init(player: Object, p_tuning: AshAerialTuning = null, p_jump_tuning: AshJumpTuning = null) -> void:
	_p = player
	jump_tuning = p_jump_tuning if p_jump_tuning != null else AshJumpTuning.shared()
	tuning = p_tuning if p_tuning != null else SkillRuntime.aerial_tuning(AshAerialTuning.shared())

## Height of the player above standing height (0 on the ground).
func height() -> float:
	return maxf(_p.motor.global_position.y - _floor_y - STAND_HEIGHT, 0.0)

func snapshot() -> Dictionary:
	return {"airborne": airborne, "height": height(), "slam_active": slam_active, "hang_ticks": hang_ticks, "air_hits": air_hits, "air_budget": _budget(), "jumping": jumping, "vertical_velocity": _p.motor.velocity.y}

func _budget() -> int:
	var runner: ActionRunner = _p.action_runner
	return runner.air_action_budget if runner != null else -1

## Slot switching keeps each existing budget. Gravity must remember spend in either slot.
func _neutral_budget_unspent() -> bool:
	var full_budget: int = tuning.player_max_air_actions
	if _budget() != full_budget:
		return false
	for slot: Variant in _p._slots:
		if slot != null and ((slot as Dictionary).runner as ActionRunner).air_action_budget != full_budget:
			return false
	return true

## Resets the per-tick motor hooks; the slam dive and hang gravity are re-derived from current state.
func pre_tick() -> void:
	var motor: AshPlayerMotor = _p.motor
	motor.air_drift = Vector3.ZERO
	motor.vertical_override = NAN
	motor.gravity_scale = 1.0
	_apply_jump_release(motor)
	if hang_ticks > 0:
		hang_ticks -= 1
		motor.gravity_scale = tuning.player_hang_gravity_scale
	elif jumping and motor.velocity.y < 0.0 and not slam_active and air_hits == 0:
		# Once an air action has spent budget, return to combat gravity even after recovery.
		# Walk-offs and launcher follow-jumps never set jumping; a Slam owns its own dive.
		var runner: ActionRunner = _p.action_runner
		if runner != null and runner.current_action == null and _neutral_budget_unspent():
			motor.gravity_scale = jump_tuning.neutral_descent_gravity_scale
	_apply_slam_override()

## Variable height: releasing jump while still rising fast cuts the rise once.
func _apply_jump_release(motor: AshPlayerMotor) -> void:
	if not _jump_rising:
		return
	var cut := jump_tuning.release_cut_velocity_mps
	if motor.velocity.y <= cut or air_hits > 0 or slam_active:
		_jump_rising = false
	elif not _p.collector.get_held(&"jump"):
		motor.velocity.y = cut
		_jump_rising = false

## The slam button and the air Heavy (a CombatAction with dive_pitch_degrees) share the committed-dive machinery.
func _is_dive_action(action: CombatAction) -> bool:
	return action != null and (action.action_id == AshAerialMoveset.SLAM or action.dive_pitch_degrees > 0.0)

func _apply_slam_override() -> void:
	if not slam_active:
		return
	var runner: ActionRunner = _p.action_runner
	if runner == null or not _is_dive_action(runner.current_action):
		slam_active = false
		return
	var motor: AshPlayerMotor = _p.motor
	var action := runner.current_action
	var phase := String(runner.snapshot().get("phase", "neutral"))
	if phase == "startup":
		motor.vertical_override = 0.0
	elif phase == "active":
		if action.dive_pitch_degrees <= 0.0:
			motor.vertical_override = -tuning.slam_speed_mps
			return
		if _dive_latched_instance != runner.instance_id:
			_latch_dive(action, runner.instance_id)
		var pitch := deg_to_rad(dive_pitch_degrees)
		var planar := dive_direction * tuning.dive_speed_mps * cos(pitch)
		motor.vertical_override = -tuning.dive_speed_mps * sin(pitch)
		if dive_pitch_degrees < 89.5:
			motor.velocity.x = planar.x
			motor.velocity.z = planar.z
			motor.air_drift = planar
	else:
		slam_active = false

## Latches the dive line once per instance: toward the locked target when there is one, else where the player faces.
func _latch_dive(action: CombatAction, instance: int) -> void:
	var motor: AshPlayerMotor = _p.motor
	_dive_latched_instance = instance
	dive_pitch_degrees = action.dive_pitch_degrees
	var aim: Vector3 = _p._horizontal_facing(motor.facing)
	var target: Node3D = _p._targeting.locked_candidate() if _p._targeting != null else null
	if target != null and is_instance_valid(target):
		var to_target: Vector3 = target.global_position - motor.global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.01:
			aim = to_target.normalized()
	dive_direction = aim
	motor.facing = aim
	var drop := height()
	dive_landing_position = motor.global_position + dive_direction * (drop / tan(deg_to_rad(dive_pitch_degrees))) if dive_pitch_degrees < 89.5 else motor.global_position
	dive_landing_position.y = _floor_y + STAND_HEIGHT
	dives += 1
	_p.aerial_event.emit(&"dive_start", {"pitch": dive_pitch_degrees, "direction": dive_direction, "landing": dive_landing_position})

func _pull_presses(tick: int) -> bool:
	var collector: Node = _p.collector
	var latest := int(collector.get("collector_tick"))
	while not collector.consume_edge(&"launcher", "pressed", latest - 8, latest).is_empty():
		_launcher_press_tick = tick
		_launcher_first_tick = tick
	while not collector.consume_edge(&"slam", "pressed", latest - 8, latest).is_empty():
		_slam_press_tick = tick
	var fresh_jump := false
	while true:
		var edge: Dictionary = collector.consume_edge(&"jump", "pressed", latest - 8, latest)
		if edge.is_empty():
			break
		_jump_press_tick = tick
		fresh_jump = fresh_jump or latest - int(edge["tick"]) <= 1
	return fresh_jump

## Returns the motion request when aerial logic owns this tick (launcher start, follow-jump, anything airborne),
## or null to let the ground logic (guard / action steering) run.
func decide(dir: Vector3) -> Variant:
	var runner: ActionRunner = _p.action_runner
	if runner == null:
		return null
	var tick: int = _p.physics_tick
	var fresh_jump := _pull_presses(tick)
	var motor: AshPlayerMotor = _p.motor
	if motor.is_on_floor():
		_floor_y = motor.global_position.y - STAND_HEIGHT if PlaytestSession.is_campaign() else 0.0
		_slam_press_tick = -1000
		_last_ground_tick = tick
		_jump_used = false
		return _decide_grounded(runner, tick, dir, fresh_jump)
	_launcher_press_tick = -1000
	_clear_launcher_follow()
	return _decide_airborne(runner, tick, dir)

func _decide_grounded(runner: ActionRunner, tick: int, dir: Vector3, fresh_jump: bool) -> Variant:
	var fresh_press := tick - _launcher_press_tick <= BUFFER_TICKS
	var same_launcher := runner == _launcher_runner and runner.instance_id == _launcher_instance
	if same_launcher and runner.current_action_id == AshAerialMoveset.LAUNCHER:
		_launcher_last_running_tick = tick
		# Latch a tap for this launcher only, so startup + local hitstop cannot eat a follow input.
		var guard_held: bool = _p.collector.get_held(&"guard")
		if guard_held:
			_jump_press_tick = -1000
			_launcher_jump_queued = false
		elif tick - _jump_press_tick <= jump_tuning.buffer_ticks:
			_launcher_jump_queued = true
		if _p._hit_instance_id == runner.instance_id and not _hitstop_held():
			var window := int(round(tuning.follow_jump_window_seconds * TICKS_PER_SECOND))
			var in_hit_window := tick - _launcher_hit_tick <= window
			# Preserve the held/repeated Launcher route and its authored hit window.
			if in_hit_window and (fresh_press or _p.collector.get_held(&"launcher")):
				return _follow_jump()
			var hitbox: MeleeHitbox = _p.melee_hitbox
			if _launcher_jump_queued and not guard_held and hitbox != null and hitbox.confirms_lift(runner.instance_id, true):
				# No input gap between the older hit window and natural completion.
				if in_hit_window or runner.snapshot().get("phase") in ["recovery", "terminal"]:
					return _follow_jump()
		return null
	_launcher_jump_queued = false
	# The runner ticks after the input decision. The last tick observed running is
	# the completion tick when this same instance reaches natural neutral.
	var grace: bool = same_launcher and runner.current_action == null \
		and runner.last_decision.get("decision") == "natural_end" \
		and tick - _launcher_last_running_tick <= tuning.follow_jump_grace_ticks
	if not grace:
		_clear_launcher_follow()
	if _jump_wanted(tick):
		if fresh_jump and grace:
			var hitbox: MeleeHitbox = _p.melee_hitbox
			if hitbox != null and hitbox.confirms_lift(_launcher_instance, true):
				return _follow_jump()
		_clear_launcher_follow()
		_start_jump(dir)
		return {}
	if not fresh_press or not runner.has_action(AshAerialMoveset.LAUNCHER):
		return null
	var heavy := runner.current_action != null and WeaponDef.swing_role(runner.current_action) == &"heavy"
	# A Heavy opens to the launcher with its authored follow-up window, hit or whiff.
	if not _p._can_interrupt_action() and not (heavy and runner.in_follow_window()):
		if heavy and tick - _launcher_first_tick < LAUNCHER_HOLD_TICKS and not _p.collector.get_held(&"guard"):
			_launcher_press_tick = tick
		return null
	if _p._charge_frozen or _p.absorbing:
		return null
	_launcher_press_tick = -1000
	_p._guarding = false
	_p._runner_reset("launcher")
	runner.force_start(AshAerialMoveset.LAUNCHER)
	_launcher_runner = runner
	_launcher_instance = runner.instance_id
	_launcher_last_running_tick = tick
	_launcher_hit_tick = -1000
	_p._hit_instance_id = -1
	launchers += 1
	_p.aerial_event.emit(&"launcher", {"instance": _launcher_instance})
	return _p._action_request(dir)

func clear_launcher_press() -> void:
	_launcher_press_tick = -1000

## Buffered jump press that may fire now: one jump per air time, never from startup/active frames, guard or absorb.
func _jump_wanted(tick: int) -> bool:
	if _jump_used or tick - _jump_press_tick > jump_tuning.buffer_ticks:
		return false
	if _p._charge_frozen or _p.absorbing or _p._guarding or _p.collector.get_held(&"guard") or slam_active:
		return false
	return _p._can_interrupt_action() and not _hitstop_held()

func _start_jump(dir: Vector3) -> void:
	var motor: AshPlayerMotor = _p.motor
	_jump_press_tick = -1000
	_jump_used = true
	_jump_rising = true
	jumping = true
	jumps += 1
	_p._runner_reset("jump")
	motor.launch(jump_tuning.jump_velocity_mps)
	motor.air_drift = dir * tuning.air_move_speed_mps
	_p.aerial_event.emit(&"jump", {"coyote": not motor.is_on_floor()})

func _clear_launcher_follow() -> void:
	_launcher_runner = null
	_launcher_instance = -1
	_launcher_last_running_tick = -1000
	_launcher_hit_tick = -1000
	_launcher_jump_queued = false

func _follow_jump() -> Dictionary:
	_clear_launcher_follow()
	_jump_press_tick = -1000
	_p._runner_reset("follow_jump")
	_p.motor.launch(tuning.follow_jump_velocity_mps)
	follow_jumps += 1
	_p.aerial_event.emit(&"follow_jump", {})
	return {}

func _decide_airborne(runner: ActionRunner, tick: int, dir: Vector3) -> Variant:
	var motor: AshPlayerMotor = _p.motor
	if not slam_active and tick - _last_ground_tick <= jump_tuning.coyote_ticks and motor.velocity.y <= 0.01 and _jump_wanted(tick):
		_start_jump(dir)
	if not slam_active and _is_dive_action(runner.current_action) and runner.current_action.dive_pitch_degrees > 0.0:
		# The air Heavy runs through the normal action path; take over the motion from its first tick.
		slam_active = true
		hang_ticks = 0
		motor.gravity_scale = 1.0
		_p.aerial_event.emit(&"slam_start", {"height": height(), "dive": true})
	if slam_active:
		_apply_slam_override()
	elif tick - _slam_press_tick <= BUFFER_TICKS and _can_slam(runner):
		_slam_press_tick = -1000
		_p._runner_reset("slam")
		runner.force_start(AshAerialMoveset.SLAM)
		slam_active = true
		hang_ticks = 0
		motor.gravity_scale = 1.0
		_apply_slam_override()
		_p.aerial_event.emit(&"slam_start", {"height": height()})
	if not slam_active:
		var committed: bool = runner.current_action != null and String(runner.snapshot().get("phase", "neutral")) in ["startup", "active"]
		motor.air_drift = dir * tuning.air_move_speed_mps * (0.3 if committed else 1.0)
		if not committed:
			motor.steer_facing_in_air(dir, 1.0 / float(Engine.physics_ticks_per_second))
	return {}

## Slam is a deliberate commit: allowed from neutral air or from any air action's recovery.
func _can_slam(runner: ActionRunner) -> bool:
	if not runner.has_action(AshAerialMoveset.SLAM) or height() < tuning.slam_min_height_m:
		return false
	if runner.current_action == null:
		return true
	return String(runner.snapshot().get("phase", "neutral")) in ["recovery", "terminal"]

func _hitstop_held() -> bool:
	var hitbox: MeleeHitbox = _p.melee_hitbox
	return hitbox != null and hitbox.is_feedback_held()

## Runs right after the motor step: takeoff / landing transitions, slam shockwave, ground marker.
func after_motor_step() -> void:
	var motor: AshPlayerMotor = _p.motor
	var grounded := motor.is_on_floor()
	if not grounded and not airborne:
		_takeoff()
	elif grounded and airborne:
		_land()
	if airborne:
		if _marker == null:
			_marker = AshGroundMarker.attach(_p as Node3D, tuning)
		# A diagonal dive marks where it will land (ahead), not the ground under the player.
		var mark_at := dive_landing_position if slam_active and dive_pitch_degrees > 0.0 and dive_pitch_degrees < 89.5 and _dive_latched_instance >= 0 else motor.global_position
		_marker.show_at(mark_at, height(), _floor_y)
	_last_vy = motor.velocity.y

func _takeoff() -> void:
	airborne = true
	air_hits = 0
	hang_ticks = 0
	_set_budget(tuning.player_max_air_actions)

func _land() -> void:
	var motor: AshPlayerMotor = _p.motor
	var runner: ActionRunner = _p.action_runner
	if slam_active and runner != null and _is_dive_action(runner.current_action):
		_slam_shockwave(runner)
	slam_active = false
	airborne = false
	jumping = false
	_jump_rising = false
	air_hits = 0
	hang_ticks = 0
	motor.gravity_scale = 1.0
	motor.vertical_override = NAN
	_set_budget(-1)
	if _marker != null:
		_marker.hide_marker()
	_p.landed.emit(maxf(-_last_vy, 0.0))

func _slam_shockwave(runner: ActionRunner) -> void:
	var motor: AshPlayerMotor = _p.motor
	var action := runner.current_action
	var hitbox: MeleeHitbox = _p.melee_hitbox
	var space := motor.get_world_3d().direct_space_state if motor.get_world_3d() != null else null
	var events: Array[Dictionary] = []
	if hitbox != null:
		var already: Dictionary = hitbox.accepted_receiver_ids if action != null and action.dive_pitch_degrees > 0.0 else {}
		events = AshSlamShockwave.burst(space, motor.global_position, _p._scaled(action), hitbox.attacker_receiver_id, hitbox.attacker_team, runner.instance_id, already)
	last_slam_events = events
	slams += 1
	if not events.is_empty():
		_p._hit_instance_id = runner.instance_id
		_p._after_hit_events(action, runner.snapshot(), events)
	runner.skip_to_recovery()
	_p.aerial_event.emit(&"slam_land", {"hits": events.size(), "position": motor.global_position, "pitch": action.dive_pitch_degrees if action != null else 90.0})

func _set_budget(value: int) -> void:
	if _p.action_runner != null:
		(_p.action_runner as ActionRunner).air_action_budget = value
	for slot in _p._slots:
		if slot != null:
			((slot as Dictionary).runner as ActionRunner).air_action_budget = value

## Called with this tick's hit events of the running action.
func on_hit_events(action: CombatAction, events: Array[Dictionary]) -> void:
	if action == null or events.is_empty():
		return
	if action.tags.has(&"launcher"):
		_launcher_hit_tick = _p.physics_tick
	if not airborne or slam_active:
		return
	air_hits += 1
	var scale := pow(tuning.player_hang_decay, float(air_hits - 1))
	var hang := tuning.player_hang_seconds * scale
	if hang < 0.1:
		return
	hang_ticks = int(round(hang * TICKS_PER_SECOND))
	var motor: AshPlayerMotor = _p.motor
	motor.velocity.y = maxf(motor.velocity.y, tuning.player_hit_pop_mps * scale)

## Taking a hit / reset: drop slam and hang (gravity takes over).
func reset_air_state() -> void:
	slam_active = false
	_dive_latched_instance = -1
	hang_ticks = 0
	air_hits = 0
	_launcher_press_tick = -1000
	_slam_press_tick = -1000
	_jump_press_tick = -1000
	_clear_launcher_follow()
	jumping = false
	_jump_rising = false
	var motor: AshPlayerMotor = _p.motor
	if motor != null:
		motor.gravity_scale = 1.0
		motor.vertical_override = NAN
