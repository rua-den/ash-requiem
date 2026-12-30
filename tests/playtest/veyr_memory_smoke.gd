extends "res://tests/playtest/garden_save_base.gd"
## Two separate real save slots. Drive the wheel and chest through Veyr's normal run API.
const MapRoute := preload("res://game/campaign/maps/campaign_map_route.gd")

func _overlap(ally: bool, reverse: bool) -> void:
	var route := MapRoute.new(null, 1)
	for id: String in ["T04", "wheel"]:
		route.layout.points[id] = MapRoute.Layout.CAUSEWAY_POINTS[id]
		route._labels[id] = Label3D.new()
	var overlap := Vector3(-23.72, 0, -70.85)
	var direction := "reverse" if reverse else "forward"
	_check(route._nearby(overlap) == "T04" and route._labels["T04"].visible, direction + " approach shows the locked Memory")
	_check(route.run.activate("A3", reverse), direction + " A3 starts with its authored requirements")
	_check(route._nearby(overlap).is_empty() and not route._labels["T04"].visible,
		direction + " active A3 hides Memory and leaves the combat objective alone")
	_check(not route.run.can_open_chest("T04") and not route.run.latch_wheel(), direction + " active A3 keeps the interaction gate")
	for actor: Dictionary in route.run.actors("A3"):
		route.run.register_spawn(actor.id, route.run.active_attempt)
		route.run.record_death(actor.id, route.run.active_attempt)
	_check(route._nearby(overlap) == "wheel", "usable wheel wins over closer locked Memory")
	_check(route._labels["wheel"].visible and not route._labels["T04"].visible,
		direction + " usable wheel is the only visible sign when both overlap")
	_check(route._nearby(Vector3(-22, 0, -70)) == "T04", "outside wheel range keep Memory explanation")
	_check(route._labels["T04"].visible and not route._labels["wheel"].visible,
		direction + " closer Memory regains the sign outside the wheel's reach")
	_check(("wheel" if ally else "Kagari") in route._interaction_name("T04"), "show actual missing condition")
	_check(route.run.latch_wheel() and route._nearby(overlap) == "T04", "latched wheel yields to Memory")
	_check((route._interaction_name("T04") == "Open Memory") == ally, "only offer an earned action")
	for label: Label3D in route._labels.values():
		label.free()
	route.layout.free()
	route.passages.free()

func _run() -> void:
	_setup("memory_return")
	var old_garden: String = GardenChapter.save_path
	var old_veyr: String = VeyrChapter.save_path
	GardenChapter.save_path = _save_path
	VeyrChapter.save_path = _veyr_path
	_check(CampaignBook.replay_saved_veyr(), "replay before Garden")
	var v: Veyr = VeyrChapter.run
	v.complete_opening()
	_veyr_clear(v, ["01a", "01b", "02a", "02b", "A1", "A2"])
	_overlap(false, false)
	_check(not v.can_open_chest("T04"), "the wheel is insufficient")
	var g: Run = _open()
	_clear_all(g, ["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
	g.change_map(4)
	_clear_all(g, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	_check(g.rebirth_pending and VeyrChapter.resume() and not VeyrChapter.run.can_open_chest("T04"), "pending rebirth is locked")
	_check(g.finish_rebirth(), "rebirth acknowledged")
	var digest: String = FileAccess.get_sha256(_save_path)
	_check(VeyrChapter.resume() and VeyrChapter.run.can_open_chest("T04"), "cold return with wheel and ally")
	_check(VeyrChapter.run.open_chest("T04") == Veyr.CHEST_REWARDS["T04"], "first Memory pays")
	_check(VeyrChapter.resume() and VeyrChapter.run.open_chest("T04").is_empty(), "cold duplicate cannot pay")
	_check(CampaignBook.replay_saved_veyr(), "saved replay keeps earned rewards")
	v = VeyrChapter.run
	v.complete_opening()
	_veyr_clear(v, ["01a", "01b", "02a", "02b", "B1", "B2", "B3"])
	_check(v.open_bridge(false), "Weir bridge gives access to the court")
	_veyr_clear(v, ["B4", "04a", "04b"])
	_check(v.operate_court_winch(), "Court winch grants access to the hammer lift")
	_veyr_clear(v, ["04c"])
	_check(v.activate("A4", true), "A4 is first from the court")
	for actor: Dictionary in v.actors("A4"):
		v.register_spawn(actor.id, v.active_attempt)
		v.record_death(actor.id, v.active_attempt)
	_check(not v.can_open_chest("T04"), "wheel required on replay")
	_overlap(true, true)
	_check(v.can_open_chest("T04"), "replay unlocked")
	_check(v.open_chest("T04").is_empty() and v.opened_chests.has("T04"), "replay visits but never pays twice")
	_check(FileAccess.get_sha256(_save_path) == digest, "Garden remains byte-identical")
	_store_text(_save_path, "[campaign]\nstate={}\n")
	_check(not VeyrChapter.saved_run()._r05_ally_available, "invalid Garden cannot grant Memory")
	VeyrChapter.save_path = old_veyr
	GardenChapter.save_path = old_garden
	CampaignBook.reset()
	_wipe()
	_finish("VEYR_MEMORY")
