class_name AshSkillDef
extends Resource
## One weapon Active Skill (R02-06 / R03-06). Data only; all numbers are PROVISIONAL.

@export var id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
## What the skill does: run on the weapon slot's ActionRunner, like the Ultimate.
@export var action: CombatAction
## Simulation ticks (60/s) before it can be used again.
@export var cooldown_ticks := 120
## 0 = the action's own arc; above 0 = an area of this radius around the fighter.
@export var radius_m := 0.0

## The "+" version, earned with Weapon Mastery.
@export var plus_damage_mult := 1.25
@export var plus_range_m := 0.0
@export var plus_projectiles := 0
## Extra enemies a piercing shot passes through in the "+" version.
@export var plus_pierce := 0

## Posture the hits deal. 0 = each enemy's default for the move.
@export var posture := 0.0
## style_event of each hit window, for windows that do different things (fire, then ice). Empty = the payload's.
@export var window_styles: Array[StringName] = []
## style_event -> status profile, the same format as WeaponDef.status_profiles.
@export var status_profiles: Dictionary = {}

## A counter stance: ticks from the cast in which a blockable strike from the front is turned and answered.
@export var parry_ticks := 0
## The answer the stance swings. Started by the skill, never by a press.
@export var follow_action: CombatAction

## Presentation: colour of the cast flash, the floor ring and the floor streak.
@export var fx_color := Color(1.0, 0.55, 0.2)
