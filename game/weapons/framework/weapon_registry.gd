class_name WeaponRegistry
extends RefCounted

const ALL := {
	&"katana": "res://game/weapons/katana/katana.tres",
	&"gauntlets": "res://game/weapons/gauntlets/gauntlets.tres",
	&"twin_blades": "res://game/weapons/twin_blades/twin_blades.tres",
	&"chain_whip": "res://game/weapons/chain_whip/chain_whip.tres",
}
const CONFIG_PATH := "user://loadout.cfg"
const DEFAULT_IDS: Array[StringName] = [&"katana", &"gauntlets"]

static func get_def(id: StringName) -> WeaponDef:
	var path: String = ALL.get(id, "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as WeaponDef

static func owned_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ALL:
		out.append(id)
	return out

static func load_loadout() -> WeaponLoadout:
	var ids: Array[StringName] = DEFAULT_IDS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		var saved: Array = cfg.get_value("loadout", "slots", [])
		if saved.size() == 2 and str(saved[0]) != str(saved[1]) and ALL.has(StringName(saved[0])) and ALL.has(StringName(saved[1])):
			ids = [StringName(saved[0]), StringName(saved[1])]
	var loadout := WeaponLoadout.new()
	for id in ids:
		var def := get_def(id)
		if def != null:
			loadout.slots.append(def)
	return loadout

static func save_loadout(ids: Array) -> bool:
	if ids.size() != 2 or str(ids[0]) == str(ids[1]):
		return false
	for id in ids:
		if not ALL.has(StringName(id)):
			return false
	var cfg := ConfigFile.new()
	cfg.set_value("loadout", "slots", [str(ids[0]), str(ids[1])])
	return cfg.save(CONFIG_PATH) == OK
