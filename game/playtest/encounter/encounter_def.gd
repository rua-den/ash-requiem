class_name AshEncounterDef
extends Resource
## A wave script as data. Completion = the last wave is cleared.

@export var id: StringName = &"combat_lab"
@export var waves: Array[AshWaveDef] = []
## Scenes of the kinds the arena has no scene of its own for (grunt, elite and caster it does).
@export var scenes: Dictionary[StringName, PackedScene] = {}
## Scales the Cinders a scored run of this encounter banks (1000 = unscaled), so a longer script need not pay more.
@export var cinder_permille := 1000
## Which local records board this script belongs to. Raise it when the encounter changes so much that older clear times
## no longer compare; the older board is then dropped. 1 = the original short Lab.
@export var records_revision := 1
## Scales the Mastery xp a scored run of this encounter awards, per Style (1000 = unscaled).
@export var edge_xp_permille := 1000
@export var vigil_xp_permille := 1000
@export var pyre_xp_permille := 1000


## Most bodies of `kind` any one wave fields: the number to build before the fight.
func pool_size(kind: StringName) -> int:
	var most := 0
	for wave in waves:
		var total := 0
		for group in wave.groups:
			total += group.count if group.kind == kind else 0
		most = maxi(most, total)
	return most
