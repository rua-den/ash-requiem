extends Node3D

@onready var collector: Node = $PlayerInput
@onready var motor: AshPlayerMotor = $Motor

var physics_tick := 0
var camera_right := Vector3(0.7071068, 0.0, -0.7071068)
var camera_back := Vector3(0.7071068, 0.0, 0.7071068)

func _ready() -> void:
	collector.auto_advance = false

func _physics_process(delta: float) -> void:
	physics_tick += 1
	collector.advance_collector_ticks()
	motor.step_motor(delta, physics_tick, collector.get_direction(), camera_right, camera_back)

func reset_player() -> void:
	physics_tick = maxi(physics_tick, motor.last_step_tick)
	collector.reset_input()
	motor.reset_motion()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_physics_processing() and has_node("Motor"):
			motor.velocity.x = 0.0
			motor.velocity.z = 0.0
