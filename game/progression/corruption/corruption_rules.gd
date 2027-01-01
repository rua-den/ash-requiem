class_name AshCorruptionRules
extends Resource
## The numbers of Corruption (design lock R01-04: death respawns and accumulates it). The principle is locked; the
## formula and its consequences are not. Values live in corruption_rules.tres.

## How settled the numbers are; kept in the data so an editor re-save cannot drop the label.
@export var status := ""
## Off: no level is added, shown or applied, and the saved file is left alone.
@export var enabled := true
@export var max_level := 5
@export var levels_per_death := 1
## Share of the fighter's full vitality lost per level.
@export var vitality_loss_per_level := 0.04
## Share of extra Demon Energy gained per level.
@export var demon_gain_per_level := 0.08
## Difficulty ids that take no vitality penalty.
@export var vitality_exempt_difficulties: Array[StringName] = []
## Winning a chapter clears the level to 0.
@export var cleared_by_chapter_win := true
