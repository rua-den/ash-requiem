class_name AshCharacterStats
extends RefCounted
## Derived, read-only character sheet for the UI. Numbers come from CharacterDef (data/*.tres);
## ratings are 1..5, min-max normalised across the CharacterRegistry roster (flat metrics map to 3).
##
## Keys of for_character(def): id, display_name, epithet, lore, personality, max_health, move_speed_mps, damage_mult,
## dodge {distance_m, invuln_ticks, charges}, guard {perfect_ticks, perfect_seconds},
## ability {name, text, cooldown, has_ability}, passive {name, text}, ratings {vitality, mobility,
## defense, offense, complexity}.

const TICKS_PER_SECOND := 60.0
const RATING_KEYS: Array[String] = ["vitality", "mobility", "defense", "offense", "complexity"]

static func for_character(def: CharacterDef) -> Dictionary:
	var out: Dictionary = {
		"id": &"", "display_name": "", "epithet": "", "lore": "", "personality": "",
		"max_health": 0.0, "move_speed_mps": 0.0, "damage_mult": 1.0,
		"dodge": {"distance_m": 0.0, "invuln_ticks": 0, "charges": 0},
		"guard": {"perfect_ticks": 0, "perfect_seconds": 0.0},
		"ability": {"name": "", "text": "", "cooldown": 0.0, "has_ability": false},
		"passive": {"name": "", "text": ""},
		"ratings": {},
	}
	if def == null:
		for key in RATING_KEYS:
			(out["ratings"] as Dictionary)[key] = 3
		return out
	out["id"] = def.id
	out["display_name"] = def.display_name
	out["epithet"] = def.epithet
	out["lore"] = def.lore
	out["personality"] = def.personality
	out["max_health"] = def.max_health
	out["move_speed_mps"] = def.move_speed_mps
	out["damage_mult"] = def.damage_mult
	out["dodge"] = {"distance_m": def.dodge_distance_m, "invuln_ticks": def.dodge_invuln_ticks, "charges": def.dodge_charges}
	out["guard"] = {"perfect_ticks": def.perfect_guard_ticks, "perfect_seconds": float(def.perfect_guard_ticks) / TICKS_PER_SECOND}
	out["ability"] = {"name": def.ability_name, "text": def.ability_text, "cooldown": def.ability_cooldown, "has_ability": def.has_ability()}
	out["passive"] = {"name": def.passive_name, "text": def.passive_text}

	var raws: Dictionary = {}
	raws[def.id] = _raw(def)
	for other in CharacterRegistry.all():
		if other.id != def.id:
			raws[other.id] = _raw(other)
	var ratings: Dictionary = {}
	for key in RATING_KEYS:
		ratings[key] = _rate(raws, def.id, key)
	out["ratings"] = ratings
	return out

static func _raw(def: CharacterDef) -> Dictionary:
	var ability_rate := 10.0 / def.ability_cooldown if def.has_ability() else 0.0
	return {
		"vitality": def.max_health,
		"mobility": def.move_speed_mps + def.dodge_distance_m + 0.5 * float(def.dodge_charges) + 0.2 * float(def.dodge_invuln_ticks),
		"defense": float(def.perfect_guard_ticks) + float(def.dodge_invuln_ticks) + (2.0 if def.passive_text.to_lower().contains("restore") else 0.0),
		"offense": ability_rate + 10.0 * (def.damage_mult - 1.0) + (1.0 if def.ability_text.to_lower().contains("damage") else 0.0),
		"complexity": (2.0 if def.has_ability() else 0.0) + (1.0 if def.passive_name != "" else 0.0) + float(def.ability_text.length() + def.passive_text.length()) / 100.0,
	}

static func _rate(raws: Dictionary, id: StringName, key: String) -> int:
	var lo := INF
	var hi := -INF
	for k in raws:
		var v := float((raws[k] as Dictionary).get(key, 0.0))
		lo = minf(lo, v)
		hi = maxf(hi, v)
	if hi - lo < 0.000001:
		return 3
	var mine := float((raws[id] as Dictionary).get(key, 0.0))
	return clampi(int(round(1.0 + 4.0 * (mine - lo) / (hi - lo))), 1, 5)
