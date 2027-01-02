extends RefCounted
## Campaign progression uses authored encounter IDs. The arena owns world positions,
## spawned nodes, telegraphs, and when a player crosses or operates a trigger.

const Store := preload("res://game/campaign/veyr/logic/run_store.gd")
const EncounterData := preload("res://game/campaign/veyr/logic/encounter_data.gd")
const DATA := preload("res://game/campaign/veyr/logic/encounter_data.tres")
const CHECKPOINTS: Array[String] = ["CP0", "CPR", "CP1", "CPX", "CP2"]
## What the screen calls them; the ids stay in saves and logs. CP1 is the arch between the two maps.
const CHECKPOINT_NAMES: Dictionary[String, String] = {
	"CP0": "Ash Field", "CPR": "Causeway Fork", "CP1": "Bellfoundry Gate",
	"CPX": "Cooled Forge", "CP2": "Red Door",
}
const BOSS_ACTOR := "Veyr.06.01"
const DEFAULT_SAVE_PATH := Store.DEFAULT_PATH
const SEAL_I := "Veyr.Seal.I"
const NEW_GAME_PLUS := "Veyr.NewGamePlus"
const CHEST_REWARDS: Dictionary[String, String] = {
	"T01": "Veyr.VesperForgeShard",
	"T02": "Veyr.CrackedBell",
	"T03": "Veyr.VaultSoul",
	"T04": "Veyr.AqueductMemory",
}
const CLOSED_GATES: Dictionary[String, bool] = {
	"bridge": false, "shortcut": false, "court_winch": false, "machine_stopped": false,
	"red_door": false, "vault": false, "wheel": false,
}
const OPENING_FILM_COUNT := 2

static var _last_attempt: int = 0

var run_id: String = ""
var current_map: int = 1
var checkpoint: String = ""
var opening_films: int = 0
var opening_complete: bool:
	get:
		return opening_films == OPENING_FILM_COUNT
var cleared_groups: Dictionary[String, bool] = {}
var opened_chests: Dictionary[String, bool] = {}
var chapter_complete: bool = false
var outro_seen: bool = false
var save_error: Error = OK
var bridge_open: bool:
	get:
		return _gates["bridge"]
var court_shortcut_open: bool:
	get:
		return _gates["shortcut"]
var court_winch_operated: bool:
	get:
		return _gates["court_winch"]
var machine_stopped: bool:
	get:
		return _gates["machine_stopped"]
var red_door_open: bool:
	get:
		return _gates["red_door"]
var vault_open: bool:
	get:
		return _gates["vault"]
var wheel_latched: bool:
	get:
		return _gates["wheel"]

var active_group: String = ""
var active_attempt: int = 0
var _spawned: Dictionary[String, bool] = {}
var _dead: Dictionary[String, bool] = {}
var _soul_credits: Dictionary[String, bool] = {}
var _entitlements: Dictionary[String, bool] = {}
var _gates: Dictionary[String, bool] = CLOSED_GATES.duplicate()
var _store: Store
var _r05_ally_available: bool

func _init(save_path: String = "", r05_ally_available: bool = false) -> void:
	_store = Store.new(save_path)
	_r05_ally_available = r05_ally_available
	run_id = _new_run_id()

func actors(group_id: String) -> Array[Dictionary]:
	return DATA.actor_list(group_id)

## Film numbers are 1 (Veyr) and 2 (Kane's awakening), viewed or skipped.
func mark_opening_film_seen(film: int) -> bool:
	if film < 1 or film > OPENING_FILM_COUNT or film > opening_films + 1:
		return false
	if film <= opening_films:
		return true
	var before: Dictionary = _snapshot()
	opening_films = film
	if opening_complete:
		_raise_checkpoint("CP0")
	return _commit(before)

func complete_opening() -> bool:
	if opening_complete:
		return true
	var before: Dictionary = _snapshot()
	opening_films = OPENING_FILM_COUNT
	_raise_checkpoint("CP0")
	return _commit(before)

func group_state(group_id: String, reverse: bool = false) -> String:
	if cleared_groups.has(group_id):
		return "cleared"
	if active_group == group_id and not active_group.is_empty():
		return "active"
	if not opening_complete or DATA.map_for(group_id) != current_map or not active_group.is_empty():
		return "locked"
	return "ready" if _requirements_met(group_id, reverse) else "locked"

func _requirements_met(group_id: String, reverse: bool) -> bool:
	if group_id in EncounterData.AQUEDUCT:
		return _branch_ready(EncounterData.AQUEDUCT, group_id, reverse)
	if group_id in EncounterData.WEIR:
		if (reverse or group_id == "B4") and not bridge_open:
			return false
		return _branch_ready(EncounterData.WEIR, group_id, reverse)
	match group_id:
		"01a":
			return true
		"04a":
			return court_open()
		"04c":
			return cleared_groups.has("04b") and court_winch_operated
		"05a":
			return cleared_groups.has("04c")
		"05c":
			return cleared_groups.has("05b") and machine_stopped
		"K":
			return cleared_groups.has("05d") and vault_open
		"06":
			return cleared_groups.has("05e") and red_door_open
	var route: Array[String] = EncounterData.START
	if group_id in EncounterData.COURT:
		route = EncounterData.COURT
	elif group_id in EncounterData.FOUNDRY:
		route = EncounterData.FOUNDRY
	var index: int = route.find(group_id)
	return index > 0 and cleared_groups.has(route[index - 1])

func _branch_ready(branch: Array[String], group_id: String, reverse: bool) -> bool:
	var index: int = branch.find(group_id)
	if reverse:
		return cleared_groups.has("04c") and (index == branch.size() - 1 or cleared_groups.has(branch[index + 1]))
	return cleared_groups.has("02b") and (index == 0 or cleared_groups.has(branch[index - 1]))

func court_open() -> bool:
	return cleared_groups.has("02b") and (_all_cleared(EncounterData.AQUEDUCT) or _all_cleared(EncounterData.WEIR))

func _all_cleared(groups: Array[String]) -> bool:
	for group_id: String in groups:
		if not cleared_groups.has(group_id):
			return false
	return true

## The arena passes direction from the player's actual approach, and calls this
## only when the player enters the encounter or deliberately invokes its trigger.
func activate(group_id: String, reverse: bool = false) -> bool:
	if group_state(group_id, reverse) != "ready":
		return false
	_last_attempt += 1
	active_attempt = _last_attempt
	active_group = group_id
	return true

## Marks an actor only once it has a live spawn. Late batches still count for clear.
func register_spawn(actor_id: String, attempt: int) -> bool:
	if active_group.is_empty() or attempt != active_attempt or _spawned.has(actor_id):
		return false
	for actor: Dictionary in DATA.groups[active_group]:
		if actor["id"] == actor_id:
			_spawned[actor_id] = true
			return true
	return false

## Only an actual combat death from the registered spawn enters this path.
## Despawn, retreat and fall recovery never submit deaths.
func record_death(actor_id: String, attempt: int) -> Dictionary:
	var result: Dictionary = {
		"accepted": false, "group_cleared": false, "soul_awarded": false,
		"boss_subdued": false, "seal_awarded": false, "error": OK,
	}
	if active_group.is_empty() or attempt != active_attempt or not _spawned.has(actor_id) or _dead.has(actor_id):
		return result
	var first_soul: bool = not _soul_credits.has(actor_id)
	var group_cleared: bool = _dead.size() + 1 == DATA.groups[active_group].size()
	var boss: bool = group_cleared and actor_id == BOSS_ACTOR
	var first_seal: bool = boss and not has_entitlement(SEAL_I)
	if first_soul or group_cleared:
		var before: Dictionary = _snapshot()
		_soul_credits[actor_id] = true
		if group_cleared:
			_mark_cleared(active_group)
		if not _commit(before):
			result["error"] = save_error
			return result
	_dead[actor_id] = true
	result["accepted"] = true
	result["soul_awarded"] = first_soul
	result["group_cleared"] = group_cleared
	result["boss_subdued"] = boss
	result["seal_awarded"] = first_seal
	# F6 preview also models a seal in memory, but cannot unlock a weapon in the saved campaign.
	if first_seal and not _store._path.is_empty():
		result["weapon_unlock"] = AshStoryArsenal.RULES.seal_weapons.get(SEAL_I, &"")
	if group_cleared:
		_end_attempt()
	return result

func _mark_cleared(group_id: String) -> void:
	cleared_groups[group_id] = true
	match group_id:
		"02b":
			_raise_checkpoint("CPR")
		"04c":
			_raise_checkpoint("CP1")
		"05e":
			_raise_checkpoint("CP2")
		"06":
			chapter_complete = true
			_entitlements[SEAL_I] = true

func retreat() -> bool:
	if active_group.is_empty():
		return false
	_end_attempt()
	return true

func _end_attempt() -> void:
	active_group = ""
	_spawned.clear()
	_dead.clear()

func _raise_checkpoint(id: String) -> void:
	if CHECKPOINTS.find(id) > CHECKPOINTS.find(checkpoint):
		checkpoint = id

## Retry uses the latest valid checkpoint on this map. The farthest chapter
## checkpoint remains available after traversing back to an earlier area.
func retry_checkpoint() -> String:
	retreat()
	return local_checkpoint()

## The station and garden consume the same durable seal, including on replay.
func exit_unlocked(destination: String) -> bool:
	return destination in ["station", "garden"] and has_entitlement(SEAL_I)

func local_checkpoint() -> String:
	if current_map == 2:
		if cleared_groups.has("05e"):
			return "CP2"
		if machine_stopped:
			return "CPX"
		return "CP1"
	if cleared_groups.has("04c"):
		return "CP1"
	if cleared_groups.has("02b"):
		return "CPR"
	return "CP0" if opening_complete else ""

func open_bridge(from_court: bool) -> bool:
	return _operate_gate("bridge", 1, "04c" if from_court else "B3")

func can_operate_court_shortcut() -> bool:
	return current_map == 1 and active_group.is_empty() and (court_open() or cleared_groups.has("04c"))

func open_court_shortcut() -> bool:
	if not can_operate_court_shortcut():
		return false
	return _operate_gate("shortcut", 1, "04c" if cleared_groups.has("04c") else "02b")

func operate_court_winch() -> bool:
	return _operate_gate("court_winch", 1, "04b")

func stop_machine() -> bool:
	return _operate_gate("machine_stopped", 2, "05b", "CPX")

func open_red_door() -> bool:
	return _operate_gate("red_door", 2, "05e")

func open_vault() -> bool:
	return _operate_gate("vault", 2, "05d")

func latch_wheel() -> bool:
	return _operate_gate("wheel", 1, "A3")

func _operate_gate(gate: String, map: int, requires: String, opens_checkpoint: String = "") -> bool:
	if current_map != map or not active_group.is_empty() or not cleared_groups.has(requires):
		return false
	if _gates[gate]:
		return true
	var before: Dictionary = _snapshot()
	_gates[gate] = true
	if not opens_checkpoint.is_empty():
		_raise_checkpoint(opens_checkpoint)
	return _commit(before)

func change_map(map: int) -> bool:
	if map not in [1, 2] or not active_group.is_empty():
		return false
	if map == current_map:
		return true
	if not cleared_groups.has("04c"):
		return false
	var before: Dictionary = _snapshot()
	current_map = map
	return _commit(before)

func can_open_chest(id: String) -> bool:
	if not active_group.is_empty() or opened_chests.has(id):
		return false
	match id:
		"T01", "T02":
			return current_map == 1 and cleared_groups.has("02b")
		"T03":
			return current_map == 2 and cleared_groups.has("K")
		"T04":
			return current_map == 1 and _r05_ally_available and wheel_latched
	return false

## The returned ID is a new durable entitlement. The chest can also open in a
## replay if its entitlement is already owned, in which case this returns "".
func open_chest(id: String) -> String:
	if not can_open_chest(id):
		return ""
	var before: Dictionary = _snapshot()
	var reward: String = CHEST_REWARDS[id]
	var already_owned: bool = has_entitlement(reward)
	_entitlements[reward] = true
	opened_chests[id] = true
	if not _commit(before) or already_owned:
		return ""
	return reward

func has_entitlement(id: String) -> bool:
	return _entitlements.has(id)

func has_soul_credit(actor_id: String) -> bool:
	return _soul_credits.has(actor_id)

func mark_outro_seen() -> bool:
	if not chapter_complete:
		return false
	if outro_seen:
		return true
	var before: Dictionary = _snapshot()
	outro_seen = true
	return _commit(before)

func load_save() -> Error:
	var record: Dictionary = _store.read()
	save_error = record["error"]
	if save_error != OK:
		return save_error
	var state: Dictionary = record["state"]
	if not _valid_snapshot(state):
		save_error = ERR_FILE_CORRUPT
		return save_error
	_restore(state)
	_end_attempt()
	return OK

## Only on the player's explicit choice, and only for a save that cannot be used.
func set_aside_unreadable_save() -> bool:
	if load_save() in [OK, ERR_FILE_NOT_FOUND]:
		return false
	save_error = _store.set_aside()
	return save_error == OK

## Replay begins a clean attempt ledger while retaining unique collection rights.
func start_new(new_game_plus: bool = false) -> bool:
	if new_game_plus and not has_entitlement(SEAL_I):
		return false
	var before: Dictionary = _snapshot()
	run_id = _new_run_id()
	current_map = 1
	checkpoint = ""
	opening_films = 0
	chapter_complete = false
	outro_seen = false
	_gates.assign(CLOSED_GATES)
	cleared_groups.clear()
	opened_chests.clear()
	_soul_credits.clear()
	if new_game_plus:
		_entitlements[NEW_GAME_PLUS] = true
	if not _commit(before, new_game_plus):
		return false
	_end_attempt()
	return true

func _snapshot() -> Dictionary:
	return {
		"run_id": run_id, "map": current_map, "checkpoint": checkpoint, "opening_films": opening_films,
		"chapter_complete": chapter_complete, "outro_seen": outro_seen, "gates": _gates.duplicate(),
		"cleared_groups": cleared_groups.duplicate(), "soul_credits": _soul_credits.duplicate(),
		"opened_chests": opened_chests.duplicate(), "entitlements": _entitlements.duplicate(),
	}

func _restore(state: Dictionary) -> void:
	run_id = state["run_id"]
	current_map = state["map"]
	checkpoint = state["checkpoint"]
	opening_films = state["opening_films"]
	chapter_complete = state["chapter_complete"]
	outro_seen = state["outro_seen"]
	_gates.assign(state["gates"])
	cleared_groups.assign(state["cleared_groups"])
	_soul_credits.assign(state["soul_credits"])
	opened_chests.assign(state["opened_chests"])
	_entitlements.assign(state["entitlements"])

func _commit(before: Dictionary, require_publication: bool = false) -> bool:
	save_error = _store.write(_snapshot(), require_publication)
	if save_error != OK:
		_restore(before)
	return save_error == OK

func _new_run_id() -> String:
	return "%d-%d-%d" % [Time.get_unix_time_from_system() * 1_000_000, OS.get_process_id(), Time.get_ticks_usec()]

func _valid_snapshot(state: Dictionary) -> bool:
	var allowed_types: Dictionary = {
		"run_id": TYPE_STRING, "map": TYPE_INT, "checkpoint": TYPE_STRING, "opening_films": TYPE_INT,
		"chapter_complete": TYPE_BOOL, "outro_seen": TYPE_BOOL, "gates": TYPE_DICTIONARY,
		"cleared_groups": TYPE_DICTIONARY, "soul_credits": TYPE_DICTIONARY, "opened_chests": TYPE_DICTIONARY,
		"entitlements": TYPE_DICTIONARY,
	}
	for key: String in allowed_types:
		if typeof(state.get(key)) != allowed_types[key]:
			return false
	if state["run_id"].is_empty() or state["map"] not in [1, 2] or state["opening_films"] not in [0, 1, 2]:
		return false
	var all_actor_ids: Array[String] = []
	for members: Array in DATA.groups.values():
		for actor: Dictionary in members:
			all_actor_ids.append(actor["id"])
	var gates: Dictionary = state["gates"]
	var cleared: Dictionary = state["cleared_groups"]
	var chests: Dictionary = state["opened_chests"]
	var entitlements: Dictionary = state["entitlements"]
	if gates.size() != CLOSED_GATES.size() or not _valid_keys(gates, CLOSED_GATES.keys(), false):
		return false
	if not _valid_keys(cleared, DATA.groups.keys()) or not _valid_keys(state["soul_credits"], all_actor_ids):
		return false
	if not _valid_keys(chests, CHEST_REWARDS.keys()) or not _valid_keys(entitlements, CHEST_REWARDS.values() + [SEAL_I, NEW_GAME_PLUS]):
		return false
	if entitlements.has(NEW_GAME_PLUS) and not entitlements.has(SEAL_I):
		return false
	for id: String in chests:
		if not entitlements.has(CHEST_REWARDS[id]):
			return false
	return _valid_progress(state)

func _valid_keys(values: Dictionary, allowed: Array, true_only: bool = true) -> bool:
	for id: Variant in values:
		if typeof(id) != TYPE_STRING or id not in allowed or typeof(values[id]) != TYPE_BOOL:
			return false
		if true_only and not values[id]:
			return false
	return true

func _valid_progress(state: Dictionary) -> bool:
	var cleared: Dictionary = state["cleared_groups"]
	var gates: Dictionary = state["gates"]
	var entitlements: Dictionary = state["entitlements"]
	var reached: String = ""
	if state["opening_films"] == OPENING_FILM_COUNT:
		reached = "CP0"
	elif not cleared.is_empty():
		return false
	if cleared.has("02b"):
		reached = "CPR"
	if cleared.has("04c"):
		reached = "CP1"
	if gates["machine_stopped"]:
		reached = "CPX"
	if cleared.has("05e"):
		reached = "CP2"
	if reached != state["checkpoint"] or (state["map"] == 2 and not cleared.has("04c")):
		return false
	if state["chapter_complete"] != cleared.has("06") or (state["outro_seen"] and not state["chapter_complete"]):
		return false
	return not state["chapter_complete"] or entitlements.has(SEAL_I)
