extends RefCounted
## Garden progression over authored encounter IDs (encounter_data.tres). The arena owns world
## positions, spawned nodes and triggers. Every change is one file write; a failed write restores
## memory, sets save_error and returns failure, and the same call can be made again.

const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const EncounterData := preload("res://game/campaign/garden/logic/encounter_data.gd")
const VeyrRun := preload("res://game/campaign/veyr/logic/run.gd")
const VeyrStore := preload("res://game/campaign/veyr/logic/run_store.gd")
const DATA := preload("res://game/campaign/garden/logic/encounter_data.tres")
const DEFAULT_SAVE_PATH := Store.DEFAULT_PATH
const SEAL_II := "Garden.Seal.II"
const FIRST_MAP := 3

var run_id: String = ""
var current_map: int = FIRST_MAP
var cleared_groups: Dictionary[String, bool] = {}
var opened_chests: Dictionary[String, bool] = {}
var chapter_complete: bool = false
## The boss is down and the rebirth scene has not been finished or skipped.
var rebirth_pending: bool = false
## These two and the entitlements survive a Garden Replay.
var kagari_reborn: bool = false
var companion_pending: bool = false
var save_error: Error = OK

var active_group: String = ""
var active_attempt: int = 0
var _spawned: Dictionary[String, bool] = {}
var _dead: Dictionary[String, bool] = {}
var _soul_credits: Dictionary[String, bool] = {}
var _entitlements: Dictionary[String, bool] = {}
var _gates: Dictionary[String, bool] = {}
var _store: Store
## Why writing is refused: a file that was never read, or could not be, is not overwritten.
var _blocked: Error = OK

static var _last_attempt: int = 0

## The chapter is offered when the Veyr save grants Seal I. Reads that file only.
static func unlocked(veyr_path: String = VeyrStore.DEFAULT_PATH) -> bool:
	# Veyr's reader compares its header without type checks, so a mistyped one is refused first.
	var cfg: ConfigFile = ConfigFile.new()
	if veyr_path.is_empty() or not FileAccess.file_exists(veyr_path) or cfg.load(veyr_path) != OK:
		return false
	if typeof(cfg.get_value(VeyrStore.SECTION, "schema", 0)) != TYPE_INT \
			or typeof(cfg.get_value(VeyrStore.SECTION, "revision", "")) != TYPE_STRING:
		return false
	var record: Dictionary = VeyrStore.new(veyr_path).read()
	if record["error"] != OK:
		return false
	var entitlements: Variant = record["state"].get("entitlements")
	if typeof(entitlements) != TYPE_DICTIONARY:
		return false
	var seal: Variant = entitlements.get(VeyrRun.SEAL_I)
	return typeof(seal) == TYPE_BOOL and seal

## An empty path keeps the run in memory only.
func _init(save_path: String = "") -> void:
	_store = Store.new(save_path)
	_blocked = OK if save_path.is_empty() else ERR_UNCONFIGURED
	_gates.assign(_closed_gates())
	run_id = _new_run_id()

## OK or ERR_FILE_NOT_FOUND leave the run usable. Any other error leaves memory and file as
## they were and refuses writes until set_aside_unreadable_save().
func load_save() -> Error:
	var record: Dictionary = _store.read()
	save_error = record["error"]
	if save_error == OK and not _valid_snapshot(record["state"]):
		save_error = ERR_FILE_CORRUPT
	_blocked = OK if save_error in [OK, ERR_FILE_NOT_FOUND] else save_error
	if save_error != OK:
		return save_error
	_restore(record["state"])
	_end_attempt()
	return OK

## For the player's explicit choice to start over: the unreadable file is renamed, not deleted.
func set_aside_unreadable_save() -> bool:
	if _blocked in [OK, ERR_UNCONFIGURED]:
		return false
	var source: String = _store.read().get("source", "")
	if source.is_empty():
		return false
	var kept: String = "%s.unreadable-%d-%d" % [source, Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	save_error = DirAccess.rename_absolute(source, kept)
	if save_error != OK:
		return false
	_blocked = OK
	return true

## New run and Replay. Seal II, chest rewards and Kagari's rebirth are kept.
func start_new() -> bool:
	if _blocked == ERR_UNCONFIGURED:
		load_save()
	var before: Dictionary = _snapshot()
	run_id = _new_run_id()
	current_map = FIRST_MAP
	chapter_complete = false
	rebirth_pending = false
	_gates.assign(_closed_gates())
	cleared_groups.clear()
	opened_chests.clear()
	_soul_credits.clear()
	if not _commit(before):
		return false
	_end_attempt()
	return true

## Entries are {id, kind, wave}.
func actors(group_id: String) -> Array[Dictionary]:
	return DATA.actor_list(group_id)

func group_state(group_id: String) -> String:
	if cleared_groups.has(group_id):
		return "cleared"
	if not active_group.is_empty():
		return "active" if active_group == group_id else "locked"
	if DATA.map_for(group_id) != current_map or not DATA.met(DATA.groups[group_id], cleared_groups):
		return "locked"
	return "ready"

func activate(group_id: String) -> bool:
	if group_state(group_id) != "ready":
		return false
	_last_attempt += 1
	active_attempt = _last_attempt
	active_group = group_id
	return true

## Marks an actor only once it has a live spawn.
func register_spawn(actor_id: String, attempt: int) -> bool:
	if active_group.is_empty() or attempt != active_attempt or _spawned.has(actor_id):
		return false
	for actor: Dictionary in actors(active_group):
		if actor["id"] == actor_id:
			_spawned[actor_id] = true
			return true
	return false

## Lowest wave of the active group with someone still standing; 0 when no group is active.
func active_wave() -> int:
	if not active_group.is_empty():
		for actor: Dictionary in actors(active_group):
			if not _dead.has(actor["id"]):
				return actor["wave"]
	return 0

## Only a death of the registered spawn enters here; despawn, retreat and fall recovery do not.
## self_burst: a burster that blew itself up counts as down but keeps its soul unclaimed.
## When "error" is not OK nothing changed: call again with the same arguments.
func record_death(actor_id: String, attempt: int, self_burst: bool = false) -> Dictionary:
	var result: Dictionary = {
		"accepted": false, "group_cleared": false, "next_wave": 0, "soul_awarded": false,
		"boss_subdued": false, "seal_awarded": false, "error": OK,
	}
	if active_group.is_empty() or attempt != active_attempt or not _spawned.has(actor_id) or _dead.has(actor_id):
		return result
	var wave: int = active_wave()
	var first_soul: bool = not self_burst and not _soul_credits.has(actor_id)
	var group_cleared: bool = _dead.size() + 1 == actors(active_group).size()
	var boss: bool = group_cleared and DATA.is_boss(active_group)
	var first_seal: bool = boss and not has_entitlement(SEAL_II)
	if first_soul or group_cleared:
		var before: Dictionary = _snapshot()
		if first_soul:
			_soul_credits[actor_id] = true
		if group_cleared:
			cleared_groups[active_group] = true
		if boss:
			_entitlements[SEAL_II] = true
			chapter_complete = true
			rebirth_pending = true
		if not _commit(before):
			result["error"] = save_error
			return result
	_dead[actor_id] = true
	result["accepted"] = true
	result["soul_awarded"] = first_soul
	result["group_cleared"] = group_cleared
	result["boss_subdued"] = boss
	result["seal_awarded"] = first_seal
	if group_cleared:
		_end_attempt()
	elif active_wave() > wave:
		result["next_wave"] = active_wave()
	return result

func retreat() -> bool:
	if active_group.is_empty():
		return false
	_end_attempt()
	return true

## Derived from the map and what is cleared, so it can never disagree with them.
func local_checkpoint() -> String:
	var reached: String = ""
	for checkpoint: Dictionary in DATA.checkpoints:
		if checkpoint["map"] == current_map and DATA.met(checkpoint, cleared_groups):
			reached = checkpoint["id"]
	return reached

func retry_checkpoint() -> String:
	retreat()
	return local_checkpoint()

func change_map(map: int) -> bool:
	if map not in EncounterData.MAPS or not active_group.is_empty():
		return false
	if map == current_map:
		return true
	if not _map_open(map, cleared_groups):
		return false
	var before: Dictionary = _snapshot()
	current_map = map
	return _commit(before)

func gate_open(id: String) -> bool:
	return _gates.get(id, false)

## The pool winch is gate "winch".
func open_gate(id: String) -> bool:
	var gate: Dictionary = DATA.gates.get(id, {})
	if gate.is_empty() or gate["map"] != current_map or not active_group.is_empty() or not DATA.met(gate, cleared_groups):
		return false
	if _gates[id]:
		return true
	var before: Dictionary = _snapshot()
	_gates[id] = true
	return _commit(before)

func can_open_chest(id: String) -> bool:
	var chest: Dictionary = DATA.chests.get(id, {})
	return not chest.is_empty() and active_group.is_empty() and not opened_chests.has(id) \
		and chest["map"] == current_map and DATA.met(chest, cleared_groups)

## Returns the reward only when it is newly owned. "" also means a failed write (save_error)
## or a reward already owned from an earlier run; opened_chests tells them apart.
func open_chest(id: String) -> String:
	if not can_open_chest(id):
		return ""
	var before: Dictionary = _snapshot()
	var reward: String = DATA.chests[id]["reward"]
	var already_owned: bool = has_entitlement(reward)
	_entitlements[reward] = true
	opened_chests[id] = true
	if not _commit(before) or already_owned:
		return ""
	return reward

## The rebirth scene was watched or skipped.
func finish_rebirth() -> bool:
	if not chapter_complete:
		return false
	if not rebirth_pending:
		return true
	var before: Dictionary = _snapshot()
	rebirth_pending = false
	kagari_reborn = true
	companion_pending = true
	return _commit(before)

func has_entitlement(id: String) -> bool:
	return _entitlements.has(id)

func has_soul_credit(actor_id: String) -> bool:
	return _soul_credits.has(actor_id)

func _end_attempt() -> void:
	active_group = ""
	_spawned.clear()
	_dead.clear()

func _map_open(map: int, cleared: Dictionary) -> bool:
	return not DATA.map_entry.has(map) or cleared.has(DATA.map_entry[map])

func _closed_gates() -> Dictionary[String, bool]:
	var result: Dictionary[String, bool] = {}
	for id: String in DATA.gates:
		result[id] = false
	return result

func _snapshot() -> Dictionary:
	return {
		"run_id": run_id, "map": current_map, "chapter_complete": chapter_complete,
		"rebirth_pending": rebirth_pending, "kagari_reborn": kagari_reborn,
		"companion_pending": companion_pending, "gates": _gates.duplicate(),
		"cleared_groups": cleared_groups.duplicate(), "soul_credits": _soul_credits.duplicate(),
		"opened_chests": opened_chests.duplicate(), "entitlements": _entitlements.duplicate(),
	}

func _restore(state: Dictionary) -> void:
	run_id = state["run_id"]
	current_map = state["map"]
	chapter_complete = state["chapter_complete"]
	rebirth_pending = state["rebirth_pending"]
	kagari_reborn = state["kagari_reborn"]
	companion_pending = state["companion_pending"]
	_gates.assign(state["gates"])
	cleared_groups.assign(state["cleared_groups"])
	_soul_credits.assign(state["soul_credits"])
	opened_chests.assign(state["opened_chests"])
	_entitlements.assign(state["entitlements"])

func _commit(before: Dictionary) -> bool:
	save_error = _blocked if _blocked != OK else _store.write(_snapshot())
	if save_error != OK:
		_restore(before)
	return save_error == OK

func _new_run_id() -> String:
	return "%d-%d-%d" % [Time.get_unix_time_from_system() * 1_000_000, OS.get_process_id(), Time.get_ticks_usec()]

func _valid_snapshot(state: Dictionary) -> bool:
	var types: Dictionary = {
		"run_id": TYPE_STRING, "map": TYPE_INT, "chapter_complete": TYPE_BOOL,
		"rebirth_pending": TYPE_BOOL, "kagari_reborn": TYPE_BOOL, "companion_pending": TYPE_BOOL,
		"gates": TYPE_DICTIONARY, "cleared_groups": TYPE_DICTIONARY, "soul_credits": TYPE_DICTIONARY,
		"opened_chests": TYPE_DICTIONARY, "entitlements": TYPE_DICTIONARY,
	}
	for key: String in types:
		if typeof(state.get(key)) != types[key]:
			return false
	if state["run_id"].is_empty() or state["map"] not in EncounterData.MAPS:
		return false
	var rewards: Array = [SEAL_II]
	for chest: Dictionary in DATA.chests.values():
		rewards.append(chest["reward"])
	var gates: Dictionary = state["gates"]
	if gates.size() != DATA.gates.size() or not _valid_keys(gates, DATA.gates.keys(), false):
		return false
	return _valid_keys(state["cleared_groups"], DATA.groups.keys()) \
		and _valid_keys(state["soul_credits"], DATA.actor_ids()) \
		and _valid_keys(state["opened_chests"], DATA.chests.keys()) \
		and _valid_keys(state["entitlements"], rewards) \
		and _valid_progress(state)

func _valid_keys(values: Dictionary, allowed: Array, true_only: bool = true) -> bool:
	for id: Variant in values:
		if typeof(id) != TYPE_STRING or id not in allowed or typeof(values[id]) != TYPE_BOOL:
			return false
		if true_only and not values[id]:
			return false
	return true

## Refuses a state no sequence of calls can produce.
func _valid_progress(state: Dictionary) -> bool:
	var cleared: Dictionary = state["cleared_groups"]
	var entitlements: Dictionary = state["entitlements"]
	if not _map_open(state["map"], cleared):
		return false
	for id: String in cleared:
		if not _map_open(DATA.map_for(id), cleared) or not DATA.met(DATA.groups[id], cleared):
			return false
	for id: String in state["gates"]:
		if state["gates"][id] and not DATA.met(DATA.gates[id], cleared):
			return false
	for id: String in state["opened_chests"]:
		if not DATA.met(DATA.chests[id], cleared) or not entitlements.has(DATA.chests[id]["reward"]):
			return false
	var complete: bool = state["chapter_complete"]
	if complete != cleared.has(DATA.boss_group()) or (state["rebirth_pending"] and not complete):
		return false
	if complete and not (entitlements.has(SEAL_II) and (state["rebirth_pending"] or state["kagari_reborn"])):
		return false
	if state["kagari_reborn"] and not entitlements.has(SEAL_II):
		return false
	return state["kagari_reborn"] or not state["companion_pending"]
