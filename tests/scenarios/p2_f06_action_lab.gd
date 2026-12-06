extends Node3D

@onready var player: Node = $Player
@onready var readout: Label = $Readout
var physics_tick := 0

func _physics_process(_delta: float) -> void:
	physics_tick += 1
	if player != null and player.get("action_runner") != null:
		var state: Dictionary = player.action_runner.snapshot()
		readout.text = "ACTION %s  PHASE %s  TICK %d  INSTANCE %d\nQUEUE %s\n%s" % [state["action_id"], state["phase"], physics_tick, state["instance_id"], state["queued_destination"], state["last_decision"]]
	else:
		readout.text = "ACTION NEUTRAL  TICK %d" % physics_tick
