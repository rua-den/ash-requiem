class_name VeyrChapter
extends RefCounted
## A story prologue, not the scored 3-Wave Challenge. It reuses the first authored Lab wave
## and its arena without mutating the shared Lab resource or unlocking future chapters.

const ID := &"veyr_01"
const FIGHTER_ID := &"ronin"
const SKIN_ID := &"ashcroft_plate"
const BLADE_ID := preload("res://game/weapons/katana/requiem/requiem_rig.gd").WEAPON_ID
const BLADE_RIG := preload("res://game/weapons/katana/requiem/requiem_rig.tscn")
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
	var selected := WeaponRegistry.build_loadout([BLADE_ID])
	var prototype := selected.slots[0].duplicate() as WeaponDef
	prototype.display_name = "Requiem"
	prototype.rig_scene = BLADE_RIG
	selected.slots[0] = prototype
	return selected
