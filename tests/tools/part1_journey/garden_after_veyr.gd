extends "res://tests/tools/garden_bot/journey_bot.gd"
## The existing menu/keys/combat pilot, but NO synthetic Veyr setup and NO shortcut into a chapter.
const Guard := preload("res://tests/tools/part1_journey/chain_guard.gd")

func _run() -> void:
	if not Guard.safe_outputs("garden", _scratch, _out) or _weapon != "katana" or _reach != 0.0 or _profile != "standard" or _rebirth != "watch" or _continue or not _pictures.is_empty():
		printerr("GARDEN_CHAIN_REFUSED: use the marked test HOME, a new report, stock Vesper and watch the rebirth."); quit(2); return
	await super()

func _isolate() -> void:
	# Parent isolates ancillary equipment/settings. The campaign files stay at their real names inside the private HOME.
	super()
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	CampaignBook.test_garden_open = false
	CampaignBook.test_morthis_open = false

func _write_veyr() -> void:
	# Even a future accidental super-call must never fabricate the predecessor.
	_problem = "forbidden Veyr fixture writer"
	_check(false, _problem)
	quit(2)

func _enter_chapter() -> bool:
	if not _check(Guard.native_paths(), "ordinary chapter filenames in a marked test HOME"): return await _abort()
	var prior := VeyrRun.new(VeyrChapter.save_path)
	if not _check(prior.load_save() == OK and prior.chapter_complete and prior.outro_seen and prior.has_entitlement(VeyrRun.SEAL_I) and not FileAccess.file_exists(GardenChapter.save_path), "completed natural Seal I; no Garden file"): return await _abort()
	_veyr_sha = FileAccess.get_sha256(VeyrChapter.save_path)
	if not _check(Guard.expected("expected_i", _veyr_sha), "I digest matches supplied handoff"): return await _abort()
	if not _check(Guard.presentation_ready(GardenChapter.rebirth_scene, &"PLATES", 4), "R01–04 rebirth scene and all four imported textures can load; use normal editor --import on this worktree"): return await _abort()
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK: return await _abort()
	var m := await _chooser()
	var b: Button = m.get("garden_continue_button") if m != null else null
	if not _check(b != null and b.is_visible_in_tree() and not b.disabled, "actual Campaign chooser offers Garden Continue"): return await _abort()
	await _accept(b)
	await _enter_map()
	if not _check(_problem.is_empty() and is_instance_valid(_arena) and _arena.campaign_stage == 3, "normal title entered Garden map III"): return await _abort()
	return true

func _after_run(result: Dictionary) -> void:
	await super(result) # real Results → menu → Garden Complete; includes native rebirth beat observations
	var done := GardenChapter.peek()
	var same := not _veyr_sha.is_empty() and FileAccess.get_sha256(VeyrChapter.save_path) == _veyr_sha
	_check(result.outcome == "VICTORY" and done.save_error == OK and done.has_entitlement(GardenChapter.Run.SEAL_II) and done.chapter_complete and done.kagari_reborn and not done.rebirth_pending, "earned Seal II and completed rebirth")
	_check(_rebirth_seen == [0,1,2,3] and same, "all four rebirth beats observed and I bytes unchanged")
	result["journey_failures"] = _failures.duplicate()
	result["chain_verified"] = _failures.is_empty()
	result["i_digest"] = _veyr_sha
	result["ii_digest"] = FileAccess.get_sha256(GardenChapter.save_path) if done.save_error == OK else ""
	print("GARDEN_CHAIN_RESULT ok=", result.chain_verified, " i=", result.i_digest," ii=", result.ii_digest, " beats=", _rebirth_seen)

func _finish_run() -> void:
	await super()
	if not _failures.is_empty(): quit(1) # Combat victory alone is not a successful handoff.
