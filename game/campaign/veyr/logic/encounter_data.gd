extends Resource
## Runtime copy of the fixed R03 encounter IDs. UV points are reference data;
## each arena supplies the corresponding world-space markers.

const START: Array[String] = ["01a", "01b", "02a", "02b"]
const AQUEDUCT: Array[String] = ["A1", "A2", "A3", "A4"]
const WEIR: Array[String] = ["B1", "B2", "B3", "B4"]
const COURT: Array[String] = ["04a", "04b", "04c"]
const FOUNDRY: Array[String] = ["05a", "05b", "05c", "05d", "05e", "06"]
const VAULT := "K"
const KINDS: Array[String] = ["G", "C", "S", "H", "V", "A"]

@export var groups: Dictionary[String, Array] = {}
@export var landmarks: Dictionary[String, Array] = {}

func actor_list(group_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(groups.get(group_id, []))
	return result.duplicate(true)

func groups_on_map(map: int) -> Array[String]:
	var result: Array[String] = []
	match map:
		1:
			result.assign(START + AQUEDUCT + WEIR + COURT)
		2:
			result.assign(FOUNDRY + [VAULT])
	return result

func map_for(group_id: String) -> int:
	if group_id in START or group_id in AQUEDUCT or group_id in WEIR or group_id in COURT:
		return 1
	if group_id in FOUNDRY or group_id == VAULT:
		return 2
	return 0

## Run once alongside the arena's checks for marker presence and spawn scene availability.
func validate() -> String:
	var expected: Array[String] = groups_on_map(1)
	expected.append_array(groups_on_map(2))
	if expected.size() != groups.size():
		return "Encounter group count does not match the authored routes."
	var seen: Dictionary[String, bool] = {}
	for group_id: String in expected:
		var entries: Array = groups.get(group_id, [])
		if entries.is_empty() or entries.size() > 3:
			return "Encounter %s must have 1–3 actors." % group_id
		for i: int in entries.size():
			var actor: Dictionary = entries[i]
			var actor_id: String = actor.get("id", "")
			var kind: String = actor.get("kind", "")
			if actor_id != "Veyr.%s.%02d" % [group_id, i + 1] or seen.has(actor_id):
				return "Unexpected or duplicate actor ID %s in %s." % [actor_id, group_id]
			if kind not in KINDS or (kind == "V") != (group_id == "06"):
				return "Unexpected enemy kind %s for %s." % [kind, actor_id]
			seen[actor_id] = true
	return ""
