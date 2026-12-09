extends Node3D

signal damaged(result: Dictionary)
signal died

const DODGE_TICKS := 18
const DODGE_INVULN_TICKS := 9
const DODGE_MAX_IN_WINDOW := 2
const DODGE_WINDOW_TICKS := 72
const DODGE_LOCKOUT_TICKS := 48
const DODGE_SPEED := 8.0
const DODGE_COOLDOWN_TICKS := 9
const DASH_WINDOW_TICKS := 9
const PERFECT_GUARD_TICKS := 12
const HITSTUN_TICKS := 15
const POST_HIT_INVULN_TICKS := 24
const INPUT_BUFFER_TICKS := 18
const STARTUP_STEER_FACTOR := 0.3
const GUARD_WALK_FACTOR := 0.35
const RECOVERY_MOVE_CANCEL := 0.8
const KNOCKBACK_SPEED := 4.0
const KNOCKBACK_TICKS := 8
const EDGE_WINDOW_TICKS := 8
const DASH_ACTION_ID := &"dash_attack"

@onready var collector: Node = $PlayerInput
@onready var motor: AshPlayerMotor = $Motor

@export var action_set: Array[CombatAction] = []
@export var action_animation_library: AnimationLibrary
@export var action_opener_id: StringName = &""
@export var action_animation_player_path: NodePath = NodePath("")
@export var target_selector_path: NodePath = NodePath("")
@export var target_candidate_path: NodePath = NodePath("")
@export var target_receiver_path: NodePath = NodePath("")
@export var target_camera_path: NodePath = NodePath("")
@export var max_health := 100.0
## Enables dodge / guard / dash attack / hitstun handling (player_combat.tscn). Labs leave this off.
@export var combat_extras := false
@export var neutral_heavy_id: StringName = &""

var health := 100.0

var action_runner: ActionRunner
@onready var melee_hitbox: MeleeHitbox = get_node_or_null("MeleeHitbox") as MeleeHitbox
var animation_driver: PlayerAnimationDriver
@onready var _guard_shield: Node3D = get_node_or_null("Motor/GuardShield") as Node3D

var physics_tick := 0
var camera_right := Vector3(0.7071068, 0.0, -0.7071068)
var camera_back := Vector3(0.7071068, 0.0, 0.7071068)
var _target_selector: AshTargetSelector
var _target_candidate: Node
var _target_receiver: HitReceiver
var _target_snapshot: Dictionary = {}
var _target_available := false
var _latched_facing_instance := 0
var _target_camera: Node
var _target_candidates: Array = []
var _target_roster_key := ""
var _dead := false
var _dodge_left := 0
var _dodge_age := 0
var _dodge_dir := Vector3.FORWARD
var _dodge_end_tick := -1000
var _dodge_ready_tick := 0
var _guarding := false
var _guard_start_tick := -1000
var _hitstun_left := 0
var _knock_dir := Vector3.ZERO
var _dash_dir := Vector3.FORWARD
var _invuln_left := 0
var _guard_facing := Vector3.ZERO
var _hit_instance_id := -1
var _dodge_starts: Array[int] = []
var _dodge_lockout_until := 0
var _dodge_buffer_tick := -1000
var _dash_lock_until := 0

func _ready() -> void:
	collector.auto_advance = false
	if not action_set.is_empty() or action_animation_library != null or action_opener_id != &"":
		action_runner = ActionRunner.new()
		action_runner.configure(action_set, action_animation_library, action_opener_id)
		action_runner.neutral_heavy_id = neutral_heavy_id
		if combat_extras:
			action_runner.buffer_ticks = INPUT_BUFFER_TICKS
	var animation_player := get_node_or_null(action_animation_player_path) as AnimationPlayer
	if animation_player != null and action_animation_library != null:
		animation_driver = PlayerAnimationDriver.new()
		add_child(animation_driver)
		animation_driver.configure(animation_player, action_animation_library, action_set)
	health = max_health
	_configure_optional_targeting()

func _physics_process(delta: float) -> void:
	physics_tick += 1
	collector.advance_collector_ticks()
	if combat_extras:
		_physics_combat(delta)
		return
	motor.step_motor(delta, physics_tick, collector.get_direction(), camera_right, camera_back)
	_target_available = _step_optional_targeting()
	if action_runner != null:
		var held := melee_hitbox != null and melee_hitbox.is_feedback_held()
		if held:
			melee_hitbox.skip_held_step()
		else:
			var snapshot := action_runner.step(physics_tick, motor.is_on_floor(), collector, _target_available)
			if melee_hitbox != null:
				var action: CombatAction = action_runner.current_action
				melee_hitbox.step_hit(action, snapshot, motor.global_position, _facing_for_instance(action, snapshot))
	if animation_driver != null and (melee_hitbox == null or not melee_hitbox.is_feedback_held()):
		animation_driver.update(action_runner.snapshot() if action_runner != null else {}, horizontal_speed(motor.velocity))

static func horizontal_speed(velocity: Vector3) -> float:
	return Vector2(velocity.x, velocity.z).length()

func reset_player() -> void:
	physics_tick = maxi(physics_tick, motor.last_step_tick)
	collector.reset_input()
	motor.reset_motion()
	if action_runner != null:
		action_runner.reset("player_reset", collector)
	if melee_hitbox != null:
		melee_hitbox.reset()
	if _target_selector != null:
		_target_selector.reset_selection()
	_target_snapshot = {}
	_target_available = false
	_latched_facing_instance = 0
	health = max_health
	_dead = false
	_clear_combat_state()
	if combat_extras and melee_hitbox != null:
		melee_hitbox.reset()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_physics_processing() and has_node("Motor"):
			motor.velocity.x = 0.0
			motor.velocity.z = 0.0
			if action_runner != null:
				action_runner.interrupt("focus_lost", collector)
			if melee_hitbox != null:
				melee_hitbox.reset()
			if _target_selector != null:
				_target_selector.reset_selection()
			_target_snapshot = {}
			_target_available = false
			_latched_facing_instance = 0
			_clear_combat_state()

func _configure_optional_targeting() -> void:
	if target_selector_path.is_empty() or target_candidate_path.is_empty() or target_camera_path.is_empty():
		return
	var selector := get_node_or_null(target_selector_path) as AshTargetSelector
	var candidate := get_node_or_null(target_candidate_path)
	var camera := get_node_or_null(target_camera_path)
	if selector == null or candidate == null or camera == null:
		return
	var receiver := get_node_or_null(target_receiver_path) as HitReceiver if not target_receiver_path.is_empty() else candidate.get_node_or_null("HitReceiver") as HitReceiver
	if receiver == null:
		return
	_target_candidate = candidate
	_target_receiver = receiver
	configure_targeting(selector, camera, [candidate])

## Multi-target setup. Candidates are AshTargetCandidate nodes with a child "HitReceiver".
func configure_targeting(selector: AshTargetSelector, camera: Node, candidates: Array) -> void:
	_target_selector = selector
	_target_camera = camera
	_target_candidates = candidates.duplicate()
	_target_roster_key = ""
	_target_snapshot = {}
	_target_available = false
	_sync_target_roster(true)

func set_target_candidates(candidates: Array) -> void:
	_target_candidates = candidates.duplicate()
	_sync_target_roster(false)

func _valid_candidates() -> Array:
	var result: Array = []
	for candidate in _target_candidates:
		if is_instance_valid(candidate) and candidate is Node:
			result.append(candidate)
	return result

func _sync_target_roster(force: bool) -> void:
	if _target_selector == null or _target_camera == null:
		return
	var valid := _valid_candidates()
	var ids: Array[int] = []
	for candidate in valid:
		ids.append((candidate as Object).get_instance_id())
	ids.sort()
	var key := str(ids)
	if not force and key == _target_roster_key:
		return
	_target_roster_key = key
	_target_selector.configure(motor, _target_camera, valid)

func _find_candidate(stable_id: int) -> Node:
	for candidate in _target_candidates:
		if is_instance_valid(candidate) and candidate is Node and int(candidate.get("stable_id")) == stable_id:
			return candidate
	return null

func _step_optional_targeting() -> bool:
	if _target_selector == null:
		_target_snapshot = {}
		return false
	_target_snapshot = _target_selector.step_selection(physics_tick, motor.facing)
	var selected_id := int(_target_snapshot.get("selected_id", 0))
	if selected_id <= 0:
		return false
	var candidate := _find_candidate(selected_id)
	if candidate == null or not bool(candidate.get("alive")) or not bool(candidate.get("enabled")):
		return false
	var receiver: HitReceiver = _target_receiver if candidate == _target_candidate and is_instance_valid(_target_receiver) else candidate.get_node_or_null("HitReceiver") as HitReceiver
	if not is_instance_valid(receiver) or receiver.receiver_id != selected_id or not receiver.is_alive():
		_target_selector.reset_selection()
		_target_snapshot = {}
		return false
	return true

func _facing_for_instance(action: CombatAction, snapshot: Dictionary) -> Vector3:
	var raw := _horizontal_facing(motor.facing)
	var instance := int(snapshot.get("instance_id", 0))
	if instance <= 0 or instance == _latched_facing_instance:
		return raw
	_latched_facing_instance = instance
	if action == null or not _target_available or action.max_correction_degrees <= 0.0 or not _turn_window_open(action, float(snapshot.get("elapsed_seconds", 0.0))):
		return raw
	var resolved := _target_snapshot.get("resolved_aim", raw) as Vector3
	resolved = _horizontal_facing(resolved)
	var maximum := deg_to_rad(minf(action.max_correction_degrees, 15.0))
	var angle := acos(clampf(raw.dot(resolved), -1.0, 1.0))
	if angle <= maximum:
		return resolved
	var direction := signf(Vector3.UP.dot(raw.cross(resolved)))
	return raw.rotated(Vector3.UP, direction * maximum).normalized() if not is_zero_approx(direction) else raw

func _turn_window_open(action: CombatAction, elapsed: float) -> bool:
	var sampled := Vector2(elapsed, 0.0).x
	for window in action.turn_windows:
		if sampled >= window.x and sampled < window.y:
			return true
	return false

func _horizontal_facing(value: Vector3) -> Vector3:
	var planar := Vector3(value.x, 0.0, value.z)
	return planar.normalized() if planar.is_finite() and planar.length_squared() > 0.000001 else Vector3.FORWARD

# ---------------------------------------------------------------- combat extras

func is_dead() -> bool:
	return _dead

func is_guarding() -> bool:
	return _guarding

func is_dodging() -> bool:
	return _dodge_left > 0

func get_state_label() -> String:
	if _dead:
		return "dead"
	if _hitstun_left > 0:
		return "hitstun"
	if _dodge_left > 0:
		return "dodge"
	if _guarding:
		return "guard"
	if action_runner != null and action_runner.current_action != null:
		return "attack:%s" % String(action_runner.current_action_id)
	return "move" if horizontal_speed(motor.velocity) > 0.1 else "idle"

## attack: {damage: float, attacker_position: Vector3, attacker_id: int}
## Returns "hit", "guard", "perfect_guard", "dodge" or "ignored" (when dead).
func receive_enemy_attack(attack: Dictionary) -> String:
	if _dead:
		return "ignored"
	var damage := maxf(float(attack.get("damage", 0.0)), 0.0)
	var attacker_position: Vector3 = attack.get("attacker_position", Vector3.INF) if attack.get("attacker_position") is Vector3 else Vector3.INF
	var outcome := "hit"
	if _dodge_left > 0 and _dodge_age <= DODGE_INVULN_TICKS:
		outcome = "dodge"
	elif _guarding and _is_frontal(attacker_position):
		outcome = "perfect_guard" if physics_tick - _guard_start_tick <= PERFECT_GUARD_TICKS else "guard"
	elif _invuln_left > 0:
		outcome = "invulnerable"
	var applied := damage if outcome == "hit" else 0.0
	if outcome == "hit":
		health = maxf(health - damage, 0.0)
		_clear_combat_state()
		_runner_reset("hit")
		_hitstun_left = HITSTUN_TICKS
		_invuln_left = HITSTUN_TICKS + POST_HIT_INVULN_TICKS
		var away := motor.global_position - attacker_position if attacker_position.is_finite() else -motor.facing
		away.y = 0.0
		_knock_dir = away.normalized() if away.length_squared() > 0.000001 else -motor.facing
	var result := {"outcome": outcome, "damage": applied, "raw_damage": damage, "attacker_id": int(attack.get("attacker_id", 0)), "attacker_position": attacker_position, "health": health, "max_health": max_health, "tick": physics_tick}
	damaged.emit(result)
	if outcome == "hit" and health <= 0.0:
		_dead = true
		_hitstun_left = 0
		_invuln_left = 0
		died.emit()
	return outcome

func _is_frontal(attacker_position: Vector3) -> bool:
	if not attacker_position.is_finite():
		return false
	var to_attacker := attacker_position - motor.global_position
	to_attacker.y = 0.0
	if to_attacker.length_squared() < 0.000001:
		return true
	return _horizontal_facing(motor.facing).dot(to_attacker.normalized()) > 0.0

func _clear_combat_state() -> void:
	_dodge_left = 0
	_dodge_age = 0
	_dodge_end_tick = -1000
	_dodge_ready_tick = 0
	_guarding = false
	_guard_start_tick = -1000
	_hitstun_left = 0
	_invuln_left = 0
	_guard_facing = Vector3.ZERO
	_knock_dir = Vector3.ZERO
	_hit_instance_id = -1
	_dodge_starts.clear()
	_dodge_lockout_until = 0
	_dodge_buffer_tick = -1000
	_dash_lock_until = 0

func _runner_reset(reason: String) -> void:
	if action_runner != null:
		action_runner.reset(reason, collector)
	if melee_hitbox != null:
		melee_hitbox.reset()

func _world_direction() -> Vector3:
	var intent: Vector2 = collector.get_direction().limit_length(1.0)
	var world := camera_right * intent.x + camera_back * intent.y
	world.y = 0.0
	return world.limit_length(1.0)

func _consume_edge(action: StringName) -> bool:
	var tick := int(collector.get("collector_tick"))
	return not collector.consume_edge(action, "pressed", tick - EDGE_WINDOW_TICKS, tick).is_empty()

## Startup + active are committed. Recovery opens to dodge/guard at a hit or whiff cancel point.
func _can_interrupt_action() -> bool:
	if action_runner == null or action_runner.current_action == null:
		return true
	var snap := action_runner.snapshot()
	var phase := String(snap.get("phase", "neutral"))
	if phase == "neutral" or phase == "terminal":
		return true
	if phase != "recovery":
		return false
	var action: CombatAction = action_runner.current_action
	var elapsed := float(action_runner.elapsed_ticks) / float(ActionRunner.TICKS_PER_SECOND)
	var active_end := action.startup_seconds + action.active_seconds
	if _hit_instance_id == int(snap.get("instance_id", 0)):
		return elapsed >= active_end + action.hit_cancel_delay - 1e-6
	if not action.whiff_cancelable:
		return false
	return elapsed >= active_end + action.recovery_seconds * action.whiff_cancel_fraction - 1e-6

func is_committed() -> bool:
	if action_runner == null or action_runner.current_action == null:
		return false
	var phase := String(action_runner.snapshot().get("phase", "neutral"))
	return phase == "startup" or phase == "active"

func _dodge_charges() -> int:
	if physics_tick < _dodge_lockout_until:
		return 0
	var used := 0
	for start in _dodge_starts:
		if physics_tick - start < DODGE_WINDOW_TICKS:
			used += 1
	return maxi(DODGE_MAX_IN_WINDOW - used, 0)

func _dodge_allowed() -> bool:
	return motor.is_on_floor() and _dodge_left == 0 and _hitstun_left == 0 and not _dead and physics_tick >= _dodge_ready_tick and _dodge_charges() > 0 and _can_interrupt_action()

func _pull_dodge_buffer() -> void:
	while _consume_edge(&"dodge"):
		_dodge_buffer_tick = physics_tick

func _dodge_buffered() -> bool:
	return physics_tick - _dodge_buffer_tick <= INPUT_BUFFER_TICKS

func _physics_combat(delta: float) -> void:
	var dir := _world_direction()
	var request: Dictionary = {}
	var free := false
	if _invuln_left > 0:
		_invuln_left -= 1
	if _dead:
		collector.reset_input()
		_runner_reset("dead")
		request = {"velocity": Vector3.ZERO}
	elif _hitstun_left > 0:
		_drain_edges()
		_dodge_buffer_tick = -1000
		_runner_reset("hitstun")
		var age := HITSTUN_TICKS - _hitstun_left
		_hitstun_left -= 1
		request = {"velocity": _knock_dir * KNOCKBACK_SPEED if age < KNOCKBACK_TICKS else Vector3.ZERO}
	else:
		request = _decide_request(dir)
		free = _dodge_left == 0 and not _guarding
		if free and melee_hitbox != null and melee_hitbox.is_feedback_held():
			request = {"velocity": Vector3.ZERO}
	motor.step_motor(delta, physics_tick, collector.get_direction() if not _dead else Vector2.ZERO, camera_right, camera_back, request)
	motor.rotation.y = atan2(-motor.facing.x, -motor.facing.z)
	if _guard_shield != null:
		_guard_shield.visible = _guarding
	_target_available = _step_optional_targeting() if not _dead else false
	if free and action_runner != null:
		if melee_hitbox != null and melee_hitbox.is_feedback_held():
			action_runner.buffer_inputs(collector)
			melee_hitbox.skip_held_step()
		else:
			var snapshot := action_runner.step(physics_tick, motor.is_on_floor(), collector, _target_available)
			if melee_hitbox != null:
				var action: CombatAction = action_runner.current_action
				var events := melee_hitbox.step_hit(action, snapshot, motor.global_position, _facing_for_instance(action, snapshot))
				if not events.is_empty():
					_hit_instance_id = int(snapshot.get("instance_id", 0))
					if action != null and action.action_id == DASH_ACTION_ID:
						_dash_lock_until = 0
	elif action_runner != null and not _dead and _hitstun_left == 0:
		_runner_reset("busy")
	if animation_driver != null and (melee_hitbox == null or not melee_hitbox.is_feedback_held()):
		animation_driver.update(action_runner.snapshot() if action_runner != null else {}, horizontal_speed(motor.velocity))

func _drain_edges() -> void:
	for action in [&"dodge", &"attack", &"heavy_attack"]:
		while _consume_edge(action):
			pass

func _decide_request(dir: Vector3) -> Dictionary:
	var grounded := motor.is_on_floor()
	var tick := physics_tick
	_pull_dodge_buffer()
	if _dodge_left > 0:
		if _dash_available() and _consume_edge(&"attack"):
			var carried := _dodge_dir
			_end_dodge()
			_start_dash(dir if dir != Vector3.ZERO else carried)
		else:
			return _dodge_step()
	elif grounded:
		if _dodge_buffered() and _dodge_allowed():
			_dodge_buffer_tick = -1000
			_start_dodge(dir)
			return _dodge_step()
		if tick - _dodge_end_tick <= DASH_WINDOW_TICKS and (action_runner == null or action_runner.current_action == null) and _dash_available() and _consume_edge(&"attack"):
			_dodge_end_tick = -1000
			_start_dash(dir if dir != Vector3.ZERO else _dodge_dir)
	var wants_guard: bool = grounded and bool(collector.get_held(&"guard")) and _can_interrupt_action()
	if wants_guard:
		if not _guarding:
			_guarding = true
			_guard_start_tick = tick
			_runner_reset("guard")
		_guard_facing = _guard_face_direction()
		var guard_request := {"velocity": dir * AshPlayerMotor.LOCOMOTION_SPEED * GUARD_WALK_FACTOR}
		if _guard_facing != Vector3.ZERO:
			guard_request["facing"] = _guard_facing
		return guard_request
	_guarding = false
	_guard_facing = Vector3.ZERO
	return _action_request(dir)

func _dash_available() -> bool:
	return action_runner != null and action_runner.has_action(DASH_ACTION_ID) and physics_tick >= _dash_lock_until

func _start_dodge(dir: Vector3) -> void:
	_dodge_dir = dir.normalized() if dir.length_squared() > 0.000001 else _horizontal_facing(motor.facing)
	_dodge_left = DODGE_TICKS
	_dodge_age = 0
	_guarding = false
	_dodge_starts.append(physics_tick)
	while _dodge_starts.size() > DODGE_MAX_IN_WINDOW:
		_dodge_starts.pop_front()
	_runner_reset("dodge")

func _dodge_step() -> Dictionary:
	_dodge_age += 1
	_dodge_left -= 1
	if _dodge_left <= 0:
		_end_dodge()
	return {"velocity": _dodge_dir * DODGE_SPEED, "facing": _dodge_dir}

func _end_dodge() -> void:
	_dodge_left = 0
	_dodge_end_tick = physics_tick
	_dodge_ready_tick = physics_tick + DODGE_COOLDOWN_TICKS
	if _dodge_charges() == 0:
		_dodge_lockout_until = physics_tick + DODGE_LOCKOUT_TICKS

func _start_dash(dir: Vector3) -> void:
	_dash_dir = dir.normalized() if dir.length_squared() > 0.000001 else _horizontal_facing(motor.facing)
	_runner_reset("dash")
	action_runner.force_start(DASH_ACTION_ID)
	var dash: CombatAction = action_runner.current_action
	_dash_lock_until = physics_tick + int(ceil((dash.startup_seconds + dash.active_seconds + dash.recovery_seconds) * ActionRunner.TICKS_PER_SECOND))
	motor.facing = _dash_dir

func _action_request(dir: Vector3) -> Dictionary:
	if action_runner == null or action_runner.current_action == null:
		return {}
	var action: CombatAction = action_runner.current_action
	var elapsed := float(action_runner.elapsed_ticks) / float(ActionRunner.TICKS_PER_SECOND)
	var span := action.startup_seconds + action.active_seconds
	if action.movement_distance_m > 0.0 and span > 0.0:
		if elapsed < span - 1e-6:
			return {"velocity": _dash_dir * (action.movement_distance_m / span), "facing": _dash_dir}
		return {}
	var phase := String(action_runner.snapshot().get("phase", "neutral"))
	if phase == "startup":
		if dir == Vector3.ZERO:
			return {"velocity": Vector3.ZERO}
		return {"velocity": dir * AshPlayerMotor.LOCOMOTION_SPEED * STARTUP_STEER_FACTOR, "facing": dir}
	if phase == "active":
		return {"velocity": Vector3.ZERO}
	if phase == "recovery" and dir != Vector3.ZERO and action_runner.buffer_ticks > 0 and action_runner.get_buffered_action() == &"":
		var rec_start := action.startup_seconds + action.active_seconds
		if elapsed >= rec_start + action.recovery_seconds * RECOVERY_MOVE_CANCEL:
			action_runner.reset("move_cancel", collector)
	return {}

## Current target if live, otherwise the nearest live candidate; ZERO when none.
func _guard_face_direction() -> Vector3:
	var best: Node3D = null
	var selected_id := int(_target_snapshot.get("selected_id", 0))
	if selected_id > 0:
		var picked := _find_candidate(selected_id) as Node3D
		if picked != null and bool(picked.get("alive")) and bool(picked.get("enabled")):
			best = picked
	if best == null:
		var best_d := INF
		for candidate in _valid_candidates():
			var c := candidate as Node3D
			if c == null or not bool(c.get("alive")) or not bool(c.get("enabled")):
				continue
			var d := c.global_position.distance_squared_to(motor.global_position)
			if d < best_d:
				best_d = d
				best = c
	if best == null:
		return Vector3.ZERO
	var to := best.global_position - motor.global_position
	to.y = 0.0
	return to.normalized() if to.length_squared() > 0.000001 else Vector3.ZERO

func get_feedback_state() -> Dictionary:
	var dodge_invuln := _dodge_left > 0 and _dodge_age <= DODGE_INVULN_TICKS
	var buffered := ""
	if action_runner != null:
		buffered = String(action_runner.get_buffered_action())
	return {"invulnerable": _invuln_left > 0 or dodge_invuln, "buffered_input": buffered, "guard_facing": _guard_facing, "committed": is_committed(), "cancel_ready": _dodge_allowed(), "dodge_charges": _dodge_charges()}
