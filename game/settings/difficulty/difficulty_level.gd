class_name AshDifficultyLevel
extends Resource
## One selectable difficulty. Multipliers apply to enemy pools and enemy damage only: never composition, AI or timing.

## Persisted in the [game] section (GameSettings.difficulty()).
@export var id: StringName
@export var title := ""
@export var description := ""
@export var enemy_hp := 1.0
@export var enemy_damage := 1.0
