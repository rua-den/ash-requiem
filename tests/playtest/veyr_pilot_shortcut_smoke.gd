extends SmokeBase
## Native gates, movement and G input. Journey supplies the encounter clears for this route fixture.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const GATES: Array[String] = ["shortcut_gate", "shortcut_gate_court"]
const COURT_JUNCTION := Vector3(0, 5, -104)
const OPTIONAL_WINCH_OBJECTIVE := "Clear the court · Optional winch: shortcut back to fork"
const COURT_GUARD_OBJECTIVE := "Enter the northern court and clear the guard"

var _journey: Journey

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	IsolatedUserConfig.begin("veyr_pilot_shortcut")
	VeyrChapter.save_path = "user://veyr_pilot_shortcut_%d.cfg" % OS.get_process_id()
	await _early_shortcut("A", "B4")
	await _early_shortcut("B", "A4")
	await _late_shortcut()
	await Journey.cleanup(self)
	DirAccess.remove_absolute(VeyrChapter.save_path)
	IsolatedUserConfig.end()
	_finish("VEYR_PILOT_SHORTCUT")

func _early_shortcut(branch: String, reverse_group: String) -> void:
	if not await _fresh_approach():
		return
	var run: VeyrChapter.Run = _journey.route.run
	if branch == "A":
		if not await _journey.section(["A1", "A2", "B1", "B2", "B3"]):
			return
	await _journey.at("shortcut_winch")
	await _tap_g()
	_check(not run.court_open() and not run.open_court_shortcut() and not _journey.route._show("shortcut_winch")
		and not run.court_shortcut_open and _gates_match(false), branch + ": incomplete approaches cannot open either gate")
	_check(not _journey.route._objective().contains("Optional winch"),
		branch + ": incomplete and mixed approaches keep the optional winch out of the objective")
	if not await _journey.branch(branch):
		return
	_check(run.court_open() and run.checkpoint == "CPR" and not run.cleared_groups.has("04a"),
		branch + ": the complete approach opens the court at CPR")
	await _journey.at("CPR")
	_check(_journey.route._objective() == OPTIONAL_WINCH_OBJECTIVE and _journey.route._hint.text == OPTIONAL_WINCH_OBJECTIVE,
		branch + ": the pre-court objective offers the optional return winch away from its prompt")
	await _journey.enter("04a")
	await _journey.at("shortcut_winch")
	await _tap_g()
	_check(run.active_group == "04a" and not run.open_court_shortcut() and not _journey.route._show("shortcut_winch")
		and not run.court_shortcut_open and not _journey.route._labels["shortcut_winch"].visible,
		branch + ": the active court fight blocks the winch and hides its prompt")
	_check(_journey.route._hint.text == "Clear the watch   /   Northern Court",
		branch + ": the active court fight keeps its combat objective")
	_journey.route.field.retreat()
	await _journey.at("CPR")
	_set_g(true)
	await _frames(3)
	_check(not _journey.route.interact("shortcut_winch") and not run.court_shortcut_open,
		branch + ": an out-of-reach request cannot use the winch")
	await _journey.at("shortcut_winch")
	_check(AshCampaignInteract.held() and not run.court_shortcut_open and _gates_match(false),
		branch + ": walking in with G held leaves both gates shut")
	_check(_journey.route._labels["shortcut_winch"].visible and _journey.route._hint.text.contains("Open the shortcut"),
		branch + ": the idle winch is available before the first court clear")
	_set_g(false)
	await _frames(2)
	var before: Dictionary = run._snapshot()
	var save_before := FileAccess.get_file_as_bytes(VeyrChapter.save_path)
	if branch == "A":
		var staging: String = run._store._staging_path
		_check(DirAccess.make_dir_absolute(staging) == OK, "install the write fault in the isolated save")
		await _tap_g()
		_check(run.save_error != OK and run._snapshot() == before and _gates_match(false)
			and FileAccess.get_file_as_bytes(VeyrChapter.save_path) == save_before,
			"failed write rolls back the shortcut and preserves both colliders and the save bytes")
		_check(DirAccess.remove_absolute(staging) == OK, "remove the isolated write fault")
	await _tap_g()
	_check(run.court_shortcut_open and _gates_match(true), branch + ": fresh G opens both service-deck gates together")
	if not run.court_shortcut_open:
		return
	before["gates"]["shortcut"] = true
	_check(run._snapshot() == before and not _journey.route._labels["shortcut_winch"].visible,
		branch + ": the shortcut writes only its latch and dismisses its prompt")
	_check(_journey.route._hint.text == COURT_GUARD_OBJECTIVE,
		branch + ": the court guard objective returns after the shortcut opens")
	_check(run.group_state("04a") == "ready" and run.group_state("04c") == "locked"
		and not run.operate_court_winch() and run.group_state(reverse_group, true) == "locked"
		and not _journey.route._show("map_exit") and not run.change_map(2),
		branch + ": court fights, lift, reverse lane and Bellfoundry still require the original clears")
	await _walk_to(COURT_JUNCTION)
	await _walk_to(_journey.route.layout.point("CPR"))
	_check(run.active_group.is_empty() and run._snapshot() == before, branch + ": walking back starts no group or reward")
	var committed := FileAccess.get_file_as_bytes(VeyrChapter.save_path)
	VeyrChapter.reset_opening()
	_check(VeyrChapter.resume() and VeyrChapter.run != run, branch + ": a new run instance restores the save")
	await _arrive()
	var motor: AshPlayerMotor = _journey.arena.player.motor
	var cpr: Vector3 = _journey.route.layout.point("CPR")
	_check(_journey.route.run.retry_checkpoint() == "CPR" and _flat_distance(motor.global_position, cpr) < 0.1
		and _gates_match(true) and FileAccess.get_file_as_bytes(VeyrChapter.save_path) == committed,
		branch + ": cold retry spawns at CPR with both shortcut gates still open")
	await _walk_to(COURT_JUNCTION)
	_check(_journey.route.run.active_group.is_empty(), branch + ": the cold return to court starts no group")
	if branch == "A" and await _journey.court():
		_check(_journey.route._objective() == "Enter the Bellfoundry through the north arch",
			"the cleared-court objective offers only the arch once the shortcut is open")

func _late_shortcut() -> void:
	if not await _fresh_approach() or not await _journey.branch("B") or not await _journey.clear("04a"):
		return
	var run: VeyrChapter.Run = _journey.route.run
	_check(_journey.route._show("shortcut_winch") and _gates_match(false)
		and _journey.route._objective() == COURT_GUARD_OBJECTIVE,
		"clearing the first court group restores the guard objective while the shortcut remains available")
	if not await _journey.clear("04b") or not await _journey.use("court_winch") or not await _journey.clear("04c"):
		return
	_check(run.checkpoint == "CP1" and run.group_state("A4", true) == "ready" and run.change_map(2),
		"the original court heavy earns CP1, reverse entry and Bellfoundry access")
	_check(not run.open_court_shortcut() and not run.court_shortcut_open, "Map II cannot operate the Map I shortcut")
	_check(run.change_map(1) and _gates_match(false), "leaving the winch untouched keeps both gates shut")
	_check(_journey.route._objective() == "Open the shortcut or enter the Bellfoundry through the north arch",
		"the cleared-court objective still offers both routes when the shortcut is shut")
	await _journey.at("shortcut_winch")
	await _tap_g()
	_check(run.court_shortcut_open and _gates_match(true) and run.checkpoint == "CP1", "late G still opens the original gates")
	_check(_journey.route._objective() == "Enter the Bellfoundry through the north arch",
		"using the late winch also removes it from the guidance")

func _fresh_approach() -> bool:
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "begin an isolated fresh run")
	await _arrive()
	return await _journey.approach()

func _arrive() -> void:
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	await _frames(5)
	_journey = Journey.new(self, current_scene, _check)

func _gates_match(opened: bool) -> bool:
	for id: String in GATES:
		var gate: StaticBody3D = _journey.route.passages.get_node(id)
		if gate.visible == opened or gate.collision_layer != (0 if opened else 1):
			return false
	return true

func _walk_to(goal: Vector3) -> void:
	var bot := Bot.new(_journey.arena, _key)
	input_target = _journey.arena.player
	var motor: AshPlayerMotor = input_target.motor
	for tick in 1050:
		if _flat_distance(motor.global_position, goal) < 0.45:
			break
		bot.steer((goal - motor.global_position) * Vector3(1, 0, 1))
		await physics_frame
	bot.release()
	_check(_flat_distance(motor.global_position, goal) < 0.45 and motor.is_on_floor(),
		"native movement reaches %s with footing, from %s" % [goal, motor.global_position])

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return ((a - b) * Vector3(1, 0, 1)).length()

func _tap_g() -> void:
	_set_g(true)
	await _frames(3)
	_set_g(false)
	await _frames(2)

func _set_g(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_G
	event.physical_keycode = KEY_G
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
