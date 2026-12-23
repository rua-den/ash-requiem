class_name AshEncounterDef
extends Resource
## A wave script as data. Completion = the last wave is cleared.

@export var id: StringName = &"combat_lab"
@export var waves: Array[AshWaveDef] = []
## Scales the Cinders a scored run of this encounter banks (1000 = unscaled), so a longer script need not pay more.
@export var cinder_permille := 1000
