class_name SmokeBase
extends SceneTree
## Shared smoke harness: counted checks, physics-frame waits, key input, one result line + exit code.
## Subclass, override _run(), call _finish() last. Set `input_target` (anything with
## `collector.accept_input_event`) before using _key/_tap.

var input_target: Node
var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	pass

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	input_target.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

## Prints "<tag> checks=N failures=M [...]" and quits non-zero on any failure.
func _finish(tag: String) -> void:
	print("%s checks=%d failures=%d %s" % [tag, _checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
