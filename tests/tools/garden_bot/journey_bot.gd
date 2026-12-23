extends "res://tests/tools/garden_bot/garden_bot.gd"
## The whole way through the real menus and scenes: an unfinished-looking Veyr save that holds Seal I, Campaign ->
## Veyr CONTINUE -> outro -> Results -> CONTINUE TO THE GARDEN, maps III and IV fought with the player's own keys,
## the rebirth, Results, MAIN MENU and the chapter chooser. BOT NUMBERS, NOT HUMAN PLAY.
## Extra arguments (run_garden_bot.py --journey sets them):
##   rebirth=watch|skip|quit   quit closes the process during the rebirth
##   continue=1                the second process of a quit run: CONTINUE from the menu on the same scratch folder
##   die_in=<group>            stand still in that group until its enemies kill Kane, then press Results' RETRY

const VeyrRun := preload("res://game/campaign/veyr/logic/run.gd")

var _rebirth := "watch"
var _continue := false
var _die_in := ""
var _surrender := false
var _retried: Dictionary = {}
var _rebirth_seen: Array[int] = []
var _rebirth_done := false
var _veyr_sha := ""
var _steps: Array[String] = []
var _failures: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"rebirth": _rebirth = pair[1]
			"continue": _continue = pair[1] == "1"
			"die_in": _die_in = pair[1]
	super()


func _check(ok: bool, label: String) -> bool:
	_steps.append(("ok   " if ok else "FAIL ") + label)
	print("STEP ", _steps.back())
	if not ok:
		_failures.append(label)
	return ok


func _enter_chapter() -> bool:
	CampaignBook.test_garden_open = true  # GARDEN_OPEN stays false
	if _continue:
		await _continue_from_menu()
		return false
	_write_veyr()
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	var menu := await _scene(PlaytestSession.MENU_SCENE)
	if menu == null:
		return await _abort()
	await _accept(menu.get("campaign_button"))
	var veyr_continue: Button = menu.get("veyr_continue_button")
	if not _check(veyr_continue != null and veyr_continue.is_visible_in_tree() and not veyr_continue.disabled,
			"menu: Campaign opens the chooser with Veyr CONTINUE"):
		return await _abort()
	await _accept(veyr_continue)
	var veyr_arena: Node = null
	for i in 60 * 180:
		await physics_frame
		var scene := current_scene
		if scene != null and bool(scene.get("ready_ok")) and bool(scene.get("finished")) \
				and scene.get("results") != null and bool(scene.get("results").get("visible")):
			veyr_arena = scene
			break
	if not _check(veyr_arena != null, "Veyr outro ends on Results"):
		return await _abort()
	var results: Node = veyr_arena.get("results")
	var button: Button = results.get("garden_button")
	if not _check(button != null and button.visible, "Veyr Results offers CONTINUE TO THE GARDEN"):
		return await _abort()
	_veyr_sha = FileAccess.get_sha256(VeyrChapter.save_path)
	_store("veyr_sha.txt", _veyr_sha)
	await _results_ready(results)
	_arena = veyr_arena
	await _accept(button)
	await _enter_map()
	if not _check(_problem.is_empty() and int(_arena.get("campaign_stage")) == 3, "the button lands on map III"):
		return await _abort()
	return true


func _abort() -> bool:
	_problem = "journey: " + (_failures.back() if not _failures.is_empty() else "no main menu")
	_arena = null
	await _finish_run()
	return false


## Veyr beaten, outro not yet watched: the state from which CONTINUE leads to Veyr's Results.
func _write_veyr() -> void:
	var veyr: VeyrRun = VeyrRun.new(VeyrChapter.save_path)
	veyr.complete_opening()
	_veyr_clear(veyr, ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "04a", "04b"])
	veyr.operate_court_winch()
	_veyr_clear(veyr, ["04c"])
	veyr.change_map(2)
	_veyr_clear(veyr, ["05a", "05b"])
	veyr.stop_machine()
	_veyr_clear(veyr, ["05c", "05d", "05e"])
	veyr.open_red_door()
	_veyr_clear(veyr, ["06"])
	_check(veyr.chapter_complete and veyr.has_entitlement(VeyrRun.SEAL_I) and not FileAccess.file_exists(GardenChapter.save_path),
		"fixture: Veyr save holds Seal I, no Garden save")


func _veyr_clear(veyr: VeyrRun, groups: Array) -> void:
	for group: String in groups:
		veyr.activate(group)
		for actor: Dictionary in veyr.actors(group):
			veyr.register_spawn(actor["id"], veyr.active_attempt)
			veyr.record_death(actor["id"], veyr.active_attempt)


# ---------------------------------------------------------------- menus

func _scene(path: String) -> Node:
	for i in 1200:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path and current_scene.is_node_ready():
			for settle in 10:
				await process_frame
			return current_scene
	_check(false, "scene %s loads" % path)
	return null


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
		await process_frame


## Focus and Enter: the button's own handler does the rest.
func _accept(button: Button) -> void:
	if button == null or not button.is_visible_in_tree() or button.disabled:
		_check(false, "button %s can be pressed" % ("?" if button == null else button.text))
		return
	button.grab_focus()
	await process_frame
	await _key(KEY_ENTER)


## Results ignores a confirm for a moment, on the wall clock.
func _results_ready(results: Node) -> void:
	for i in 100000:
		if bool(results.call("accepting_input")):
			return
		await process_frame


func _chooser() -> Node:
	var menu := await _scene(PlaytestSession.MENU_SCENE)
	if menu != null:
		await _accept(menu.get("campaign_button"))
	return menu


func _check_complete(menu: Node, label: String) -> void:
	if menu == null:
		return
	var status: Label = menu.get("garden_status")
	var go: Button = menu.get("garden_continue_button")
	var again: Button = menu.get("garden_replay_button")
	_check(status != null and status.is_visible_in_tree() and status.text == "Complete",
		"%s: chooser shows the Garden Complete (%s)" % [label, "" if status == null else status.text])
	_check(go != null and go.disabled, label + ": Garden CONTINUE is not offered")
	_check(again != null and again.visible and not again.disabled, label + ": Garden REPLAY is offered")


# ---------------------------------------------------------------- rebirth

## Watches, skips or quits the scene; true once it is gone.
func _play_rebirth(scene: Node) -> void:
	_rebirth_seen.clear()
	var age := 0.0
	var pictured := false
	for i in 60 * 90:
		if not is_instance_valid(scene) or scene.is_queued_for_deletion() or bool(scene.get("done")):
			_rebirth_done = true
			break
		var beat := int(scene.get("beat"))
		if not _rebirth_seen.has(beat):
			_rebirth_seen.append(beat)
		if not _pictures.is_empty() and beat == 2 and float(scene.get("beat_time")) > 4.5 and not pictured:
			pictured = true
			await _picture("rebirth_hands")
			continue
		if _rebirth == "quit" and beat == 2:
			return
		if _rebirth == "skip" and age > 1.5:
			await _key(KEY_ESCAPE)
			_check(not is_instance_valid(scene) or scene.is_queued_for_deletion() or bool(scene.get("done")), "Esc skips the rebirth")
			_rebirth_done = true
			break
		await process_frame
		age += 1.0 / 60.0
		_tick += 1
	_check(_rebirth_done, "the rebirth ends (%s, beats %s)" % [_rebirth, str(_rebirth_seen)])


func _interlude() -> bool:
	var layer: Node = _arena.get_node_or_null("Rebirth")
	if layer == null or _rebirth_done or layer.get_child_count() == 0:
		return false
	_release_all()
	var scene := layer.get_child(0)
	_check(GardenChapter.peek().rebirth_pending, "the rebirth starts with the boss write holding it")
	await _play_rebirth(scene)
	if _rebirth == "quit" and not _rebirth_done:
		_quit_mid_rebirth()
		await process_frame
		await process_frame
		return true
	for i in 1200:
		await process_frame
		if bool(_arena.get("finished")) and bool(_arena.get("results").get("visible")):
			break
	_check(bool(_arena.get("finished")) and bool(_arena.get("results").get("visible")), "Results shows after the rebirth")
	return true


func _quit_mid_rebirth() -> void:
	var saved := GardenChapter.peek()
	_check(saved.rebirth_pending and not saved.kagari_reborn, "closing during the rebirth leaves it pending")
	_problem = "quit"
	var result := {"outcome": "QUIT", "seed": _seed, "branch": _branch, "profile": _profile, "sim_s": snappedf(_tick / 60.0, 0.1),
		"deaths": _deaths, "damage_total": snappedf(_damage_total, 0.1), "falls": _falls}
	_add_journey(result)
	_write(result)
	quit(0)
	_tick = RUN_LIMIT_TICKS  # the loop ends without writing again
	_quitting = true


var _quitting := false


func _continue_from_menu() -> void:
	_veyr_sha = FileAccess.get_file_as_string(_scratch.path_join("veyr_sha.txt"))
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	var menu := await _chooser()
	if menu != null:
		var status: Label = menu.get("garden_status")
		var again: Button = menu.get("garden_replay_button")
		_check(status != null and status.text == "Kagari's rebirth is waiting", "reopened: chooser says the rebirth is waiting")
		_check(again != null and again.disabled, "reopened: REPLAY waits for the rebirth")
		await _accept(menu.get("garden_continue_button"))
		var scene := await _scene(GardenChapter.rebirth_scene)
		if scene != null:
			await _play_rebirth(scene)
			_check(_rebirth_seen.front() == 0, "CONTINUE replays the rebirth from R01")
			_check_complete(await _chooser(), "after the continued rebirth")
	var result := {"outcome": "CONTINUED", "seed": _seed, "branch": _branch, "profile": _profile}
	_add_journey(result)
	_write(result)
	quit(0 if _failures.is_empty() else 1)


# ---------------------------------------------------------------- death and Retry

func _think() -> void:
	if not _die_in.is_empty() and not _retried.has("done") and _group == _die_in and _group_ticks > 30:
		if not _surrender:
			_surrender = true
			print("SURRENDER in %s: standing still until killed" % _die_in)
			_release_all()
		return
	super()


func _press_retry() -> void:
	_surrender = false
	var run: Variant = _route.run
	var checkpoint: String = run.local_checkpoint()
	var results: Node = _arena.get("results")
	for i in 1200:
		await process_frame
		if bool(results.get("visible")):
			break
	await _results_ready(results)
	var button: Button = results.get("retry_button")
	_check(button.text == "RETRY", "death shows Results with RETRY (checkpoint %s)" % checkpoint)
	if _group_before_death == _die_in:
		_retried["done"] = true
		_retried["checkpoint"] = checkpoint
	await _accept(button)


var _group_before_death := ""


func _die() -> void:
	_group_before_death = _group
	await super()
	if _arena != null and _problem.is_empty():
		var at: Vector3 = _route.layout.point(_route.run.local_checkpoint()) if _route.layout.points.has(_route.run.local_checkpoint()) else _player.motor.global_position
		_check(_player.motor.global_position.distance_to(at) < 4.0 and float(_player.get("health")) >= float(_player.get("max_health")),
			"Retry puts Kane at %s with full health" % _route.run.local_checkpoint())


# ---------------------------------------------------------------- end

func _finish_run() -> void:
	if _quitting:
		return
	await super()


func _after_run(result: Dictionary) -> void:
	if _arena != null and is_instance_valid(_arena) and bool(_arena.get("finished")):
		var results: Node = _arena.get("results")
		_check(results != null and bool(results.get("visible")), "final Results is up")
		await _results_ready(results)
		await _accept(results.get("menu_button"))
		var menu := await _chooser()
		_check_complete(menu, "after Results")
		if not _pictures.is_empty():
			await _picture("chooser_complete")
	if not _die_in.is_empty():
		_check(_retried.has("done"), "died in %s and retried" % _die_in)
	_add_journey(result)


func _add_journey(result: Dictionary) -> void:
	var saved := GardenChapter.peek()
	result["journey"] = _steps
	result["journey_failures"] = _failures
	result["rebirth"] = _rebirth
	result["rebirth_beats"] = _rebirth_seen
	result["retry"] = _retried
	result["veyr_same"] = not _veyr_sha.is_empty() and FileAccess.get_sha256(VeyrChapter.save_path) == _veyr_sha
	result["garden_save"] = {"error": saved.save_error, "map": saved.current_map, "chapter_complete": saved.chapter_complete,
		"rebirth_pending": saved.rebirth_pending, "kagari_reborn": saved.kagari_reborn, "companion_pending": saved.companion_pending,
		"seal_ii": saved.has_entitlement("Garden.Seal.II"), "cleared": saved.cleared_groups.size(), "chests": saved.opened_chests.keys()}


func _write(result: Dictionary) -> void:
	var file := FileAccess.open(_out, FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()


func _store(name: String, text: String) -> void:
	var file := FileAccess.open(_scratch.path_join(name), FileAccess.WRITE)
	file.store_string(text)
	file.close()
