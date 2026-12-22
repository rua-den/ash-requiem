extends SmokeBase

const Run := preload("res://game/campaign/veyr/logic/run.gd")
const Data := preload("res://game/campaign/veyr/logic/encounter_data.gd")
const SAVE_PATH := "user://veyr_logic_save_smoke.cfg"

func _run() -> void:
	var run: Run = Run.new(SAVE_PATH)
	_check(run.load_save() == ERR_FILE_NOT_FOUND, "first launch starts without a save")
	_check(not run.mark_opening_film_seen(2), "films persist in sequence")
	_check(run.mark_opening_film_seen(1), "first viewed or skipped film saves")
	var first_id: String = run.run_id
	run = _reload(false)
	_check(run.run_id == first_id and run.opening_films == 1 and not run.opening_complete, "closing between films resumes the second")
	_check(run.mark_opening_film_seen(2) and run.retry_checkpoint() == "CP0", "second film and CP0 commit together")
	run = _reload(false)
	_check(run.retry_checkpoint() == "CP0" and run.opening_complete, "retry preserves finished opening")
	for id: String in Data.START:
		_clear(run, id)
	run = _reload(false)
	_check(run.retry_checkpoint() == "CPR", "02b and CPR persist together")
	_test_chest_atomicity(run)

	_clear(run, "A1")
	_check(run.activate("A2"), "can start A2")
	var old_attempt: int = run.active_attempt
	var actor: String = "Veyr.A2.01"
	_check(run.register_spawn(actor, old_attempt), "first A2 guard spawned")
	var result: Dictionary = run.record_death(actor, old_attempt)
	_check(result["soul_awarded"] and not result["group_cleared"], "partial wave awards one soul")
	var pending: FileAccess = FileAccess.open(run._store._staging_path, FileAccess.WRITE)
	_check(pending != null, "can simulate quitting during staging")
	if pending != null:
		pending.store_string("[campaign]\nstate={")
		pending.close()
	run = _reload(false)
	_check(run.active_group.is_empty() and run.group_state("A2") == "ready", "partial group resets after quitting")
	_check(run.has_soul_credit(actor) and not run.cleared_groups.has("A2"), "interrupted write keeps the last allowed soul credit")
	_check(run.activate("A2") and run.register_spawn(actor, run.active_attempt), "retry respawns the same actor ID")
	_check(not run.record_death(actor, old_attempt)["accepted"], "death from previous attempt is stale after loading")
	result = run.record_death(actor, run.active_attempt)
	_check(result["accepted"] and not result["soul_awarded"], "replayed death skips duplicate soul")
	_check(run.retry_checkpoint() == "CPR" and run.active_group.is_empty(), "in-map retry clears active attempt only")
	_clear(run, "A2")
	_clear(run, "A3")
	_check(run.latch_wheel() and not run.can_open_chest("T04"), "T04 is locked without the R05 ally even after latching wheel")
	run = _reload(true)
	_check(run.wheel_latched and run.can_open_chest("T04"), "isolated R05 ally fixture may open T04")
	_check(run.open_chest("T04") == Run.CHEST_REWARDS["T04"], "R05 fixture receives memory once")
	_clear(run, "A4")
	_clear(run, "04a")
	_clear(run, "04b")
	run.operate_court_winch()
	_clear(run, "04c")
	_check(run.open_court_shortcut() and run.open_bridge(true), "court latches persist")
	_check(run.change_map(2), "map crossing commits")
	run = _reload(false)
	_check(run.current_map == 2 and run.retry_checkpoint() == "CP1", "quit during arch crossing loads correct map and safe entry")
	_check(run.bridge_open and run.court_shortcut_open and run.court_winch_operated, "court equipment survives the crossing")
	_clear(run, "05a")
	_clear(run, "05b")
	_block_write(run)
	_check(not run.stop_machine() and run.save_error != OK, "write failure reports failed machine stop")
	_check(not run.machine_stopped and run.checkpoint == "CP1", "machine stop and CPX roll back together")
	_unblock_write(run)
	_check(run.stop_machine() and run.checkpoint == "CPX", "machine stop can retry after error")
	run = _reload(false)
	_check(run.machine_stopped and run.retry_checkpoint() == "CPX", "retry on the cooled forge uses CPX")
	_clear(run, "05c")
	_clear(run, "05d")
	_check(run.open_vault() and run.activate("K"), "unlocked vault can start combat")
	run.retreat()
	_check(not run.can_open_chest("T03") and run.group_state("05e") == "ready", "vault retreat leaves exit ready and chest locked")
	_clear(run, "K")
	_check(run.open_chest("T03") == Run.CHEST_REWARDS["T03"], "vault Soul is an entitlement")
	_clear(run, "05e")
	run = _reload(false)
	_check(run.retry_checkpoint() == "CP2" and run.vault_open and run.opened_chests.has("T03"), "vault and CP2 persist")
	_check(run.change_map(1) and run.retry_checkpoint() == "CP1" and run.checkpoint == "CP2", "returning keeps farthest checkpoint")
	_check(run.change_map(2) and run.open_red_door(), "CP2 remains reachable and permits manual red door")
	_check(run.activate("06"), "Varkhan is enabled only at the open door")
	_check(run.retry_checkpoint() == "CP2" and run.red_door_open, "boss retry resets fight at CP2 and retains red door")
	_check(run.activate("06") and run.register_spawn(Run.BOSS_ACTOR, run.active_attempt), "boss retry can spawn Varkhan")
	_block_write(run)
	result = run.record_death(Run.BOSS_ACTOR, run.active_attempt)
	_check(not result["accepted"] and result["error"] != OK, "failed Varkhan settlement stays retryable")
	_check(not run.chapter_complete and not run.has_entitlement(Run.SEAL_I), "failed settlement grants no seal or completion")
	_unblock_write(run)
	result = run.record_death(Run.BOSS_ACTOR, run.active_attempt)
	_check(result["boss_subdued"] and result["seal_awarded"] and run.has_entitlement(Run.SEAL_I), "correct active Varkhan earns one Seal I")
	run = _reload(false)
	_check(run.chapter_complete and not run.outro_seen and run.has_entitlement(Run.SEAL_I), "seal commits before the outro")
	_check(run.exit_unlocked("station") and run.exit_unlocked("garden"), "both future exits before outro")
	_check(not run.record_death(Run.BOSS_ACTOR, old_attempt)["accepted"], "old death cannot grant a second seal")
	_check(run.mark_outro_seen(), "view or skip records the outro afterward")
	run = _reload(false)
	_check(run.outro_seen and run.chapter_complete, "saved chapter stays cleared after outro")
	_check(run.start_new() and run.run_id != first_id and not run.opening_complete, "replay creates a fresh run")
	run = _reload(false)
	_check(run.has_entitlement(Run.SEAL_I) and not run.chapter_complete, "replay retains ownership without auto-completing chapter")
	_check(run.exit_unlocked("station") and run.exit_unlocked("garden"), "permanent exit access")
	_check(not run.has_soul_credit(actor) and run.opened_chests.is_empty(), "replay resets attempt credits and individual chest state")
	run.complete_opening()
	for id: String in Data.START:
		_clear(run, id)
	_check(run.open_chest("T01").is_empty() and run.opened_chests.has("T01"), "replay can open T01 without a second durable reward")
	_finish("VEYR_LOGIC_SAVE")

func _reload(r05_ally: bool) -> Run:
	var run: Run = Run.new(SAVE_PATH, r05_ally)
	_check(run.load_save() == OK, "reload last committed Campaign state")
	return run

func _test_chest_atomicity(run: Run) -> void:
	_block_write(run)
	_check(run.can_open_chest("T01") and run.open_chest("T01").is_empty() and run.save_error != OK, "failed chest write has no award")
	_check(not run.opened_chests.has("T01") and not run.has_entitlement(Run.CHEST_REWARDS["T01"]), "chest state and entitlement both roll back")
	var reload: Run = _reload(false)
	_check(reload.can_open_chest("T01") and reload.checkpoint == "CPR", "previous save survives failed chest write")
	_unblock_write(run)
	_check(run.open_chest("T01") == Run.CHEST_REWARDS["T01"], "chest grants reward when write can retry")
	_check(run.open_chest("T01").is_empty(), "opened chest cannot assign reward twice")
	_check(run.open_chest("T02") == Run.CHEST_REWARDS["T02"], "T02 grants Cracked Bell entitlement")

func _block_write(run: Run) -> void:
	_check(DirAccess.make_dir_absolute(run._store._staging_path) == OK, "fixture blocks writing the staged file")

func _unblock_write(run: Run) -> void:
	_check(DirAccess.remove_absolute(run._store._staging_path) == OK, "fixture restores staged writes")

func _clear(run: Run, group_id: String) -> void:
	if not run.activate(group_id):
		_check(false, "%s enters in run order" % group_id)
		return
	for actor: Dictionary in run.actors(group_id):
		var id: String = actor["id"]
		_check(run.register_spawn(id, run.active_attempt), "%s registers" % id)
		_check(run.record_death(id, run.active_attempt)["accepted"], "%s commits" % id)
	_check(run.cleared_groups.has(group_id), "%s persists group clear" % group_id)
