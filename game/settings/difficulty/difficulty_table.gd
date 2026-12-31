class_name AshDifficultyTable
extends Resource
## The difficulty levels in menu order. Numbers live in difficulty_table.tres.

## How settled the numbers are; kept in the data so an editor re-save cannot drop the label.
@export var status := ""
@export var levels: Array[AshDifficultyLevel] = []
