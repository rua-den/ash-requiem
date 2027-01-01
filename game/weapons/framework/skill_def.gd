class_name AshSkillDef
extends Resource
## One weapon Active Skill (R02-06 / R03-06). Data only; all numbers are PROVISIONAL.

@export var id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
## What the skill does: run on the weapon slot's ActionRunner, like the Ultimate.
@export var action: CombatAction
## Simulation ticks (60/s) before it can be used again.
@export var cooldown_ticks := 480
## 0 = the action's own arc; above 0 = an area of this radius around the fighter.
@export var radius_m := 0.0

## The "+" version, earned with Weapon Mastery.
@export var plus_damage_mult := 1.25
@export var plus_range_m := 0.0
@export var plus_projectiles := 0
