class_name SkillApplier
extends RefCounted
## Applies owned nodes and picked Vows to DUPLICATES of the tuning resources. Never mutates its inputs
## (the .tres files stay untouched). Deterministic: nodes apply in (tier, style, id) order, then Vows by id.
##
## tuning keys: &"soul" AshSoulTuning, &"style" StyleConfig, &"chain_issen" AshChainIssenTuning,
## &"aerial" AshAerialTuning, &"character" CharacterDef, &"weapons" Dictionary of weapon id -> WeaponDef.
## Missing keys are skipped. The result has the same shape with duplicated resources.

## Flag-aware entry for gameplay code: returns the unmodified inputs (not duplicates) while the tree is off.
static func apply_if_enabled(profile: SkillProfile, vows: Array, tuning: Dictionary) -> Dictionary:
	if not SkillTreeFlags.enabled:
		return tuning
	return apply(profile, vows, tuning)

static func apply(profile: SkillProfile, vows: Array, tuning: Dictionary, tree: SkillTree = null) -> Dictionary:
	var skill_tree := tree if tree != null else SkillTree.shared()
	var out := _clone_all(tuning)
	var owned: Array[SkillNode] = []
	for node in skill_tree.nodes:
		if profile.is_unlocked(node.id):
			owned.append(node)
	owned.sort_custom(func(a: SkillNode, b: SkillNode) -> bool:
		if a.tier != b.tier:
			return a.tier < b.tier
		if a.style != b.style:
			return a.style < b.style
		return String(a.id) < String(b.id))
	var active_effects: Array[SkillEffect] = []
	for node in owned:
		active_effects.append_array(node.effects_for(profile.fork_of(node.id)))
	_apply_absorb_base(out, active_effects)
	for node in owned:
		for effect in node.effects_for(profile.fork_of(node.id)):
			_apply_effect(out, effect, node.weapon)
	var picked: Array = vows.duplicate()
	picked.sort_custom(func(a: Vow, b: Vow) -> bool: return String(a.id) < String(b.id))
	for vow: Vow in picked.slice(0, VowSet.shared().max_per_run):
		for effect in vow.effects:
			_apply_effect(out, effect, &"")
	return out

## Absorb is unlimited by default. Once an owned effect touches absorb reach or count, the soul tuning COPY gets the
## finite base (AshSoulTuning.TREE_BASE_*) so Open Hand / Greater Hold add to a real number. Flag off: never reached.
static func _apply_absorb_base(out: Dictionary, effects: Array[SkillEffect]) -> void:
	var soul: Variant = out.get(&"soul")
	if not soul is AshSoulTuning:
		return
	for effect in effects:
		if effect.target == SkillEffect.Target.SOUL and not effect.pending_field \
				and (effect.field == &"absorb_range_m" or effect.field == &"max_souls_per_absorb"):
			if soul.absorb_range_m <= 0.0:
				soul.absorb_range_m = AshSoulTuning.TREE_BASE_ABSORB_RANGE_M
			if soul.max_souls_per_absorb <= 0:
				soul.max_souls_per_absorb = AshSoulTuning.TREE_BASE_MAX_SOULS_PER_ABSORB
			return

## Merged non-tuning rules of the picked Vows (enemy_speed_mult, first_elite_wave...): the harshest value wins.
static func vow_rules(vows: Array) -> Dictionary:
	var rules: Dictionary = {}
	for vow: Vow in vows:
		for key: Variant in vow.rules:
			var value: float = float(vow.rules[key])
			if not rules.has(key):
				rules[key] = value
			elif SkillTreeValidator.VOW_RULES[key]["harsh"] > 0:
				rules[key] = maxf(float(rules[key]), value)
			else:
				rules[key] = minf(float(rules[key]), value)
	return rules

static func _clone_all(tuning: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in tuning:
		if key == &"weapons":
			var weapons: Dictionary = {}
			for id: Variant in (tuning[key] as Dictionary):
				weapons[id] = _clone((tuning[key] as Dictionary)[id])
			out[key] = weapons
		elif tuning[key] is Resource:
			out[key] = _clone(tuning[key])
	return out

static func _clone(res: Resource) -> Resource:
	var copy: Resource = res.duplicate()
	for prop in copy.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var value: Variant = copy.get(prop["name"])
		if value is Array or value is Dictionary or typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
			copy.set(prop["name"], value.duplicate())
	return copy

static func _resources_for(out: Dictionary, effect: SkillEffect, weapon_id: StringName) -> Array[Resource]:
	var found: Array[Resource] = []
	match effect.target:
		SkillEffect.Target.SOUL, SkillEffect.Target.STYLE, SkillEffect.Target.CHAIN_ISSEN, SkillEffect.Target.AERIAL, SkillEffect.Target.CHARACTER:
			if out.get(effect.target_name()) is Resource:
				found.append(out[effect.target_name()])
		SkillEffect.Target.GUARD, SkillEffect.Target.ISSEN, SkillEffect.Target.ALL_WEAPONS:
			var weapons: Dictionary = out.get(&"weapons", {})
			for id: Variant in weapons:
				found.append(weapons[id])
		SkillEffect.Target.WEAPON:
			var weapons: Dictionary = out.get(&"weapons", {})
			if weapons.has(weapon_id):
				found.append(weapons[weapon_id])
	return found

static func _apply_effect(out: Dictionary, effect: SkillEffect, weapon_id: StringName) -> void:
	if effect.pending_field:
		return
	for res in _resources_for(out, effect, weapon_id):
		if effect.index >= 0:
			var arr: Variant = res.get(effect.field)
			if effect.index >= arr.size():
				continue
			arr[effect.index] = _combined(arr[effect.index], effect)
			res.set(effect.field, arr)
		else:
			res.set(effect.field, _combined(res.get(effect.field), effect))

static func _combined(old: Variant, effect: SkillEffect) -> Variant:
	var result := SkillEffect.combine(float(old), effect.op, effect.value, effect.cap)
	return roundi(result) if typeof(old) == TYPE_INT else result
