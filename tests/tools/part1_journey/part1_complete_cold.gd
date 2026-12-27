extends SceneTree
## New engine process after the manually ordered retreat and acknowledged epilogue.
## Reads the owner's normal chapter APIs only in a marked test HOME. Never presses Replay.

const GATE := "res://game/campaign/throne/logic/seal_gate.gd"
const THRONE := "res://game/campaign/throne/throne_chapter.gd"
const OWNERS := [
	"Veyr.Seal.I", "Garden.Seal.II", "Morthis.Seal.III", "Bragor.Seal.IV",
	"Nerissa.Seal.V", "Gharoth.Seal.VI", "Nocthar.Seal.VII", "Azrakar.Seal.VIII",
]
const SLOTS := [
	"veyr_r03.cfg", "garden_r01.cfg", "morthis_r01.cfg", "bragor_r01.cfg", "nerissa_r01.cfg",
	"gharoth_r01.cfg", "nocthar_r01.cfg", "azrakar_r01.cfg", "throne_r01.cfg",
]

func _initialize() -> void:
	call_deferred("_run")

func _fail(what: String) -> void:
	printerr("PART1_COLD_FAIL ", what)
	quit(1)

func _safe_home() -> bool:
	var h := OS.get_environment("ASH_PART1_TEST_HOME").simplify_path()
	return h.is_absolute_path() and h.length() > 10 and h == OS.get_environment("HOME").simplify_path() \
		and h == OS.get_environment("XDG_DATA_HOME").simplify_path() and OS.get_user_data_dir().simplify_path().begins_with(h + "/") \
		and FileAccess.file_exists(h.path_join(".ash-part1-test"))

func _digests() -> Dictionary:
	var read: Dictionary = {}
	for slot: String in SLOTS:
		var path := "user://" + slot
		if not FileAccess.file_exists(path): return {}
		var digest := FileAccess.get_sha256(path)
		if digest.length() != 64: return {}
		read[slot] = digest
	return read

func _run() -> void:
	if not _safe_home():
		_fail("requires a separately marked, isolated HOME"); return
	var before := _digests()
	if before.size() != SLOTS.size():
		_fail("requires nine already-earned ordinary test files, including the final one; no files will be created"); return
	if not ResourceLoader.exists(GATE) or not ResourceLoader.exists(THRONE):
		_fail("this product has no complete throne authority"); return
	var entry := str(ProjectSettings.get_setting("application/run/main_scene"))
	if change_scene_to_file(entry) != OK:
		_fail("F5 main scene unavailable"); return
	await scene_changed
	for _i in 12: await process_frame
	var menu := current_scene
	if menu == null or menu.scene_file_path != PlaytestSession.MENU_SCENE:
		_fail("not the real title"); return
	var btn: Button = menu.get("campaign_button") as Button
	if btn == null or btn.disabled or not btn.is_visible_in_tree():
		_fail("Campaign action missing"); return
	if not btn.has_focus():
		_fail("completed title must offer Campaign first"); return
	await process_frame
	if btn.get_viewport().gui_get_focus_owner() != btn:
		_fail("actual Campaign control cannot take focus"); return
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ENTER
		ev.physical_keycode = KEY_ENTER
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
	for _i in 12: await process_frame
	if current_scene != menu:
		_fail("completed profile auto-launched instead of the chooser"); return
	var rows: Dictionary = menu.get("_late_rows")
	var row: Dictionary = rows.get(&"throne_01", {})
	var status := row.get("status") as Label
	var replay := row.get("replay") as Button
	var resume := row.get("resume") as Button
	if status == null or not status.is_visible_in_tree() or status.text != "Part I complete · the Cradle is open":
		_fail("complete status not visible"); return
	if replay == null or replay.text != "REPLAY THE DUEL" or replay.disabled or not replay.is_visible_in_tree() or resume == null or not resume.disabled:
		_fail("expected deliberate duel Replay only; no implicit continuation"); return
	var scroll := menu.get("_chapter_scroll") as ScrollContainer
	if scroll == null or not replay.has_focus() or not scroll.get_global_rect().grow(0.5).encloses(replay.get_global_rect()):
		_fail("duel replay must be focused and fully visible after reopening"); return
	var gate: GDScript = load(GATE)
	var controller: GDScript = load(THRONE)
	var proof: Variant = gate.call("inspect")
	var last: Variant = controller.call("peek")
	if not proof.ready() or proof.earned != OWNERS:
		_fail("eight distinct named owners did not validate in canonical order"); return
	if last.save_error != OK or last.rooms != 5 or not last.chapter_complete or not last.part_i_complete or last.ending_pending \
			or not last.withdrawal_ordered or not last.cradle_released or not last.has_entitlement("Throne.PartI.Complete") or last.has_entitlement("Throne.Seal.IX"):
		_fail("durable withdrawal, Cradle release and completed epilogue do not agree"); return
	if before != _digests():
		_fail("opening the title/chooser or reading the nine owners changed a retained file"); return
	print("PART1_COLD_COMPLETE owners=", proof.earned, " rooms=5 withdraw=true cradle=true part_i=true no_ninth=true unchanged=9 status=", status.text, " replay=", replay.text, " final_sha256=", before["throne_r01.cfg"])
	quit(0)
