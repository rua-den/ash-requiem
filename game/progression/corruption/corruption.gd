extends RefCounted
## The campaign's Corruption level and its own file. An arena holds one per map; only real campaign play gets one, so
## Training, the tutorial, the Lab, Endless and memory-only (F6) runs never count, show or apply it.
## A missing file loads as 0. A file that cannot be read whole also loads as 0 and is never written over.
## The level belongs to one run of Chapter I (its run id): starting Chapter I over (a new game, Replay of Chapter I,
## New Game+) starts at 0.

const VERSION := 1
const SECTION := "corruption"
const DEFAULT_PATH := "user://corruption.cfg"

static var save_path := DEFAULT_PATH
## Not a const: GDScript folds a const resource's values at compile time, so a switch made at run time is lost.
static var rules: AshCorruptionRules = preload("res://game/progression/corruption/corruption_rules.tres")

var level := 0
## Run id of the Chapter I save the level was gathered in; "" when it could not be read.
var campaign := ""
var unreadable := false
var _path := ""
var _dirty := false
## The chapter's own run state; read only.
var _run: RefCounted
var _won_at_start := false

static func load_saved(path: String = "") -> RefCounted:
	var store: RefCounted = (load("res://game/progression/corruption/corruption.gd") as GDScript).new()
	store._path = path if path != "" else save_path
	if not FileAccess.file_exists(store._path):
		return store
	var cfg := ConfigFile.new()
	if cfg.load(store._path) != OK:
		store.unreadable = true
		return store
	var version: Variant = cfg.get_value(SECTION, "version", null)
	var saved_level: Variant = cfg.get_value(SECTION, "level", null)
	var saved_campaign: Variant = cfg.get_value(SECTION, "campaign", null)
	if typeof(version) != TYPE_INT or version != VERSION or typeof(saved_level) != TYPE_INT or saved_level < 0 \
			or typeof(saved_campaign) != TYPE_STRING:
		store.unreadable = true
		return store
	store.level = mini(saved_level, rules.max_level)
	store.campaign = saved_campaign
	return store

## The Corruption of the campaign arena playing `run`, or null where the rule does not apply.
static func for_campaign(run: RefCounted) -> RefCounted:
	if not rules.enabled or not PlaytestSession.is_campaign() or run == null:
		return null
	var run_store: Variant = run.get("_store")
	if not run_store is Object or String(run_store.get("_path")).is_empty():
		return null
	var store := load_saved()
	var first_chapter := VeyrChapter.saved_run()
	if first_chapter.load_save() == OK:
		store.join(first_chapter.run_id)
	store._run = run
	store._won_at_start = store._run_won()
	return store

## Moves the level into the campaign `run_id`: another run of Chapter I is a new game and starts at 0.
func join(run_id: String) -> void:
	if run_id.is_empty() or run_id == campaign:
		return
	if level > 0:
		if not campaign.is_empty():
			level = 0
		_dirty = true
	campaign = run_id

func add_death() -> void:
	var next := mini(level + rules.levels_per_death, rules.max_level)
	if next != level:
		level = next
		_dirty = true

func chapter_won() -> void:
	if rules.cleared_by_chapter_win and level > 0:
		level = 0
		_dirty = true

## On leaving the arena. The finale ends without Results, so a chapter that became won here clears the level too.
func arena_left() -> void:
	if not _won_at_start and _run_won():
		chapter_won()
	flush()

func _run_won() -> bool:
	return _run != null and (_run.get("chapter_complete") == true or _run.get("ending_pending") == true)

## Writes a changed level. Safe to call at any time; does nothing when nothing changed.
func flush() -> Error:
	if not _dirty:
		return OK
	if unreadable:
		return ERR_FILE_CORRUPT
	# UserConfig protects the older files by name; this one guards itself the same way.
	if _path == DEFAULT_PATH and UserConfig.in_test_mode() and not UserConfig.allow_real_writes:
		return ERR_UNAUTHORIZED
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, "level", level)
	cfg.set_value(SECTION, "campaign", campaign)
	# Written beside and renamed over, so a crash cannot leave half a file that would then never be replaced.
	var staged := _path + ".pending"
	var error := cfg.save(staged)
	if error == OK:
		error = DirAccess.rename_absolute(staged, _path)
	if error == OK:
		_dirty = false
	else:
		push_warning("Could not save Corruption (error %d)." % error)
	return error

## What full vitality is multiplied by on `difficulty`.
func vitality_scale(difficulty: StringName) -> float:
	if rules.vitality_exempt_difficulties.has(difficulty):
		return 1.0
	return maxf(1.0 - rules.vitality_loss_per_level * level, 0.0)

## What Demon Energy gains are multiplied by.
func demon_gain_scale() -> float:
	return 1.0 + rules.demon_gain_per_level * level

## The HUD line, "" at level 0.
func hud_text() -> String:
	return "" if level <= 0 else "CORRUPTION %d / %d" % [level, rules.max_level]

## What the level does, in plain words, for the pause menu. "" at level 0.
func pause_text(difficulty: StringName) -> String:
	if level <= 0:
		return ""
	var gain := "%d%% more Demon Energy" % roundi((demon_gain_scale() - 1.0) * 100.0)
	var effect := "You gain %s. This difficulty takes no vitality." % gain
	if vitality_scale(difficulty) < 1.0:
		effect = "You have %d%% less vitality and gain %s." % [roundi((1.0 - vitality_scale(difficulty)) * 100.0), gain]
	var text := "%s\nDying raises it. %s" % [hud_text(), effect]
	return text + (" Winning a chapter clears it." if rules.cleared_by_chapter_win else "")
