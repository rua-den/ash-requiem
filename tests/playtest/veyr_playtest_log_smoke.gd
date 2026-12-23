extends SmokeBase
## Campaign progression rows in the private log and the repo copy. Both sinks use a
## user:// fixture, so nothing reaches docs/playtests.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const FIELDS := {
	"interact": ["event", "id", "outcome", "pos", "t", "tick"],
	"group_start": ["event", "group", "reverse", "t", "tick"],
	"group_clear": ["event", "group", "reverse", "t", "tick"],
	"group_retreat": ["event", "group", "reverse", "t", "tick"],
	"checkpoint": ["event", "id", "t", "tick"],
}
var j: Journey
var _checkout := ""

func _run() -> void:
	var tag := "veyr_playtest_log_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var fixture := ProjectSettings.globalize_path("user://".path_join(tag))
	_checkout = fixture.path_join("checkout")
	DirAccess.make_dir_recursive_absolute(_checkout.path_join(".git"))
	var head := FileAccess.open(_checkout.path_join(".git/HEAD"), FileAccess.WRITE)
	head.store_line("ref: refs/heads/main")
	head.close()
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	IsolatedUserConfig.begin("veyr_playtest_log")
	PlaytestLogger.log_dir = fixture.path_join("raw")
	PlaytestLogger.repo_checkout_fixture = _checkout
	VeyrChapter.save_path = "user://veyr_playtest_log_%d.cfg" % OS.get_process_id()
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run")
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await _arrive()
	await _map_one()
	await _quit_map_one()
	DirAccess.remove_absolute(VeyrChapter.save_path)
	VeyrChapter.reset_opening()
	VeyrChapter.save_path = Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestLogger.repo_checkout_fixture = ""
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_erase(fixture)
	IsolatedUserConfig.end()
	_finish("VEYR_PLAYTEST_LOG_SMOKE")

func _map_one() -> void:
	var raw: String = current_scene.logger.log_path
	var repo := _checkout.path_join(current_scene.logger.repo_log_path)
	_check(current_scene.logger.repo_log_path.begins_with("docs/playtests/"), "Repo copy recording in the fixture")

	await j.enter("01a")
	await j.at("01a", Vector3.BACK * 9.0)
	_check(_story(repo) == ["group_start 01a false", "group_retreat 01a false"], "Start then retreat: %s" % [_story(repo)])

	# The same group ends and restarts between two observations.
	await j.enter("01a")
	var from := _story(repo).size()
	j.route.field.retreat()
	_check(j.route.run.activate("01a"), "Re-activate in the same tick")
	await _frames(2)
	_check(_story(repo).slice(from) == ["group_retreat 01a false", "group_start 01a false"],
		"Re-entry between observations: %s" % [_story(repo).slice(from)])
	j.route.field.retreat()
	await _frames(2)

	_check(not j.route.interact("court_winch"), "Winch refused before its fight")
	_check(_last(repo).get("id") == "court_winch" and _last(repo).get("outcome") == "refused", "Refusal is logged")

	from = _story(repo).size()
	await j.approach()
	var story := _story(repo).slice(from)
	_check(story.slice(0, 2) == ["group_start 01a false", "group_clear 01a false"]
		and story.slice(-3) == ["group_start 02b false", "group_clear 02b false", "checkpoint CPR"],
		"Clears, then the checkpoint they raise: %s" % [story])

	var store: Variant = j.route.run._store
	j.route.run._store = Run.Store.new("user://no_such_folder/veyr.cfg")
	# Walking to the chest crosses the aqueduct threshold; leave that fight first.
	await j.at("T01")
	j.route.field.retreat()
	await _frames(2)
	_check(not j.route.interact("T01"), "Chest cannot save")
	_check(_last(repo).get("id") == "T01" and _last(repo).get("outcome") == "save_failed", "Failed save is logged")
	j.route.run._store = store
	await j.use("T01")
	var row := _last(repo)
	var foot: Vector3 = current_scene.player.motor.global_position
	_check(row.get("id") == "T01" and row.get("outcome") == "ok" and row.get("pos", []).size() == 3
		and Vector3(row.pos[0], row.pos[1], row.pos[2]).distance_to(foot) < 0.1, "Success carries the player position")

	await j.branch("A")
	await j.court()
	_check(_story(repo).has("interact court_winch ok") and _story(repo).has("checkpoint CP1"), "Court winch and CP1")
	await j.use("bridge_winch")
	from = _story(repo).size()
	await j.clear("B4", true)
	_check(_story(repo).slice(from) == ["group_start B4 true", "group_clear B4 true"],
		"Reverse entry: %s" % [_story(repo).slice(from)])

	await j.use("map_exit")
	await scene_changed
	await _frames(5)
	j = Journey.new(self, current_scene, _check)
	_check(_story(repo).back() == "interact map_exit ok", "Map exit survives the scene change")
	_check_copy(raw, repo)
	_check(_run_results(raw) == ["map_cleared"], "Clearing map one ends its run as map_cleared: %s" % [_run_results(raw)])
	_check(_run_results(repo) == ["map_cleared"], "The repo copy says the same: %s" % [_run_results(repo)])
	await _map_two()

func _map_two() -> void:
	var raw: String = current_scene.logger.log_path
	var repo := _checkout.path_join(current_scene.logger.repo_log_path)
	await j.forge(false)
	_check(_story(repo).has("checkpoint CPX") and _story(repo).has("checkpoint CP2")
		and _story(repo).has("interact machine_stop ok") and _story(repo).has("interact red_door ok"),
		"Forge interactions and checkpoints")
	for i in 250:
		if not current_scene.grunts.is_empty():
			break
		await physics_frame
	_check(not current_scene.grunts.is_empty(), "Boss spawned")
	if current_scene.grunts.is_empty():
		return
	current_scene.grunts[0].get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "issen_true"})
	await _frames(3)
	# The outro stops advance() before it looks at the group again.
	_check(_story(repo).back() == "group_clear 06 false", "Boss clear is logged: %s" % [_story(repo).back()])
	# The live private log is buffered; the repo copy flushes every row.
	current_scene.logger._file.flush()
	_check_copy(raw, repo)

## Leaving map one any other way than through its exit is still a quit.
func _quit_map_one() -> void:
	await Journey.cleanup(self)
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Second run")
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await _arrive()
	var raw: String = current_scene.logger.log_path
	await Journey.cleanup(self)
	_check(_run_results(raw) == ["unfinished"], "Quitting map one stays unfinished: %s" % [_run_results(raw)])

func _run_results(path: String) -> Array:
	var results := []
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary and parsed.get("event") == "run_end":
			results.append(parsed.get("result"))
	return results

func _arrive() -> void:
	await scene_changed
	await _frames(5)
	j = Journey.new(self, current_scene, _check)

func _rows(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	while file != null and file.get_position() < file.get_length():
		var parsed: Variant = JSON.parse_string(file.get_line())
		if parsed is Dictionary and FIELDS.has(parsed.get("event")):
			rows.append(parsed)
	return rows

func _last(path: String) -> Dictionary:
	var rows := _rows(path)
	return {} if rows.is_empty() else rows.back()

## One readable line per progression row, without positions or timing.
func _story(path: String) -> Array:
	return _rows(path).map(_line)

func _line(row: Dictionary) -> String:
	if row.event == "interact":
		return "interact %s %s" % [row.id, row.outcome]
	if row.event == "checkpoint":
		return "checkpoint " + row.id
	return "%s %s %s" % [row.event, row.group, row.reverse]

func _check_copy(raw: String, repo: String) -> void:
	var exported := _rows(repo)
	_check(not exported.is_empty() and _story(repo) == _story(raw), "Repo copy keeps every progression row")
	var shaped := true
	var seen := {}
	for row in exported:
		var keys: Array = row.keys()
		keys.sort()
		shaped = shaped and keys == FIELDS[row.event]
		if not seen.has(row.event):
			seen[row.event] = true
			print("SAMPLE ", JSON.stringify(row))
	_check(shaped, "Progression rows carry only their own fields")

func _erase(path: String) -> void:
	for child: String in DirAccess.get_directories_at(path):
		_erase(path.path_join(child))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
