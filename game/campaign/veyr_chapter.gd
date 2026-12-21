class_name VeyrChapter
extends RefCounted
## Kane's two-map opening, independent of scored Lab records. The only checkpoint
## data carried across scenes is the successful first map's unsaved Results subtotal.

const MAP_ONE_SCENE := "res://game/campaign/maps/map_one.tscn"
const ID := &"veyr_01"
const FIGHTER_ID := &"ronin"
const SKIN_ID := &"kane_r4_graphite"  # Current Kane R4 · JawPinned registry entry.
const OBJECTIVE := "MAP I  /  VEYR  ·  SURVIVE THE RUINS"
static var _opening_totals: Dictionary = {}

static func reset_opening() -> void:
	_opening_totals = {}

static func record_opening(summary: Dictionary) -> void:
	_opening_totals = summary.duplicate(true)

## A failed Map II attempt isn't banked: Retry starts only Map II's counters from zero.
static func include_opening(summary: Dictionary) -> void:
	if _opening_totals.is_empty():
		return
	for key in ["kills", "hits_taken", "issen_true", "issen_deflect", "issen_chain"]:
		summary[key] = int(summary.get(key, 0)) + int(_opening_totals.get(key, 0))
	for key in ["damage_taken", "time"]:
		summary[key] = float(summary.get(key, 0.0)) + float(_opening_totals.get(key, 0.0))
	summary["max_combo"] = maxi(int(summary.get("max_combo", 0)), int(_opening_totals.get("max_combo", 0)))
	var ranks := StyleConfig.new().rank_names
	if ranks.find(String(_opening_totals.get("rank", "D"))) > ranks.find(String(summary.get("rank", "D"))):
		summary["rank"] = _opening_totals["rank"]


static func opening_encounter(base: AshEncounterDef) -> AshEncounterDef:
	if base == null or base.waves.is_empty():
		return base
	var opening := AshEncounterDef.new()
	opening.id = ID
	var wave := base.waves[0].duplicate() as AshWaveDef
	wave.title = OBJECTIVE
	opening.waves.append(wave)
	return opening

## Canon loadout for this chapter only. Neither registry's saved preferences are mutated.
static func skin() -> SkinDef:
	return SkinRegistry.get_skin(SKIN_ID)

static func loadout() -> WeaponLoadout:
	# Use the production Vesper definition and rig, not a chapter-only clone or rename.
	return WeaponRegistry.build_loadout([WeaponRegistry.DEFAULT_ID])
