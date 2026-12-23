extends "res://tests/playtest/garden_save_base.gd"
## R01-R04: watching, skipping, quitting halfway and reopening, and a failed write followed by a retry all
## end in the same Garden save; the Veyr save never changes.

const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const STEP := 0.1
const LAST_BEAT := 3

var _scene_path := GardenChapter.rebirth_scene
var _pending_bytes: PackedByteArray
var _results: Array[String] = []

func _run() -> void:
	_setup("garden_rebirth")
	GardenChapter.save_path = _save_path
	_build_fixture()
	_test_watch()
	_test_quit_midway()
	_test_failed_write()
	await _test_leaving_after_a_failed_write()
	await _test_skip_and_leave()
	await _test_accidental_presses()
	_check(_results.size() == 7 and _results.count(_results[0]) == _results.size(),
		"every way through leaves a byte-identical Garden save %s" % str(_results))
	_veyr_untouched("the rebirth scene")
	GardenChapter.reset()
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	_wipe()
	_finish("GARDEN_REBIRTH")

## One run up to the moment Kagari yields; every case starts again from these bytes.
func _build_fixture() -> void:
	var run: Run = _open()
	_check(run.start_new(), "fixture starts")
	_clear_all(run, ["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
	_check(run.change_map(4), "fixture reaches map 4")
	_clear_all(run, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	_check(run.rebirth_pending, "she yields: the rebirth is pending")
	_pending_bytes = FileAccess.get_file_as_bytes(_save_path)

## The pending save as the game finds it on Continue.
func _resume() -> void:
	var file := FileAccess.open(_save_path, FileAccess.WRITE)
	file.store_buffer(_pending_bytes)
	file.close()
	GardenChapter.reset()
	_check(GardenChapter.resume() == OK and GardenChapter.destination() == _scene_path,
		"a pending rebirth goes to the scene")

func _open_scene() -> Control:
	var scene: Control = (load(_scene_path) as PackedScene).instantiate()
	root.add_child(scene)
	scene.set_process(false) # the smoke is the clock
	return scene

func _unwritten(label: String) -> void:
	_check(FileAccess.get_file_as_bytes(_save_path) == _pending_bytes, "nothing written " + label)

func _settled(label: String) -> void:
	var run: Run = _open()
	_check(run.chapter_complete and not run.rebirth_pending and run.kagari_reborn and run.companion_pending
		and run.has_entitlement(Run.SEAL_II), "the rebirth is settled after " + label)
	_results.append(FileAccess.get_sha256(_save_path))

func _test_watch() -> void:
	_resume()
	var scene := _open_scene()
	var ended := [0]
	scene.finished.connect(func() -> void: ended[0] += 1)
	var seen: Array[int] = []
	var early_reach := 0.0
	var reach := 0.0
	var question_early := false
	for i in 600:
		if scene.done:
			break
		if scene.beat not in seen:
			seen.append(scene.beat)
		if scene.beat == scene.HAND_BEAT:
			if scene.beat_time < 1.0:
				early_reach = maxf(early_reach, scene.reach)
			reach = scene.reach
		if scene.beat == scene.HEART_BEAT and scene.beat_time < scene.HEARTS[1]:
			question_early = question_early or scene.line_label.modulate.a > 0.0
		if scene.beat == scene.HEART_BEAT:
			_unwritten("before the last beat ends")
		scene.advance(STEP)
	_check(seen == [0, 1, 2, 3] and scene.done, "watching plays R01 to R04 and ends")
	_check(early_reach == 0.0 and reach == 1.0, "his hand waits over a second, then hers takes it")
	_check(not question_early, "her question comes after the two heartbeats")
	_check(ended[0] == 1, "finished is emitted once")
	scene.finish()
	scene.free()
	_settled("watching")

func _test_quit_midway() -> void:
	_resume()
	var scene := _open_scene()
	while scene.beat < scene.HAND_BEAT:
		scene.advance(STEP)
	scene.free()
	_unwritten("when the game closes halfway")
	GardenChapter.reset()
	_check(GardenChapter.resume() == OK and GardenChapter.destination() == _scene_path, "reopening replays the rebirth only")
	scene = _open_scene()
	_check(scene.beat == 0, "from R01")
	scene.advance(1.0) # past the first moment, in which SKIP ignores a click
	scene.skip_button.pressed.emit()
	_check(scene.done, "SKIP ends it")
	scene.free()
	_settled("reopening")

func _test_failed_write() -> void:
	_resume()
	var scene := _open_scene()
	var store: Store = GardenChapter.run._store
	_check(DirAccess.make_dir_absolute(store._staging_path) == OK, "block the write")
	for i in 600:
		scene.advance(STEP)
	_check(scene.failed and not scene.done and scene.beat == LAST_BEAT, "a failed write stays on the last beat")
	_check(scene.skip_button.text == "RETRY" and scene.menu_button.visible and scene.status_label.visible,
		"it offers a retry and a way out")
	_check(GardenChapter.run.rebirth_pending and not GardenChapter.run.kagari_reborn, "memory rolls back")
	_unwritten("when the write fails")
	scene.skip_button.pressed.emit()
	_check(not scene.done, "a retry that fails stays too")
	_check(DirAccess.remove_absolute(store._staging_path) == OK, "unblock")
	scene.skip_button.pressed.emit()
	_check(scene.done, "the retry succeeds")
	scene.free()
	_settled("a retry")

## MAIN MENU from a scene laid over a paused game: the menu loads unpaused and the rebirth still waits.
func _test_leaving_after_a_failed_write() -> void:
	_resume()
	var scene := _open_scene()
	var store: Store = GardenChapter.run._store
	_check(DirAccess.make_dir_absolute(store._staging_path) == OK, "block the write again")
	paused = true
	scene.finish()
	scene.menu_button.pressed.emit()
	_check(await _scene(PlaytestSession.MENU_SCENE) != null and not paused, "MAIN MENU leaves, unpaused")
	_unwritten("after leaving a failed write")
	_check(DirAccess.remove_absolute(store._staging_path) == OK, "unblock")
	scene.free()

## Esc, pad B and accept each skip once the first moment has passed (accept after a quiet moment). Esc runs on the real scene change, which
## leaves for the title menu.
func _test_skip_and_leave() -> void:
	for how: String in ["pad B", "Enter on SKIP", "Esc"]:
		_resume()
		var scene: Control
		if how == "Esc":
			change_scene_to_file(_scene_path)
			scene = await _scene(_scene_path) as Control
			if scene == null:
				return
			scene.set_process(false)
		else:
			scene = _open_scene()
		await process_frame
		await _skip_input(how)
		_check(not scene.done, how + " in the first moment is ignored")
		scene.advance(1.2)
		await _skip_input(how)
		if how == "Esc":
			var menu := await _scene(PlaytestSession.MENU_SCENE)
			_check(menu != null and menu.find_children("*", "CanvasLayer", true, false).all(
				func(n: Node) -> bool: return not n is AshResultsScreen), "Continue ends at the menu, without Results")
		else:
			_check(scene.done, how + " skips")
			scene.free()
		_settled(how)

## A click on SKIP in the first moment, then accept tapped without a pause, do not skip; a press after a pause does.
func _test_accidental_presses() -> void:
	_resume()
	var scene := _open_scene()
	await process_frame
	scene.skip_button.pressed.emit()
	_check(not scene.done, "SKIP clicked in the first moment is ignored")
	_unwritten("after that click")
	for i in 10:
		scene.advance(0.3)
		await _skip_input("Enter on SKIP")
	_check(not scene.done, "tapping accept does not skip")
	scene.advance(1.2)
	await _skip_input("Enter on SKIP")
	_check(scene.done, "a press after a pause skips")
	scene.free()
	_settled("a deliberate press")

func _skip_input(how: String) -> void:
	var events: Array[InputEvent] = []
	for pressed: bool in [true, false]:
		if how == "pad B":
			var button := InputEventJoypadButton.new()
			button.button_index = JOY_BUTTON_B
			button.pressed = pressed
			events.append(button)
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE if how == "Esc" else KEY_ENTER
			key.physical_keycode = key.keycode
			key.pressed = pressed
			events.append(key)
	for event: InputEvent in events:
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _scene(path: String) -> Node:
	for i in 240:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path and current_scene.is_node_ready():
			return current_scene
	_check(false, "scene %s loaded" % path)
	return null
