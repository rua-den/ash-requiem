extends RefCounted
## Campaign progression uses authored encounter IDs. The arena owns world positions,
## spawned nodes, telegraphs, and when a player crosses or operates a trigger.

const EncounterData := preload("res://game/campaign/veyr/logic/encounter_data.gd")
const DATA := preload("res://game/campaign/veyr/logic/encounter_data.tres")
const CHECKPOINTS: Array[String] = ["CP0", "CPR", "CP1", "CPX", "CP2"]
const BOSS_ACTOR := "Veyr.06.01"

var current_map: int = 1
var checkpoint: String = ""
var opening_complete: bool = false
var cleared_groups: Dictionary[String, bool] = {}
var bridge_open: bool = false
var court_shortcut_open: bool = false
var court_winch_operated: bool = false
var machine_stopped: bool = false
var red_door_open: bool = false
var chapter_complete: bool = false

var active_group: String = ""
var active_attempt: int = 0
var _spawned: Dictionary[String, bool] = {}
var _dead: Dictionary[String, bool] = {}
var _soul_credits: Dictionary[String, bool] = {}

func actors(group_id: String) -> Array[Dictionary]:
	return DATA.actor_list(group_id)

func complete_opening() -> bool:
	opening_complete = true
	_raise_checkpoint("CP0")
	return true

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
			return cleared_groups.has("05d")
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
	active_attempt += 1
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
		"boss_subdued": false, "error": OK,
	}
	if active_group.is_empty() or attempt != active_attempt or not _spawned.has(actor_id) or _dead.has(actor_id):
		return result
	var first_soul: bool = not _soul_credits.has(actor_id)
	if first_soul:
		_soul_credits[actor_id] = true
	_dead[actor_id] = true
	result["accepted"] = true
	result["soul_awarded"] = first_soul
	if _dead.size() != DATA.groups[active_group].size():
		return result
	result["group_cleared"] = true
	result["boss_subdued"] = actor_id == BOSS_ACTOR
	_mark_cleared(active_group)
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
	var prerequisite: String = "04c" if from_court else "B3"
	if current_map != 1 or not active_group.is_empty() or not cleared_groups.has(prerequisite):
		return false
	bridge_open = true
	return true

func open_court_shortcut() -> bool:
	if current_map != 1 or not active_group.is_empty() or not cleared_groups.has("04c"):
		return false
	court_shortcut_open = true
	return true

func operate_court_winch() -> bool:
	if current_map != 1 or not active_group.is_empty() or not cleared_groups.has("04b"):
		return false
	court_winch_operated = true
	return true

func stop_machine() -> bool:
	if current_map != 2 or not active_group.is_empty() or not cleared_groups.has("05b"):
		return false
	machine_stopped = true
	_raise_checkpoint("CPX")
	return true

func open_red_door() -> bool:
	if current_map != 2 or not active_group.is_empty() or not cleared_groups.has("05e"):
		return false
	red_door_open = true
	return true

func change_map(map: int) -> bool:
	if map not in [1, 2] or not active_group.is_empty():
		return false
	if map == current_map:
		return true
	if not cleared_groups.has("04c"):
		return false
	current_map = map
	return true
