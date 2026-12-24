extends "res://game/enemy/grunt.gd"
## Stand-in puppet (M4): a grunt with the frozen puppet calls. A smoke drives the signals.

signal went_slack(body)
signal rose(body)
signal cut(body)

var still_query: Callable
var uncuttable := false
var holder: Node
var lying := false
var released := 0

func set_holder(h: Node) -> void:
	holder = h

func is_slack() -> bool:
	return lying

func let_go() -> void:
	lying = true
	released += 1
	process_mode = Node.PROCESS_MODE_DISABLED

func reset_for_reuse() -> void:
	super()
	holder = null
	lying = false
	released = 0
	process_mode = Node.PROCESS_MODE_INHERIT
