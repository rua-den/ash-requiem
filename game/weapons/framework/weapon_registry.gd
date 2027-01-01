class_name WeaponRegistry
extends RefCounted
## Weapon lookup, ownership and the persisted 2-slot loadout (user://loadout.cfg).

const ALL := {
	&"katana": "res://game/weapons/katana/katana.tres",
	&"gauntlets": "res://game/weapons/gauntlets/gauntlets.tres",
	&"twin_blades": "res://game/weapons/twin_blades/twin_blades.tres",
	&"chain_whip": "res://game/weapons/chain_whip/chain_whip.tres",
	&"bow": "res://game/weapons/bow/bow.tres",
}
## The fallback weapon: guard pose, previews and default loadout slot 1.
const DEFAULT_ID := &"katana"
const DEFAULT_SLOTS: Array[StringName] = [DEFAULT_ID, &"gauntlets"]
const SECTION := "loadout"

static var config_path := "user://loadout.cfg"
## Tests may inject defs by id (checked before ALL).
static var overrides: Dictionary = {}
static var _cache: Dictionary = {}

static func is_available(id: StringName) -> bool:
	return overrides.has(id) or (ALL.has(id) and ResourceLoader.exists(String(ALL[id])))

## Merged status profile for an action's style_event across every weapon ({} when none declares one).
static func status_profile(style: String) -> Dictionary:
	for id in owned_ids():
		var def := get_def(id)
		if def != null and def.status_profiles.has(style):
			return def.status_profiles[style] as Dictionary
		var skills := AshSkillSet.for_weapon(def)
		if skills == null:
			continue
		for skill in skills.list():
			if skill != null and skill.status_profiles.has(style):
				return skill.status_profiles[style] as Dictionary
	return {}

static func get_def(id: StringName) -> WeaponDef:
	if overrides.has(id):
		return overrides[id] as WeaponDef
	if not is_available(id):
		return null
	if not _cache.has(id):
		_cache[id] = load(String(ALL[id])) as WeaponDef
	return _cache[id] as WeaponDef

## Every weapon the player owns (all of them for now), available in this build or not.
static func owned_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ALL.keys():
		out.append(StringName(id))
	for id in overrides.keys():
		if not out.has(StringName(id)):
			out.append(StringName(id))
	return out

## Owned weapons whose resources exist in this build (what the loadout picker offers).
static func available_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in owned_ids():
		if is_available(id):
			out.append(id)
	return out

static func clear_overrides() -> void:
	overrides.clear()

static func load_loadout() -> WeaponLoadout:
	var wanted: Array = DEFAULT_SLOTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(config_path) == OK and cfg.has_section_key(SECTION, "slots"):
		var saved: Variant = cfg.get_value(SECTION, "slots")
		if saved is Array and is_valid_loadout_ids(saved as Array):
			wanted = (saved as Array).duplicate()
	return build_loadout(wanted)

## Returns whether ids describe an owned, distinct one- or two-slot loadout.
## A single slot is intentional: it is useful for first runs and remains a valid
## bounded runtime loadout. Empty and over-capacity arrays are never accepted.
static func is_valid_loadout_ids(ids: Array) -> bool:
	if ids.is_empty() or ids.size() > 2:
		return false
	var seen: Dictionary = {}
	for raw_id in ids:
		var id := StringName(str(raw_id))
		if id == &"" or seen.has(id) or not is_available(id):
			return false
		seen[id] = true
	return true

## Resolves ids into a loadout, always bounded to two slots. Invalid or duplicate
## entries are skipped; an empty request uses the suggested default and fills it.
static func build_loadout(ids: Array) -> WeaponLoadout:
	var chosen: Array[WeaponDef] = []
	for id in ids:
		if chosen.size() >= 2:
			break
		_add_unique(chosen, get_def(StringName(str(id))))
	# Preserve an explicit one-slot choice. Only the no-choice/default path gets
	# a suggested second weapon, so a persisted single slot reloads identically.
	if ids.is_empty():
		for id in DEFAULT_SLOTS:
			_add_unique(chosen, get_def(id))
	if ids.is_empty() or chosen.is_empty():
		for id in available_ids():
			if chosen.size() >= 2:
				break
			_add_unique(chosen, get_def(id))
	while chosen.size() < 2:
		chosen.append(null)
	var loadout := WeaponLoadout.new()
	loadout.slots = chosen
	return loadout

static func _add_unique(list: Array[WeaponDef], def: WeaponDef) -> void:
	if def == null:
		return
	for existing in list:
		if existing.id == def.id:
			return
	list.append(def)

## Persists one or two distinct, available weapon ids. Returns false (and writes
## nothing) otherwise.
static func save_loadout(ids: Array) -> bool:
	if not is_valid_loadout_ids(ids):
		return false
	var cfg := ConfigFile.new()
	cfg.load(config_path)
	var stored: Array = [str(ids[0])]
	if ids.size() == 2:
		stored.append(str(ids[1]))
	cfg.set_value(SECTION, "slots", stored)
	return UserConfig.save(cfg, config_path) == OK
