extends "res://tests/tools/morthis_bot/morthis_bot.gd"
## First entry on an authentic I+reborn II test HOME. Never invokes either parent fixture writer or Replay.
const Guard := preload("res://tests/tools/part1_journey/chain_guard.gd")
var _all_beats: Array[int] = []

func _run() -> void:
	if not Guard.safe_outputs("morthis", _scratch, _out) or _weapon != "katana" or _reach != 0.0 or _profile != "standard" or _continue or not _pictures.is_empty():
		printerr("MORTHIS_CHAIN_REFUSED: need a marked test HOME, a new report and the standard kit."); quit(2); return
	await super()

func _isolate() -> void:
	super()
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	MorthisChapter.save_path = MorthisChapter.Run.DEFAULT_SAVE_PATH
	CampaignBook.test_garden_open = false
	CampaignBook.test_morthis_open = false

func _write_veyr() -> void:
	# Even a future accidental super-call must never fabricate the predecessor.
	_problem = "forbidden Veyr fixture writer"
	_check(false, _problem)
	quit(2)

func _write_garden() -> void:
	# Even a future accidental super-call must never fabricate the predecessor.
	_problem = "forbidden Garden fixture writer"
	_check(false, _problem)
	quit(2)

func _enter_chapter() -> bool:
	if not _check(Guard.native_paths(), "ordinary chapter filenames in a marked test HOME"): return await _abort()
	var first := VeyrRun.new(VeyrChapter.save_path)
	var prior := GardenChapter.peek()
	if not _check(first.load_save() == OK and first.chapter_complete and first.outro_seen and first.has_entitlement(VeyrRun.SEAL_I) and prior.save_error == OK and prior.has_entitlement(GardenChapter.Run.SEAL_II) and prior.chapter_complete and prior.kagari_reborn and not prior.rebirth_pending and not FileAccess.file_exists(MorthisChapter.save_path), "ordinary earned I+II, rebirth watched, no Morthis slot"): return await _abort()
	_veyr_sha = FileAccess.get_sha256(VeyrChapter.save_path)
	_morthis_sha = FileAccess.get_sha256(GardenChapter.save_path)
	if not _check(Guard.expected("expected_i", _veyr_sha) and Guard.expected("expected_ii", _morthis_sha), "I and II match supplied hashes"): return await _abort()
	if not _check(Guard.presentation_ready(MorthisChapter.ending_scene, &"BEATS", 14), "all fourteen imported Morthis ending beats can load before combat"): return await _abort()
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK: return await _abort()
	var m := await _chooser()
	var b: Button = m.get("morthis_continue_button") if m != null else null
	if not _check(b != null and b.is_visible_in_tree() and not b.disabled, "real Chapter III Continue is available, not Replay"): return await _abort()
	await _accept(b)
	await _enter_map()
	if not _check(_problem.is_empty() and is_instance_valid(_arena) and _arena.campaign_stage == 5, "normal title entered Morthis"): return await _abort()
	return true

func _interlude() -> bool:
	var layer: Node = _arena.get_node_or_null("Ending")
	if layer == null or _ending_seen or layer.get_child_count() == 0: return false
	_release_all()
	var card: Node = layer.get_child(0)
	for frame in 6000:
		if not is_instance_valid(card) or card.is_queued_for_deletion() or bool(card.get("done")): break
		var beat := int(card.get("beat"))
		if not _all_beats.has(beat): _all_beats.append(beat)
		await process_frame
	_ending_seen = true
	_ending_beats = _all_beats.size()
	for frame in 1200:
		if _arena.finished and _arena.results.visible: break
		await process_frame
	_check(_arena.finished and _arena.results.visible, "Morthis victory Results shown")
	return true

func _after_run(result: Dictionary) -> void:
	var saved := MorthisChapter.peek()
	var owner_script := saved.get_script() as GDScript
	var ack := str(owner_script.get_script_constant_map().get("ENDING_ACK", ""))
	_check(result.outcome == "VICTORY" and _all_beats == range(14) and saved.save_error == OK and saved.chapter_complete and not saved.ending_pending and saved.has_entitlement(MorthisRun.SEAL_III) and not ack.is_empty() and saved.has_entitlement(ack), "all 14 distinct beats watched, Seal III and durable ending acknowledgement")
	var entered_iv := false
	if is_instance_valid(_arena) and _arena.finished and _arena.results.visible and _failures.is_empty():
		var results: Node = _arena.results
		await _results_ready(results)
		var b: Button = results.get("bragor_button")
		if _check(b != null and b.is_visible_in_tree() and not b.disabled and "FOUNDRY" in b.text, "real Results offers the foundry"):
			await _accept(b)
			for frame in 1500:
				await process_frame
				if is_instance_valid(current_scene) and current_scene.get("ready_ok") == true and current_scene.get("campaign_stage") == 6:
					entered_iv = true; break
	_check(entered_iv, "actual III Results → IV stage, not just a CTA label")
	_check(not _veyr_sha.is_empty() and _veyr_sha == FileAccess.get_sha256(VeyrChapter.save_path) and not _morthis_sha.is_empty() and _morthis_sha == FileAccess.get_sha256(GardenChapter.save_path), "I and II bytes unchanged")
	result["seal"] = saved.has_entitlement(MorthisRun.SEAL_III) # Replace the base Garden report field.
	result["seal_iii"] = result.seal
	result["ending_ack"] = not ack.is_empty() and saved.has_entitlement(ack)
	result["journey_failures"] = _failures.duplicate()
	result["chain_verified"] = _failures.is_empty()
	result["i_digest"] = _veyr_sha
	result["ii_digest"] = _morthis_sha
	result["iii_digest"] = FileAccess.get_sha256(MorthisChapter.save_path) if saved.save_error == OK else ""
	result["ending_beats_observed"] = _all_beats.duplicate()
	result["entered_iv"] = entered_iv
	print("MORTHIS_CHAIN_RESULT ok=", result.chain_verified, " i=", result.i_digest," ii=",result.ii_digest," iii=",result.iii_digest," beats=",_all_beats," entered_iv=", entered_iv)

func _finish_run() -> void:
	await super()
	if not _failures.is_empty(): quit(1)
