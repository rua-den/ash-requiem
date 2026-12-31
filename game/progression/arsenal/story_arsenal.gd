class_name AshStoryArsenal
extends RefCounted
## Which weapons the campaign may use. Derived on every call from the boss seals the chapter saves already
## hold: nothing is stored, no save is written and the Combat Lab loadout (user://loadout.cfg) is not read.

const RULES: AshArsenalRules = preload("res://game/progression/arsenal/arsenal_rules.tres")
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")

## Vesper first (always available), then each unlocked weapon in seal order.
static func unlocked_weapons(earned: Array[String], rules: AshArsenalRules = RULES) -> Array[StringName]:
	var out: Array[StringName] = [WeaponRegistry.DEFAULT_ID]
	for seal in Gate.IDS:
		var id: StringName = rules.seal_weapons.get(seal, &"")
		if seal in earned and not out.has(id) and WeaponRegistry.is_available(id):
			out.append(id)
	return out

## The two story slots: Vesper plus the unlock of the latest seal. PROVISIONAL: there is no story picker yet.
static func slot_ids(earned: Array[String], rules: AshArsenalRules = RULES) -> Array[StringName]:
	var unlocked := unlocked_weapons(earned, rules)
	var ids: Array[StringName] = [unlocked[0]]
	if unlocked.size() > 1:
		ids.append(unlocked.back())
	return ids

## Cold-reads the eight chapter saves. An unreadable save earns nothing.
static func loadout() -> WeaponLoadout:
	return WeaponRegistry.build_loadout(slot_ids(Gate.inspect().earned))
