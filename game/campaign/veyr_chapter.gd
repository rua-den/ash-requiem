class_name VeyrChapter
extends RefCounted
## A story prologue, not the scored 3-Wave Challenge. It reuses the first authored Lab wave
## and its arena without mutating the shared Lab resource or unlocking future chapters.

const ID := &"veyr_01"
const FIGHTER_ID := &"ronin"
const SKIN_ID := &"kane_r4_graphite"  # Current Kane R4 · JawPinned registry entry.
const OBJECTIVE := "VEYR · SURVIVE THE RUINS"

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
