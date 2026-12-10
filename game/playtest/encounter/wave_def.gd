class_name AshWaveDef
extends Resource

@export var title := "WAVE"
## Pause before this wave starts (after the previous wave is cleared).
@export var intro_delay := 2.0
@export var groups: Array[AshSpawnGroup] = []
