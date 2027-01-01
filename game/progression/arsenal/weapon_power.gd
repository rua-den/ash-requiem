class_name AshWeaponPower
extends RefCounted
## What the player's progression gives one weapon right now. The combat side only reads this.
##
## skill_b: Skill B is unlocked. a_plus / b_plus: the Mastery version of that skill.
## cooldown_mult: applies to both skill cooldowns. damage_mult: applies to every hit of that weapon, skills included,
## not the Ultimate.
##
## Placeholder until the progression rules land: both skills, nothing improved.

static func state(_weapon_id: StringName) -> Dictionary:
	return {"skill_b": true, "a_plus": false, "b_plus": false, "cooldown_mult": 1.0, "damage_mult": 1.0}
