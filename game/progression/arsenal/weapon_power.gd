class_name AshWeaponPower
extends RefCounted
## What the player's progression gives one weapon right now. The combat side only reads this.
##
## skill_b: Skill B is unlocked. a_plus / b_plus: the Mastery version of that skill.
## cooldown_mult: applies to both skill cooldowns. damage_mult: applies to every hit of that weapon, skills included,
## not the Ultimate.
##
## Campaign: Skill B comes from a boss seal, or from Mastery for a weapon whose ladder holds it. Everywhere else both
## skills are open. Mastery rewards count in every mode. Bought upgrades count only where the skill tree's passives
## do (SkillRuntime.active()). The tutorial gets the plain weapon.
##
## Cheap to call: Mastery XP and the boss seals are read once and kept until invalidate().

const RULES: AshArsenalRules = preload("res://game/progression/arsenal/arsenal_rules.tres")

static var _mastery: AshWeaponMastery
static var _mastery_path := ""
static var _seals: Array[String] = []
static var _seals_read := false

static func state(weapon_id: StringName) -> Dictionary:
	var out := {"skill_b": true, "a_plus": false, "b_plus": false, "cooldown_mult": 1.0, "damage_mult": 1.0}
	if PlaytestSession.tutorial:
		return out
	var gained := RULES.techniques(weapon_id, rank_of(weapon_id))
	out["a_plus"] = gained.has("a_plus")
	out["b_plus"] = gained.has("b_plus")
	if gained.has("cooldown"):
		out["cooldown_mult"] = RULES.technique_cooldown_mult
	if PlaytestSession.is_campaign():
		out["skill_b"] = story_skill_b(weapon_id)
	if SkillRuntime.active():
		var level := SkillRuntime.current_profile().weapon_level(weapon_id)
		if level > 0:
			out["damage_mult"] = RULES.upgrade_damage_mults[level - 1]
			out["cooldown_mult"] = float(out["cooldown_mult"]) * RULES.upgrade_cooldown_mults[level - 1]
	return out

## Whether the campaign has taught this weapon's Skill B.
static func story_skill_b(weapon_id: StringName) -> bool:
	if RULES.ladder_of(weapon_id).has("skill_b"):
		return RULES.techniques(weapon_id, rank_of(weapon_id)).has("skill_b")
	var seal := RULES.technique_seal(weapon_id)
	return seal == "" or earned_seals().has(seal)

static func xp_of(weapon_id: StringName) -> int:
	if _mastery == null or _mastery_path != AshWeaponMastery.save_path:
		_mastery_path = AshWeaponMastery.save_path
		_mastery = AshWeaponMastery.load_saved()
	return _mastery.xp_of(weapon_id)

static func rank_of(weapon_id: StringName) -> int:
	return RULES.rank_for(xp_of(weapon_id))

## The boss seals the chapter saves hold (a cold read of eight files, so it is kept).
static func earned_seals() -> Array[String]:
	if not _seals_read:
		_seals = AshStoryArsenal.Gate.inspect().earned
		_seals_read = true
	return _seals

## Forget what was read: called when Mastery is saved and when a campaign arena or a menu screen starts over.
static func invalidate() -> void:
	_mastery = null
	_seals_read = false
