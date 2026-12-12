extends SceneTree
## Held modifiers must not drop presses, and held keys must survive a gate release / focus return.
##   godot --headless --path . --script res://tests/playtest/input_modifier_smoke.gd

const CollectorScript := preload("res://game/player/player_input.gd")
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _key(code: int, pressed: bool, shift := false, ctrl := false, alt := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	e.shift_pressed = shift
	e.ctrl_pressed = ctrl
	e.alt_pressed = alt
	return e

func _run() -> void:
	var c: Node = CollectorScript.new()
	root.add_child(c)
	c.accept_input_event(_key(KEY_W, true, true))
	_check(c.get_held(&"move_up"), "Shift+W still moves")
	c.accept_input_event(_key(KEY_W, false, true))
	_check(not c.get_held(&"move_up"), "release with Shift held clears it")
	c.accept_input_event(_key(KEY_D, true, false, true))
	_check(c.get_held(&"move_right"), "Ctrl+D still moves")
	c.accept_input_event(_key(KEY_D, false))
	c.accept_input_event(_key(KEY_Q, true, false, false, true))
	var edges: Array[Dictionary] = c.get_pending_edges()
	var locked := false
	for edge in edges:
		if edge["action"] == "target_lock":
			locked = true
	_check(locked, "Alt+Q still produces a lock press edge")
	# Gate release keeps movement that is physically held (headless Input reports no physical keys, so only the
	# no-crash and cleared-state contract is checkable here).
	c.set_input_gated(true)
	_check(not c.get_held(&"move_up"), "gating clears held state")
	c.set_input_gated(false)
	_check(c.get_pending_edges().is_empty(), "gate release leaves no pending edges")
	c.resync_from_devices()
	_check(c.get_pending_edges().is_empty(), "full resync leaves no pending edges")
	c.set_input_gated(true)
	c.resync_from_devices()
	_check(not c.get_held(&"move_up"), "resync while gated registers nothing")
	print("FAILED: %d" % _failures.size() if not _failures.is_empty() else "ALL PASS")
	quit(1 if not _failures.is_empty() else 0)
