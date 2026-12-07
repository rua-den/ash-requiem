extends Node

const INPUT_SCRIPT := preload("res://game/player/player_input.gd")
const PLAYER_SCRIPT := preload("res://game/player/player.gd")
const OPENER := preload("res://tests/fixtures/p2_f06/opener.tres")
const FOLLOW_UP := preload("res://tests/fixtures/p2_f06/follow_up.tres")
const CANCEL := preload("res://tests/fixtures/p2_f06/cancel.tres")

var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}

func run_fixture(_seed: int) -> Dictionary:
	_failures.clear()
	_assertions = 0
	_case_assertions.clear()
	_run_t01()
	_run_t02()
	_run_t03()
	_run_t04()
	var cases: Array[Dictionary] = []
	for case_id in ["P2-F07-T01", "P2-F07-T02", "P2-F07-T03", "P2-F07-T04"]:
		var case_failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id:
				case_failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if case_failures.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": case_failures})
	return {"id": "p2_f07_animation_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01() -> void:
	var action: CombatAction = OPENER.duplicate()
	action.hit_windows = [Vector2(0.0, 0.1), Vector2(0.1, 0.2)]
	var total := action.startup_seconds + action.active_seconds + action.recovery_seconds
	var before := ActionWindows.sample(action, -0.000001)
	var first := ActionWindows.sample(action, action.hit_windows[0].x)
	var adjacent := ActionWindows.sample(action, action.hit_windows[0].y)
	var after := ActionWindows.sample(action, action.hit_windows[1].y)
	_check("P2-F07-T01", before["normalized_progress"] == 0.0 and before["open_hit_window_indices"].is_empty(), "negative elapsed fails closed")
	_check("P2-F07-T01", first["open_hit_window_indices"] == [0], "window start is inclusive")
	_check("P2-F07-T01", adjacent["open_hit_window_indices"] == [1], "adjacent boundary advances to next window")
	_check("P2-F07-T01", after["open_hit_window_indices"].is_empty() and is_equal_approx(float(after["normalized_progress"]), action.hit_windows[1].y / total), "window end is half-open")
	var invalid := ActionWindows.sample(null, 0.1)
	_check("P2-F07-T01", invalid["normalized_progress"] == 0.0 and invalid["open_hit_window_indices"].is_empty(), "null action is inert")
	var malformed: CombatAction = action.duplicate()
	malformed.startup_seconds = -1.0
	_check("P2-F07-T01", ActionWindows.sample(malformed, 0.1)["open_hit_window_indices"].is_empty(), "invalid total is inert")

func _run_t02() -> void:
	var baseline := _drive_rate(1.0)
	var half := _drive_rate(0.5)
	var double := _drive_rate(2.0)
	_check("P2-F07-T02", baseline["states"] == half["states"] and baseline["states"] == double["states"], "runner state is independent of presentation rate")
	_check("P2-F07-T02", baseline["poses"] != half["poses"] and half["poses"] != double["poses"], "clip sampling changes with presentation rate")
	_check("P2-F07-T02", baseline["windows"] == half["windows"] and baseline["windows"] == double["windows"], "authored windows remain simulation-owned")

func _run_t03() -> void:
	var setup := _runner()
	var driver: PlayerAnimationDriver = setup["driver"]
	var valid_rate: float = driver.presentation_rate
	_check("P2-F07-T03", not driver.set_presentation_rate(0.0) and driver.presentation_rate == valid_rate, "invalid rate retains last valid rate")
	driver.rebind(null)
	driver.update({"action_id": "opener", "elapsed_seconds": 0.1, "instance_id": 1}, 0.0)
	_check("P2-F07-T03", driver.last_diagnostic.get("reason") == "missing_clip", "missing binding is inspectable")
	var replacement := AnimationPlayer.new()
	var library := AnimationLibrary.new()
	var replacement_clip := Animation.new()
	replacement_clip.length = 1.75
	library.add_animation(&"opener_anim", replacement_clip)
	library.add_animation(&"idle_anim", Animation.new())
	library.add_animation(&"move_anim", Animation.new())
	replacement.add_animation_library(&"", library)
	add_child(replacement)
	driver.rebind(replacement, library, [OPENER])
	driver.update({"action_id": "opener", "elapsed_seconds": 0.1, "instance_id": 1}, 0.0)
	_check("P2-F07-T03", driver.last_diagnostic.is_empty() and is_equal_approx(driver.current_pose_position, 1.75 * ActionWindows.sample(OPENER, 0.1)["normalized_progress"]), "replacement clip resamples without runner drift")

func _run_t04() -> void:
	var lab := (load("res://tests/scenarios/p2_f07_animation_lab.tscn") as PackedScene).instantiate()
	var lab_marker := lab.get_node_or_null("Player/Motor/SwingMarker") as Node3D
	var lab_animation_player := lab.get_node_or_null("Player/AnimationPlayer") as AnimationPlayer
	_check("P2-F07-T04", lab_marker != null and lab_animation_player != null and lab_animation_player.root_node == NodePath(".."), "inherited lab binds marker under motor and animation root to player")
	if lab_animation_player != null:
		var lab_clip := lab_animation_player.get_animation(&"opener_anim")
		_check("P2-F07-T04", lab_clip != null and lab_clip.find_track(NodePath("Motor/SwingMarker:rotation"), Animation.TYPE_VALUE) >= 0, "inherited lab keeps authored motor marker track")
	lab.free()
	var runner := _runner()
	var driver: PlayerAnimationDriver = runner["driver"]
	driver.update({"action_id": "", "elapsed_seconds": 0.0, "instance_id": 0}, 0.0)
	var idle_key := driver.current_animation_key
	driver.update({"action_id": "", "elapsed_seconds": 0.0, "instance_id": 0}, 0.2)
	var move_key := driver.current_animation_key
	_check("P2-F07-T04", idle_key == PlayerAnimationDriver.IDLE_KEY and move_key == PlayerAnimationDriver.MOVE_KEY and idle_key != move_key, "locomotion selects idle versus move")
	var collector: Node = runner["collector"]
	_press(collector, 74)
	var started: Dictionary = runner["action_runner"].step(0, true, collector)
	driver.update(started, 0.0)
	var first_instance := driver.last_instance_id
	_check("P2-F07-T04", driver.current_animation_key == OPENER.animation_key and first_instance > 0, "action presentation takes precedence")
	var marker: Node3D = runner["marker"]
	driver.update({"action_id": "opener", "elapsed_seconds": 0.1, "instance_id": first_instance}, 0.0)
	var opener_clip: Animation = runner["animation_player"].get_animation(OPENER.animation_key)
	var rotation_track := opener_clip.find_track(NodePath("Marker:rotation"), Animation.TYPE_VALUE)
	var authored_start := opener_clip.track_get_key_value(rotation_track, 0) as Vector3
	var authored_mid := opener_clip.track_get_key_value(rotation_track, 1) as Vector3
	_check("P2-F07-T04", rotation_track >= 0 and authored_start != authored_mid and driver.current_pose_position > 0.0, "action clip authors a distinct visible marker pose")
	driver.update({"action_id": "opener", "elapsed_seconds": 0.0, "instance_id": first_instance}, 0.0)
	var marker_before := marker.rotation.z
	driver.update({"action_id": "opener", "elapsed_seconds": 0.1, "instance_id": first_instance}, 0.0)
	_check("P2-F07-T04", not is_equal_approx(marker_before, marker.rotation.z), "action sampling changes the same visible marker transform")
	_check("P2-F07-T04", PLAYER_SCRIPT.horizontal_speed(Vector3(0.0, 4.0, 0.0)) == 0.0 and PLAYER_SCRIPT.horizontal_speed(Vector3(0.3, 4.0, 0.4)) > 0.0, "locomotion speed ignores vertical velocity")
	for _tick in 3:
		driver.update({"action_id": "opener", "elapsed_seconds": 0.1, "instance_id": first_instance}, 0.0)
	_check("P2-F07-T02", not runner["sentinel"].has_meta("called"), "action seek does not invoke authored method callbacks")
	var action_runner: ActionRunner = runner["action_runner"]
	for tick in range(1, 30):
		action_runner.step(tick, true, collector)
	_press(collector, 74)
	var restarted := action_runner.step(30, true, collector)
	driver.update(restarted, 0.0)
	_check("P2-F07-T04", driver.last_instance_id > first_instance and driver.current_pose_position == 0.0, "fresh instance restarts visual clock")

func _drive_rate(rate: float) -> Dictionary:
	var setup := _runner()
	var action_runner: ActionRunner = setup["action_runner"]
	var collector: Node = setup["collector"]
	var driver: PlayerAnimationDriver = setup["driver"]
	driver.set_presentation_rate(rate)
	var states: Array = []
	var poses: Array[float] = []
	var windows: Array = []
	for tick in 40:
		if tick == 0 or tick == 15:
			_press(collector, 74)
		var state: Dictionary = action_runner.step(tick, true, collector)
		driver.update(state, 0.0)
		states.append([String(state["action_id"]), String(state["phase"]), int(state["instance_id"])])
		poses.append(driver.current_pose_position)
		windows.append(driver.last_sample["open_hit_window_indices"])
	return {"states": states, "poses": poses, "windows": windows}

func _runner() -> Dictionary:
	var fixture := Node.new()
	add_child(fixture)
	var collector := INPUT_SCRIPT.new()
	collector.auto_advance = false
	fixture.add_child(collector)
	var action_runner := ActionRunner.new()
	action_runner.configure([OPENER, FOLLOW_UP, CANCEL], _library(), &"opener")
	var animation_player := AnimationPlayer.new()
	var library := _library()
	library.add_animation(PlayerAnimationDriver.IDLE_KEY, Animation.new())
	library.add_animation(PlayerAnimationDriver.MOVE_KEY, Animation.new())
	animation_player.add_animation_library(&"", library)
	fixture.add_child(animation_player)
	var marker := Node3D.new()
	marker.name = "Marker"
	fixture.add_child(marker)
	var sentinel := Node.new()
	sentinel.name = "Sentinel"
	fixture.add_child(sentinel)
	var driver := PlayerAnimationDriver.new()
	fixture.add_child(driver)
	driver.configure(animation_player, library, [OPENER, FOLLOW_UP, CANCEL])
	_check("P2-F07-T02", animation_player.get_node(animation_player.root_node).get_node_or_null("Sentinel") == sentinel, "animation root resolves the isolated sentinel fixture")
	return {"fixture": fixture, "collector": collector, "action_runner": action_runner, "driver": driver, "marker": marker, "sentinel": sentinel, "animation_player": animation_player}

func _library() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for action in [OPENER, FOLLOW_UP, CANCEL]:
		var animation := Animation.new()
		animation.length = action.startup_seconds + action.active_seconds + action.recovery_seconds
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, NodePath("Marker:rotation"))
		animation.track_insert_key(track, 0.0, Vector3.ZERO)
		animation.track_insert_key(track, animation.length * 0.5, Vector3(0.0, 0.0, 0.8))
		animation.track_insert_key(track, animation.length, Vector3.ZERO)
		if action.action_id == OPENER.action_id:
			var method_track := animation.add_track(Animation.TYPE_METHOD)
			animation.track_set_path(method_track, NodePath("Sentinel"))
			animation.track_insert_key(method_track, 0.1, {"method": "set_meta", "args": ["called", true]})
		library.add_animation(action.animation_key, animation)
	return library

func _press(collector: Node, keycode: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	collector.accept_input_event(event)
	event = InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = false
	collector.accept_input_event(event)

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1
	_case_assertions[case_id] = _case_assertions.get(case_id, 0) + 1
	if not condition:
		_failures.append({"code": case_id, "message": message})
