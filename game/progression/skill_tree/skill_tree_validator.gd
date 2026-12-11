class_name SkillTreeValidator
extends RefCounted
## Contract checks for the tree and the Vows. Returns human-readable problems; an empty array means valid.

const STYLE_TIER_SHAPE: Array[int] = [1, 2, 2, 1, 2, 1]
const FORK_TIERS: Array[int] = [2, 3, 4]
## Rules without a tuning resource yet: neutral value and the direction that makes the run harder (+1 higher, -1 lower).
const VOW_RULES: Dictionary = {
	&"enemy_speed_mult": {"neutral": 1.0, "harsh": 1},
	&"first_elite_wave": {"neutral": 2.0, "harsh": -1},
}
## Fields where a SMALLER value is better for the player. Every other field a Pyre / Vigil node touches is larger-is-better.
## "Tree only buffs, never nerfs": no node effect may move its field the wrong way.
const LOWER_IS_BETTER: Array[String] = [
	"soul.absorb_startup_ticks",
	"guard.guard_chip",
	# Edge tick offsets (authored 0 = unchanged, negative = the action is ready sooner).
	"all_weapons.first_light_startup_ticks",
	"all_weapons.first_light_recovery_ticks",
	"weapon.third_light_startup_ticks",
	"weapon.launcher_startup_ticks",
	"weapon.charge_level_ticks",
]
## Tuning fields a Vow may touch, and the direction that makes the run harder.
const VOW_FIELDS: Dictionary = {
	"soul.lifetime_ticks": -1,
	"soul.heal_per_value": -1,
	"soul.max_heal_per_absorb": -1,
	"guard.guard_chip": 1,
}

static func validate(tree: SkillTree) -> Array[String]:
	var problems: Array[String] = []
	if tree == null or tree.nodes.is_empty():
		problems.append("tree is empty")
		return problems
	var ids: Dictionary = {}
	for node in tree.nodes:
		if node == null:
			problems.append("null node")
			continue
		if ids.has(node.id):
			problems.append("duplicate id %s" % node.id)
		ids[node.id] = node
	for node in tree.nodes:
		if node != null:
			_check_node(tree, node, ids, problems)
	_check_cycles(tree, ids, problems)
	_check_shape(tree, problems)
	_check_budgets(tree, problems)
	return problems

static func validate_vows(set: VowSet) -> Array[String]:
	var problems: Array[String] = []
	if set.max_per_run != 3:
		problems.append("max_per_run must be 3")
	if set.multiplier_cap > 1.5:
		problems.append("multiplier_cap above 1.5")
	var seen: Dictionary = {}
	var steps := 0.0
	for vow in set.vows:
		if seen.has(vow.id):
			problems.append("duplicate vow %s" % vow.id)
		seen[vow.id] = true
		steps += vow.cinder_step
		if vow.cinder_step <= 0.0 or vow.cinder_step > 0.25:
			problems.append("%s: cinder_step must be in (0, 0.25]" % vow.id)
		if vow.effects.is_empty() and vow.rules.is_empty():
			problems.append("%s: no effect or rule" % vow.id)
		for key: Variant in vow.rules:
			if not VOW_RULES.has(key):
				problems.append("%s: unknown rule %s" % [vow.id, key])
				continue
			var rule: Dictionary = VOW_RULES[key]
			var diff := float(vow.rules[key]) - float(rule["neutral"])
			if diff * float(rule["harsh"]) <= 0.0:
				problems.append("%s: rule %s does not make the run harder" % [vow.id, key])
		for effect in vow.effects:
			var key := effect.limit_key()
			if not VOW_FIELDS.has(key):
				problems.append("%s: field %s is not Vow-eligible" % [vow.id, key])
			elif signf(effect.signed_delta()) != float(VOW_FIELDS[key]):
				problems.append("%s: %s would make the run easier" % [vow.id, key])
			if not is_finite(effect.cap):
				problems.append("%s: effect on %s has no cap" % [vow.id, key])
			problems.append_array(_field_problems(effect, "%s" % vow.id, &"", true))
	if steps < 0.0:
		problems.append("negative step total")
	return problems

static func _check_node(tree: SkillTree, node: SkillNode, ids: Dictionary, problems: Array[String]) -> void:
	var label := String(node.id)
	if node.tier < 1 or node.tier > tree.tier_costs.size():
		problems.append("%s: tier %d out of range" % [label, node.tier])
		return
	if node.cost != tree.tier_costs[node.tier - 1]:
		problems.append("%s: cost %d, tier %d costs %d" % [label, node.cost, node.tier, tree.tier_costs[node.tier - 1]])
	if node.mastery_rank_required != tree.tier_mastery_rank[node.tier - 1]:
		problems.append("%s: mastery rank %d, tier %d needs %d" % [label, node.mastery_rank_required, node.tier, tree.tier_mastery_rank[node.tier - 1]])
	if node.display_name == "" or node.description == "":
		problems.append("%s: missing display_name or description" % label)
	for req in node.requires:
		if not ids.has(req):
			problems.append("%s: missing requirement %s" % [label, req])
		elif (ids[req] as SkillNode).tier >= node.tier:
			problems.append("%s: requirement %s is not an earlier tier" % [label, req])
		elif (ids[req] as SkillNode).style != node.style:
			problems.append("%s: requirement %s is in another style" % [label, req])
	if node.tier == 1 and not node.requires.is_empty():
		problems.append("%s: tier 1 root cannot require nodes" % label)
	if node.tier > 1 and node.requires.is_empty():
		problems.append("%s: needs at least one requirement" % label)
	var forked: bool = FORK_TIERS.has(node.tier)
	if forked and (node.fork_a.is_empty() or node.fork_b.is_empty() or not node.effects.is_empty()):
		problems.append("%s: tier %d needs fork_a and fork_b and no plain effects" % [label, node.tier])
	if not forked and (node.effects.is_empty() or node.has_fork()):
		problems.append("%s: tier %d needs plain effects and no fork" % [label, node.tier])
	if node.pending_field != node.any_pending():
		problems.append("%s: pending_field flag does not match its effects" % label)
	for variant in node.all_variants():
		for effect: SkillEffect in variant:
			problems.append_array(_field_problems(effect, label, node.weapon, false))
			if not effect.pending_field and not benefits_player(effect):
				problems.append("%s: %s would nerf the player (tree only buffs)" % [label, effect.limit_key()])
	if node.has_fork():
		var a := _power(node.fork_a)
		var b := _power(node.fork_b)
		if absf(a - b) > tree.fork_tolerance * maxf(a, b):
			problems.append("%s: fork power A %.2f vs B %.2f exceeds tolerance" % [label, a, b])

## True when the effect moves its field toward the player-benefit direction (see LOWER_IS_BETTER).
static func benefits_player(effect: SkillEffect) -> bool:
	var delta := effect.signed_delta()
	return delta < 0.0 if LOWER_IS_BETTER.has(effect.limit_key()) else delta > 0.0

static func _power(effects: Array[SkillEffect]) -> float:
	var total := 0.0
	for effect in effects:
		total += effect.power
	return total

static func _sample_for(effect: SkillEffect) -> Resource:
	match effect.target:
		SkillEffect.Target.SOUL: return AshSoulTuning.new()
		SkillEffect.Target.STYLE: return StyleConfig.new()
		SkillEffect.Target.CHAIN_ISSEN: return AshChainIssenTuning.new()
		SkillEffect.Target.AERIAL: return AshAerialTuning.new()
		SkillEffect.Target.CHARACTER: return CharacterDef.new()
	return WeaponDef.new()

static func _field_problems(effect: SkillEffect, label: String, weapon: StringName, is_vow: bool) -> Array[String]:
	var out: Array[String] = []
	var where := "%s: %s" % [label, effect.limit_key()]
	if not is_finite(effect.cap):
		out.append("%s: cap is not set" % where)
	if effect.signed_delta() == 0.0:
		out.append("%s: effect changes nothing" % where)
	if effect.power <= 0.0:
		out.append("%s: power must be positive" % where)
	if effect.target == SkillEffect.Target.WEAPON and weapon == &"" and not is_vow and not effect.pending_field:
		out.append("%s: weapon effect on a node without a weapon" % where)
	if effect.pending_field:
		if effect.note == "":
			out.append("%s: pending effect needs a note naming the missing field" % where)
		return out
	var sample := _sample_for(effect)
	var known := false
	for prop in sample.get_property_list():
		if prop["name"] == String(effect.field) and int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			known = true
	if not known:
		out.append("%s: unknown field" % where)
		return out
	var kind := typeof(sample.get(effect.field))
	if effect.index >= 0:
		if kind != TYPE_PACKED_INT32_ARRAY:
			out.append("%s: index set on a non-array field" % where)
	elif kind != TYPE_INT and kind != TYPE_FLOAT:
		out.append("%s: field is not numeric" % where)
	return out

static func _check_cycles(tree: SkillTree, ids: Dictionary, problems: Array[String]) -> void:
	var state: Dictionary = {}
	for node in tree.nodes:
		if node != null and _cycle_from(node.id, ids, state):
			problems.append("cycle through %s" % node.id)
			return

static func _cycle_from(id: StringName, ids: Dictionary, state: Dictionary) -> bool:
	if state.get(id, 0) == 2 or not ids.has(id):
		return false
	if state.get(id, 0) == 1:
		return true
	state[id] = 1
	for req in (ids[id] as SkillNode).requires:
		if _cycle_from(req, ids, state):
			return true
	state[id] = 2
	return false

static func _check_shape(tree: SkillTree, problems: Array[String]) -> void:
	for style in SkillNode.Style.values():
		var counts: Array[int] = [0, 0, 0, 0, 0, 0]
		for node in tree.nodes_of_style(style):
			if node.tier >= 1 and node.tier <= 6:
				counts[node.tier - 1] += 1
		if counts != STYLE_TIER_SHAPE:
			problems.append("style %s tier shape %s, expected %s" % [SkillNode.STYLE_NAMES[style], counts, STYLE_TIER_SHAPE])

## Worst case = every node owned with its larger variant, all three Styles maxed.
static func _check_budgets(tree: SkillTree, problems: Array[String]) -> void:
	var totals: Dictionary = {}
	var window := 0.0
	for node in tree.nodes:
		var per_key_max: Dictionary = {}
		var window_max := 0.0
		for variant in node.all_variants():
			var per_key: Dictionary = {}
			var window_sum := 0.0
			for effect: SkillEffect in variant:
				if effect.pending_field:
					continue
				var key := effect.limit_key()
				per_key[key] = float(per_key.get(key, 0.0)) + absf(effect.signed_delta())
				if tree.window_fields.has(key):
					window_sum += absf(effect.signed_delta())
			for key: String in per_key:
				per_key_max[key] = maxf(float(per_key_max.get(key, 0.0)), float(per_key[key]))
			window_max = maxf(window_max, window_sum)
		for key: String in per_key_max:
			totals[key] = float(totals.get(key, 0.0)) + float(per_key_max[key])
		window += window_max
	for key: String in totals:
		if not tree.field_limits.has(key):
			problems.append("%s is not an allowed target" % key)
		elif float(totals[key]) > float(tree.field_limits[key]) + 0.000001:
			problems.append("%s: worst-case total %.4f exceeds limit %.4f" % [key, totals[key], tree.field_limits[key]])
	if float(totals.get("character.damage_mult", 0.0)) > tree.damage_budget + 0.000001:
		problems.append("damage budget exceeded")
	if float(totals.get("character.max_health", 0.0)) > tree.health_budget + 0.000001:
		problems.append("health budget exceeded")
	if window > tree.window_budget + 0.000001:
		problems.append("Issen/guard window budget %.1f exceeds %.1f ticks" % [window, tree.window_budget])
