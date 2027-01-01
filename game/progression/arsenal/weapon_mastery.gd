class_name AshWeaponMastery
extends RefCounted
## Persistent Mastery XP per weapon id, in a versioned ConfigFile. A missing or corrupt file loads empty;
## a corrupt one is kept as <path>.corrupt before the first write over it. A file from a newer build also
## loads empty and is never written. Separate from the skill tree's per-Style Mastery.

const VERSION := 1
const SECTION := "mastery"
const DEFAULT_PATH := "user://weapon_mastery.cfg"

static var save_path := DEFAULT_PATH

var xp: Dictionary[StringName, int] = {}
var _path := ""
var _corrupt := false
var _newer := false

static func load_saved(path: String = "") -> AshWeaponMastery:
	var store := AshWeaponMastery.new()
	store._path = path if path != "" else save_path
	if not FileAccess.file_exists(store._path):
		return store
	var cfg := ConfigFile.new()
	var version: Variant = null
	if cfg.load(store._path) == OK:
		version = cfg.get_value(SECTION, "version", null)
	var table: Variant = cfg.get_value(SECTION, "xp", null) if typeof(version) == TYPE_INT else null
	if typeof(version) == TYPE_INT and int(version) > VERSION:
		store._newer = true
	elif typeof(table) != TYPE_DICTIONARY or int(version) != VERSION:
		store._corrupt = true
	else:
		for key: Variant in (table as Dictionary):
			var value: Variant = (table as Dictionary)[key]
			if (key is String or key is StringName) and value is int and int(value) >= 0:
				store.xp[StringName(key)] = int(value)
	return store

func xp_of(weapon_id: StringName) -> int:
	return xp.get(weapon_id, 0)

func add(weapon_id: StringName, amount: int) -> void:
	if weapon_id != &"" and amount > 0:
		xp[weapon_id] = xp_of(weapon_id) + amount

func save() -> Error:
	if _newer:
		return ERR_UNAVAILABLE
	# UserConfig protects the older files by name; this one guards itself the same way.
	if _path == DEFAULT_PATH and UserConfig.in_test_mode() and not UserConfig.allow_real_writes:
		return ERR_UNAUTHORIZED
	if _corrupt:
		var moved := DirAccess.rename_absolute(_path, _path + ".corrupt")
		if moved != OK:
			return moved
		_corrupt = false
	var table := {}
	for weapon_id in xp:
		table[String(weapon_id)] = xp[weapon_id]
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, "xp", table)
	var error := cfg.save(_path) as Error
	AshWeaponPower.invalidate()
	return error
