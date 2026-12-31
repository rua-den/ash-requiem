class_name AshArsenalRules
extends Resource
## The numbers and the reward table of the story arsenal. Data only: change arsenal_rules.tres, not code.

## Says how settled the values below are.
@export_multiline var note := ""
## Boss seal ID (seal_gate.gd IDS) -> weapon it unlocks in the campaign. A seal without a row unlocks no weapon.
@export var seal_weapons: Dictionary[String, StringName] = {}
## Mastery XP for one confirmed hit on one target.
@export var xp_per_hit := 1
## Total XP needed for Mastery rank 1, 2, ... of a weapon, ascending.
@export var rank_thresholds: PackedInt32Array = []

func rank_for(xp: int) -> int:
	var rank := 0
	for threshold in rank_thresholds:
		if xp >= threshold:
			rank += 1
	return rank
