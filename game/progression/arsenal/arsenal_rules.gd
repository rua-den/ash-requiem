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
## Most Mastery XP one weapon can earn in one run (one arena, from entry to leaving).
@export var run_xp_cap := 120

## Boss seal ID -> weapon whose Skill B it teaches in the campaign.
@export var seal_techniques: Dictionary[String, StringName] = {}
## What Mastery rank 1, 2, ... gives a weapon: "skill_b", "a_plus", "b_plus" or "cooldown".
@export var technique_ladder: PackedStringArray = []
## Weapons that climb their own ladder instead.
@export var weapon_ladders: Dictionary[StringName, PackedStringArray] = {}
## Multiplies both skill cooldowns once the "cooldown" rank is reached.
@export var technique_cooldown_mult := 1.0

## Cinder price of weapon upgrade level 1, 2, ... Bought once, never refunded.
@export var upgrade_costs: PackedInt32Array = []
## The weapon's damage and skill cooldown multipliers AT upgrade level 1, 2, ... (not stacked between levels).
@export var upgrade_damage_mults: PackedFloat32Array = []
@export var upgrade_cooldown_mults: PackedFloat32Array = []
## Share of a skill node's price returned by a refund or respec, floored per node.
@export var respec_refund_permille := 1000

func ladder_of(weapon_id: StringName) -> PackedStringArray:
	return weapon_ladders.get(weapon_id, technique_ladder)

## What `weapon_id` has from Mastery at `rank`.
func techniques(weapon_id: StringName, rank: int) -> PackedStringArray:
	var ladder := ladder_of(weapon_id)
	return ladder.slice(0, clampi(rank, 0, ladder.size()))

## The boss seal that teaches the weapon's Skill B, "" when none does.
func technique_seal(weapon_id: StringName) -> String:
	for seal: String in seal_techniques:
		if seal_techniques[seal] == weapon_id:
			return seal
	return ""

func rank_for(xp: int) -> int:
	var rank := 0
	for threshold in rank_thresholds:
		if xp >= threshold:
			rank += 1
	return rank
