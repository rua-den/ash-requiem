class_name AshAutoRenderScale
extends Node
## "Auto" render scale: while the arena runs, watches the root viewport's GPU time and steps down
## GameSettings.RENDER_SCALES when it stays over the frame budget. It never steps up (no oscillation);
## Near the budget, only prolonged missed cadence can trigger the first step.
## GameSettings restarts from the top on a new window size, Effects level or session.
## Presentation only: it sets the viewport's 3D scaling and nothing else. Added once to the root by
## GameSettings.apply().

const TARGET_FPS := 60  # the budget; a lower max_fps lowers it
const SETTLE_FRAMES := 90  # skipped after loading, a pause or a step change
const WINDOW_FRAMES := 120  # then judged in windows of this many measured frames
const OVER_FRAMES := 90  # a window with this many over budget steps down, so spikes do not

# Leave up to 10% for work outside the measured viewport when 60 FPS is missed.
const GPU_PRESSURE_RATIO := 0.90
const MISSED_FPS := 57.0
const PRESSURE_WINDOWS := 2

## GPU time of the last rendered frame in ms, 0 when the renderer cannot tell. Tests inject their own.
var gpu_ms_source := Callable()
var fps_source := Callable()
## Whether the window is minimized. Tests inject their own.
var minimized_source := Callable()
var _key := ""
var _settle := SETTLE_FRAMES
var _seen := 0
var _over := 0
var _pressured := 0
var _pressure_windows := 0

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
	if ms <= 0.0 or not is_finite(ms):
		_pressure_windows = 0
		_pressured = 0
		return
	if _settle > 0:
		_settle -= 1
		return
	_seen += 1
	var budget := budget_ms()
	if ms > budget:
		_over += 1
	if budget <= 1000.0 / TARGET_FPS and ms >= budget * GPU_PRESSURE_RATIO:
		var fps: float = fps_source.call() if fps_source.is_valid() else Engine.get_frames_per_second()
		if fps > 0.0 and fps < MISSED_FPS:
			_pressured += 1
	if _seen < WINDOW_FRAMES:
		return
	_pressure_windows = _pressure_windows + 1 if _pressured >= OVER_FRAMES else 0
	_pressured = 0
	var first_step := _pressure_windows >= PRESSURE_WINDOWS and is_equal_approx(GameSettings.auto_scale(), 1.0)
	var slow := _over >= OVER_FRAMES or first_step
	_seen = 0
	_over = 0
	if slow and GameSettings.step_auto_down():
		_restart()
		GameSettings.apply_scale()

func _restart() -> void:
	_pressured = 0
	_pressure_windows = 0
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
