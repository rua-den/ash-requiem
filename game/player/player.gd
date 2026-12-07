extends Node3D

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

var action_runner: ActionRunner
@onready var melee_hitbox: MeleeHitbox = get_node_or_null("MeleeHitbox") as MeleeHitbox
var animation_driver: PlayerAnimationDriver

var physics_tick := 0
var camera_right := Vector3(0.7071068, 0.0, -0.7071068)
var camera_back := Vector3(0.7071068, 0.0, 0.7071068)
var _target_selector: AshTargetSelector
var _target_candidate: Node
var _target_receiver: HitReceiver
var _target_snapshot: Dictionary = {}
var _target_available := false
var _latched_facing_instance := 0

func _ready() -> void:
	collector.auto_advance = false
	if not action_set.is_empty() or action_animation_library != null or action_opener_id != &"":
		action_runner = ActionRunner.new()
		action_runner.configure(action_set, action_animation_library, action_opener_id)
	var animation_player := get_node_or_null(action_animation_player_path) as AnimationPlayer
	if animation_player != null and action_animation_library != null:
		animation_driver = PlayerAnimationDriver.new()
		add_child(animation_driver)
		animation_driver.configure(animation_player, action_animation_library, action_set)
	_configure_optional_targeting()

func _physics_process(delta: float) -> void:
	physics_tick += 1
	collector.advance_collector_ticks()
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

func _configure_optional_targeting() -> void:
	if target_selector_path.is_empty() or target_candidate_path.is_empty() or target_camera_path.is_empty():
		return
	var selector := get_node_or_null(target_selector_path) as AshTargetSelector
	var candidate := get_node_or_null(target_candidate_path)
	var camera := get_node_or_null(target_camera_path)
	if selector == null or candidate == null or camera == null:
		return
	_target_selector = selector
	_target_candidate = candidate
	_target_receiver = get_node_or_null(target_receiver_path) as HitReceiver if not target_receiver_path.is_empty() else candidate.get_node_or_null("HitReceiver") as HitReceiver
	if _target_receiver == null:
		_target_selector = null
		_target_candidate = null
		return
	_target_selector.configure(motor, camera, [candidate])

func _step_optional_targeting() -> bool:
	if _target_selector == null or not is_instance_valid(_target_candidate):
		_target_snapshot = {}
		return false
	_target_snapshot = _target_selector.step_selection(physics_tick, motor.facing)
	var selected_id := int(_target_snapshot.get("selected_id", 0))
	var stable_id := int(_target_candidate.get("stable_id"))
	if selected_id <= 0 or stable_id != selected_id or not bool(_target_candidate.get("alive")) or not bool(_target_candidate.get("enabled")):
		return false
	if not is_instance_valid(_target_receiver) or _target_receiver.receiver_id != selected_id or not _target_receiver.is_alive():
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
