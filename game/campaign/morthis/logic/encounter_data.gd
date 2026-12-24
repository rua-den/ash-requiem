extends Resource
## The Morthis chapter's authored table: groups, waves, gates, chests and checkpoints. World positions are
## the arena's markers. Every unlock rule reads "after" (all cleared) and "after_any" (one cleared).

## Living: G grunt, C caster, S shield, R Chainbearer. Strung puppets: g grunt, p lancer.
## H holder (a caster whose fall drops the puppets of its group), M Morthis.
const KINDS: Array[String] = ["G", "C", "S", "R", "g", "p", "H", "M"]
const MAPS: Array[int] = [5]
const MAX_ACTORS := 5

## id -> {map, waves: [[kind]], after?, after_any?, attackers? (2), zone?, optional?, boss?}
@export var groups: Dictionary[String, Dictionary] = {}
## id -> {map, after}
@export var gates: Dictionary[String, Dictionary] = {}
## id -> {map, after, reward}
@export var chests: Dictionary[String, Dictionary] = {}
## Ordered: the last met entry of a map is where a retry starts. {id, map, after_any?}
@export var checkpoints: Array[Dictionary] = []
## map -> group that must be cleared before the map can be entered.
@export var map_entry: Dictionary[int, String] = {}

## What the screen calls a checkpoint; the id stays in saves and logs.
func checkpoint_name(id: String) -> String:
	for checkpoint: Dictionary in checkpoints:
		if checkpoint["id"] == id:
			return checkpoint["name"]
	return ""

## Actor IDs are Morthis.<group>.NN, numbered through the waves in authored order.
func actor_list(group_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var waves: Array = groups.get(group_id, {}).get("waves", [])
	for wave: int in waves.size():
		for kind: String in waves[wave]:
			result.append({"id": "Morthis.%s.%02d" % [group_id, result.size() + 1], "kind": kind, "wave": wave + 1})
	return result

func actor_ids() -> Array[String]:
	var result: Array[String] = []
	for group_id: String in groups:
		for actor: Dictionary in actor_list(group_id):
			result.append(actor["id"])
	return result

func groups_on_map(map: int) -> Array[String]:
	var result: Array[String] = []
	for group_id: String in groups:
		if groups[group_id]["map"] == map:
			result.append(group_id)
	return result

func map_for(group_id: String) -> int:
	return groups.get(group_id, {}).get("map", 0)

func is_boss(group_id: String) -> bool:
	return groups.get(group_id, {}).get("boss", false)

func boss_group() -> String:
	for group_id: String in groups:
		if is_boss(group_id):
			return group_id
	return ""

func met(rule: Dictionary, cleared: Dictionary) -> bool:
	for group_id: String in rule.get("after", []):
		if not cleared.has(group_id):
			return false
	var any: Array = rule.get("after_any", [])
	return any.is_empty() or any.any(func(group_id: String) -> bool: return cleared.has(group_id))

## Run once alongside the arena's checks for marker presence and spawn scene availability.
func validate() -> String:
	var bosses: int = 0
	for group_id: String in groups:
		var group: Dictionary = groups[group_id]
		var actors: Array[Dictionary] = actor_list(group_id)
		if group.get("map", 0) not in MAPS:
			return "Encounter %s is on no Morthis map." % group_id
		if actors.is_empty() or actors.size() > MAX_ACTORS or group["waves"].any(func(w: Array) -> bool: return w.is_empty()):
			return "Encounter %s must have 1-%d actors and no empty wave." % [group_id, MAX_ACTORS]
		for actor: Dictionary in actors:
			if actor["kind"] not in KINDS or (actor["kind"] == "M") != is_boss(group_id):
				return "Unexpected enemy kind %s in %s." % [actor["kind"], group_id]
		bosses += int(is_boss(group_id))
	if bosses != 1 or actor_list(boss_group()).size() != 1:
		return "Morthis needs exactly one boss group of one actor."
	var rules: Array = groups.values() + gates.values() + chests.values() + checkpoints
	for rule: Dictionary in rules:
		for group_id: String in rule.get("after", []) + rule.get("after_any", []):
			if not groups.has(group_id):
				return "Unknown required group %s." % group_id
	for map: int in map_entry:
		if not groups.has(map_entry[map]):
			return "Unknown map entry group %s." % map_entry[map]
	for map: int in MAPS:
		if not checkpoints.any(func(c: Dictionary) -> bool: return c["map"] == map and met(c, {})):
			return "Map %d has no entry checkpoint." % map
	return ""
