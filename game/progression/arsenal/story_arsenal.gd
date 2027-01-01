class_name AshStoryArsenal
extends RefCounted
## Which weapons the campaign may use. The unlocks are derived on every call from the boss seals the chapter saves
## already hold. The only thing stored is the player's two-slot choice, in its own small file: no chapter save is
## written and the Combat Lab loadout (user://loadout.cfg) is neither read nor written.

const RULES: AshArsenalRules = preload("res://game/progression/arsenal/arsenal_rules.tres")
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const SLOTS := 2
const CHOICE_VERSION := 1
const SECTION := "story_arsenal"
const DEFAULT_CHOICE_PATH := "user://story_arsenal.cfg"

static var choice_path := DEFAULT_CHOICE_PATH

## Vesper first (always available), then each unlocked weapon in seal order.
static func unlocked_weapons(earned: Array[String], rules: AshArsenalRules = RULES) -> Array[StringName]:
	var out: Array[StringName] = [WeaponRegistry.DEFAULT_ID]
	for seal in Gate.IDS:
		var id: StringName = rules.seal_weapons.get(seal, &"")
		if seal in earned and not out.has(id) and WeaponRegistry.is_available(id):
			out.append(id)
	return out

## The one or two story slots. The chosen weapons that are unlocked, in the chosen order; with nothing usable
## chosen, Vesper plus the unlock of the latest seal.
static func slot_ids(earned: Array[String], rules: AshArsenalRules = RULES, chosen: Array[StringName] = []) -> Array[StringName]:
	var unlocked := unlocked_weapons(earned, rules)
	var ids: Array[StringName] = []
	for id in chosen:
		if ids.size() < SLOTS and unlocked.has(id) and not ids.has(id):
			ids.append(id)
	if not ids.is_empty():
		return ids
	ids.append(unlocked[0])
	if unlocked.size() > 1:
		ids.append(unlocked.back())
	return ids

## The saved choice, empty when there is none or the file cannot be used.
static func saved_choice() -> Array[StringName]:
	var out: Array[StringName] = []
	var cfg := ConfigFile.new()
	if _is_players_file() or cfg.load(choice_path) != OK:
		return out
	var version: Variant = cfg.get_value(SECTION, "version", 0)
	var slots: Variant = cfg.get_value(SECTION, "slots", 0)
	if typeof(version) != TYPE_INT or int(version) != CHOICE_VERSION or typeof(slots) != TYPE_ARRAY:
		return out
	for raw: Variant in slots as Array:
		if raw is String or raw is StringName:
			out.append(StringName(raw))
	return out

## Remembers the chosen slots. A choice equal to the default is forgotten instead, so the next seal's weapon still
## takes slot 2 by itself. A file from a newer build is left alone.
static func save_choice(ids: Array[StringName], earned: Array[String], rules: AshArsenalRules = RULES) -> Error:
	if _is_players_file():
		return ERR_UNAUTHORIZED
	var cfg := ConfigFile.new()
	if cfg.load(choice_path) == OK:
		var version: Variant = cfg.get_value(SECTION, "version", 0)
		if typeof(version) == TYPE_INT and int(version) > CHOICE_VERSION:
			return ERR_UNAVAILABLE
	if ids.is_empty() or slot_ids(earned, rules, ids) == slot_ids(earned, rules):
		return DirAccess.remove_absolute(choice_path) if FileAccess.file_exists(choice_path) else OK
	var stored: Array = []
	for id in slot_ids(earned, rules, ids):
		stored.append(String(id))
	cfg = ConfigFile.new()
	cfg.set_value(SECTION, "version", CHOICE_VERSION)
	cfg.set_value(SECTION, "slots", stored)
	return cfg.save(choice_path) as Error

## A test run never reads or writes the player's own choice (the same rule UserConfig applies by name).
static func _is_players_file() -> bool:
	return choice_path == DEFAULT_CHOICE_PATH and UserConfig.in_test_mode() and not UserConfig.allow_real_writes

## Cold-reads the eight chapter saves. An unreadable save earns nothing.
static func loadout() -> WeaponLoadout:
	AshWeaponPower.invalidate()  # a chapter begins: a seal earned since the last one counts from here
	return WeaponRegistry.build_loadout(slot_ids(Gate.inspect().earned, RULES, saved_choice()))
