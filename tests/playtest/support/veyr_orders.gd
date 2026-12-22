extends SmokeBase
## All orders exercise the live parent scenes, receiver callbacks, gates and
## save-backed reload. Test fixture movement is in veyr_journey.gd.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")

func verify_orders(vault: bool) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	IsolatedUserConfig.begin("veyr_orders_" + str(vault))
	VeyrChapter.save_path = "user://veyr_orders_%d.cfg" % OS.get_process_id()
	for order in ["A", "B", "AB", "BA"]:
		_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Begin isolated chapter")
		if not await _order(order, vault):
			_check(false, "Incomplete route " + order)
			break
	await Journey.cleanup(self)
	DirAccess.remove_absolute(VeyrChapter.save_path)
	VeyrChapter.reset_opening()
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("VEYR_ORDERS vault=" + str(vault))

func _order(order: String, vault: bool) -> bool:
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	var map := current_scene
	var journey := Journey.new(self, map, _check)
	var state := VeyrChapter.run
	if not await journey.approach() or not await journey.branch(order[0]) or not await journey.court():
		return false
	_check(not state.chapter_complete and not state.has_soul_credit("Veyr.06.01"), "Heavy cannot complete the chapter")
	if order.length() == 2:
		if not await journey.branch(order[1], true):
			return false
		if not await journey.use("shortcut_winch"):
			return false
	if not await journey.use("map_exit"):
		return false
	await scene_changed
	map = current_scene
	journey = Journey.new(self, map, _check)
	_check(map.campaign_stage == 2, "Entered Map II by choice")
	if not await journey.forge(vault):
		return false
	var boss: Node = journey.route.field.boss
	if not is_instance_valid(boss):
		return false
	_check(boss.is_in_group("campaign_boss") and not map.results.visible, "Only Varkhan remains")
	boss.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light_1"})
	await _frames(5)
	_check(state.chapter_complete and state.has_entitlement(state.SEAL_I), "Subdual publishes seal before outro")
	journey.route._finish_outro()
	await _frames(5)
	var total := 34 + (8 if order.length() == 2 else 0) + (3 if vault else 0)
	_check(map.results.visible and map._last_summary.get("kills") == total, "Unique opponents including Varkhan")
	var disk := VeyrChapter.Run.new(VeyrChapter.save_path)
	_check(disk.load_save() == OK and disk.chapter_complete and disk.outro_seen
		and disk.cleared_groups.has("K") == vault and disk.cleared_groups == state.cleared_groups,
		"Reopening after the ending preserves the exact route")
	print("VEYR_ORDER ", order, " vault=", vault, " actors=", map._last_summary.get("kills"), " groups=", state.cleared_groups.size())
	return true
