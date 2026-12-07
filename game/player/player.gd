extends Node3D

@onready var collector: Node = $PlayerInput
@onready var motor: AshPlayerMotor = $Motor

@export var action_set: Array[CombatAction] = []
@export var action_animation_library: AnimationLibrary
@export var action_opener_id: StringName = &""
@export var action_animation_player_path: NodePath = NodePath("")

var action_runner: ActionRunner
@onready var melee_hitbox: MeleeHitbox = get_node_or_null("MeleeHitbox") as MeleeHitbox
var animation_driver: PlayerAnimationDriver

var physics_tick := 0
var camera_right := Vector3(0.7071068, 0.0, -0.7071068)
var camera_back := Vector3(0.7071068, 0.0, 0.7071068)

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

func _physics_process(delta: float) -> void:
	physics_tick += 1
	collector.advance_collector_ticks()
	motor.step_motor(delta, physics_tick, collector.get_direction(), camera_right, camera_back)
	if action_runner != null:
		var held := melee_hitbox != null and melee_hitbox.is_feedback_held()
		if held:
			melee_hitbox.skip_held_step()
		else:
			var snapshot := action_runner.step(physics_tick, motor.is_on_floor(), collector)
			if melee_hitbox != null:
				var action: CombatAction = action_runner.current_action
				melee_hitbox.step_hit(action, snapshot, motor.global_position, motor.facing)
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

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_physics_processing() and has_node("Motor"):
			motor.velocity.x = 0.0
			motor.velocity.z = 0.0
			if action_runner != null:
				action_runner.interrupt("focus_lost", collector)
			if melee_hitbox != null:
				melee_hitbox.reset()
