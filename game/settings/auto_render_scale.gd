class_name AshAutoRenderScale
extends Node
## "Auto" render scale: while the arena runs, watches the root viewport's GPU time and steps down
## GameSettings.RENDER_SCALES when it stays over the frame budget. It never steps up (no oscillation);
## GameSettings restarts from the top on a new window size, Effects level or session.
## Presentation only: it sets the viewport's 3D scaling and nothing else. Added once to the root by
## GameSettings.apply().

const TARGET_FPS := 60  # the budget; a lower max_fps lowers it
const SETTLE_FRAMES := 90  # skipped after loading, a pause or a step change
const WINDOW_FRAMES := 120  # then judged in windows of this many measured frames
const OVER_FRAMES := 90  # a window with this many over budget steps down, so spikes do not

## GPU time of the last rendered frame in ms, 0 when the renderer cannot tell. Tests inject their own.
var gpu_ms_source := Callable()
## Whether the window is minimized. Tests inject their own.
var minimized_source := Callable()
var _key := ""
var _settle := SETTLE_FRAMES
var _seen := 0
var _over := 0

func _init() -> void:
	name = "AutoRenderScale"
	process_mode = Node.PROCESS_MODE_ALWAYS

static func budget_ms() -> float:
	var cap := GameSettings.live_max_fps()
	return 1000.0 / float(TARGET_FPS if cap == 0 else mini(cap, TARGET_FPS))

func _process(_delta: float) -> void:
	# Nothing is drawn while minimized, so the last GPU time repeats: judging it would act on stale data.
	if _is_minimized():
		_restart()
		return
	if GameSettings.live_render_scale() != GameSettings.SCALE_AUTO:
		_restart()
		return
	var key := GameSettings.auto_key()
	if key != _key:
		_key = key
		_restart()
		GameSettings.apply_scale()
	if not _arena_running():
		_restart()
		return
	var ms := _gpu_ms()
	if ms <= 0.0:
		return
	if _settle > 0:
		_settle -= 1
		return
	_seen += 1
	if ms > budget_ms():
		_over += 1
	if _seen < WINDOW_FRAMES:
		return
	var slow := _over >= OVER_FRAMES
	_seen = 0
	_over = 0
	if slow and GameSettings.step_auto_down():
		_settle = SETTLE_FRAMES
		GameSettings.apply_scale()

func _restart() -> void:
	_settle = SETTLE_FRAMES
	_seen = 0
	_over = 0

## A built, unfinished, unpaused arena with no loading cover over it (menus and loading never count).
func _arena_running() -> bool:
	var tree := get_tree()
	var scene := tree.current_scene
	if tree.paused or scene == null or scene.get("ready_ok") != true or scene.get("finished") == true:
		return false
	for child in scene.get_children():
		if child is CanvasLayer and child.layer == AshLoadingScreen.LAYER and child.visible:
			return false
	return true

func _is_minimized() -> bool:
	if minimized_source.is_valid():
		return bool(minimized_source.call())
	# The headless display server reports "minimized" although it has no window at all.
	return DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED

func _gpu_ms() -> float:
	if gpu_ms_source.is_valid():
		return float(gpu_ms_source.call())
	var rid := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)  # idempotent; the playtest logger does the same
	return RenderingServer.viewport_get_measured_render_time_gpu(rid)
