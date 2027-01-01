class_name AshDifficultyLevel
extends Resource
## One selectable difficulty. Multipliers apply to enemy pools, damage and timing only: never composition or AI.

## Persisted in the [game] section (GameSettings.difficulty()).
@export var id: StringName
@export var title := ""
@export var description := ""
@export var enemy_hp := 1.0
@export var enemy_damage := 1.0
@export var enemy_move_speed := 1.0
## Telegraph length: above 1 gives more warning.
@export var enemy_windup := 1.0
## Length of the opening after an attack: above 1 gives a longer one.
@export var enemy_recovery := 1.0
