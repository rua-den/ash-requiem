class_name VowRun
extends RefCounted
## The Vows chosen for the coming run, and the one place gameplay asks about them. Everything here is read-only
## and answers "no Vows" (neutral values, empty ids, unchanged hash) unless the skill tree flag is on and the mode
## is not Training, so the shipped flow and the tutorial never see a Vow.

## Picked in the pre-run Vow picker, kept for the game session (a restart keeps them, the main menu can change them).
static var picked: Array[StringName] = []

## Replaces the pick. Unknown and duplicate ids are dropped and the run limit is applied.
static func set_picked(ids: Array) -> void:
	picked.clear()
	for vow in VowSet.shared().pick(ids):
		picked.append(vow.id)

## The Vows that apply to this run: empty with the flag off, in Training (and so in the tutorial), or with no pick.
static func vows() -> Array[Vow]:
	if picked.is_empty() or not SkillRuntime.active():
		return []
	return VowSet.shared().pick(picked)

## Sorted ids of the active Vows (stable for the summary and the hash).
static func ids() -> Array[String]:
	var out: Array[String] = []
	for vow in vows():
		out.append(String(vow.id))
	out.sort()
	return out

## Cinder multiplier of the active Vows (1.0 with none), capped by the VowSet.
static func multiplier() -> float:
	return VowSet.shared().multiplier(vows())

## Movement speed factor of every enemy (Hastened Dead). 1.0 = unchanged.
static func enemy_speed_mult() -> float:
	return float(SkillApplier.vow_rules(vows()).get(&"enemy_speed_mult", 1.0))

## Wave in which the first elite must appear (Early Elite); 0 = no Vow, the authored schedule stands.
static func first_elite_wave() -> int:
	return int(SkillApplier.vow_rules(vows()).get(&"first_elite_wave", 0.0))

## The Vow part of the run's loadout key: "" with no Vows.
static func loadout_key() -> String:
	var list := ids()
	return "" if list.is_empty() else "vows:" + ",".join(list)

## Folds the Vows into the loadout hash a replay carries. With no Vows `base` comes back untouched, byte for byte.
static func loadout_hash(base: String) -> String:
	var key := loadout_key()
	return base if key == "" else (base + "|" + key).sha256_text()
