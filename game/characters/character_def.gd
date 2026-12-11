class_name CharacterDef
extends Resource
## Data sheet for one playable fighter. Pure data; behaviour lives in the kit script.

@export var id: StringName = &""
@export var display_name := ""
@export var epithet := ""
@export_multiline var lore := ""
## One-line personality quote shown on the select screen.
@export var personality := ""
## Primary, secondary, accent (swatches on the select screen).
@export var palette: PackedColorArray = PackedColorArray()
@export var ability_name := ""
@export_multiline var ability_text := ""
@export var ability_cooldown := 0.0
@export var passive_name := ""
@export_multiline var passive_text := ""
@export var unlocked_by_default := false
## Combat numbers. Player.apply_character_stats reads them at spawn (defaults mirror the player constants:
## player.gd DODGE_*, PERFECT_GUARD_TICKS; player_motor.gd LOCOMOTION_SPEED). Dodge duration stays 18 ticks,
## so dodge_distance_m sets dodge speed. perfect_guard_ticks shifts the weapon's window by (value - 12).
@export var max_health := 100.0
@export var move_speed_mps := 5.0
@export var dodge_distance_m := 2.4
@export var dodge_invuln_ticks := 13
@export var dodge_charges := 3
## Sliding window (ticks) in which `dodge_charges` dodges may start; a spent charge returns this long after its dodge began.
@export var dodge_window_ticks := 72
## Extra lock (ticks) after the last charge is spent, on top of the window.
@export var dodge_lockout_ticks := 30
@export var perfect_guard_ticks := 12
## Multiplier on all outgoing player hit damage.
@export var damage_mult := 1.0
## Ticks of invulnerability that follow hitstun after the player is hit (was player.gd POST_HIT_INVULN_TICKS).
@export var post_hit_invuln_ticks := 24
## Last Stand: HP restored by the first perfect guard of a wave while below 25% health. 0 = rule off.
@export var last_stand_heal := 0.0
## Look of the fighter: SkinDef ids (game/characters/skins). The model comes from the chosen skin, never from the class.
@export var default_skin: StringName = &""
@export var skins: Array[StringName] = []
@export var kit_script: Script
## Right sword arm recolour (the ArmRig is shared). Alpha 0 keeps the original.
@export var sleeve_color := Color(0, 0, 0, 0)
@export var sleeve_rim := Color(1, 1, 1, 1)
@export var hand_color := Color(0, 0, 0, 0)

func has_ability() -> bool:
	return ability_name != "" and ability_cooldown > 0.0
