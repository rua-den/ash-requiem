class_name AshR2SkillCatalog
extends RefCounted
## The five approved, optional Training sidegrades. The original two-slot
## AshSkillSet is never modified, and no missing asset is permanently cached.

const FILE := "skills/r2_alternate.tres"
const SLOTS := {&"katana": 1, &"gauntlets": 1, &"twin_blades": 0, &"chain_whip": 1, &"bow": 0}
const IDS := {&"katana": &"katana_epitaph_cut", &"gauntlets": &"gauntlets_anvil_gate",
	&"twin_blades": &"twin_blades_cross_weave", &"chain_whip": &"chain_whip_reave_line", &"bow": &"bow_twin_rail"}
## Cache only accepted immutable authored resources. Explicit in-memory test
## candidates always pass validation independently of this cache.
static var _accepted: Dictionary = {}

static func alternate_slot(weapon_id: StringName) -> int:
	return int(SLOTS.get(weapon_id, -1))

static func alternate_id(weapon_id: StringName) -> StringName:
	return IDS.get(weapon_id, &"")

static func load_alternate(def: WeaponDef) -> AshSkillDef:
	if def == null or alternate_slot(def.id) < 0:
		return null
	# A copied definition still resolves only the exact registered weapon folder.
	var registered_path := String(WeaponRegistry.ALL.get(def.id, ""))
	if registered_path.is_empty():
		return null
	var path := registered_path.get_base_dir().path_join(FILE)
	if not ResourceLoader.exists(path):
		return null
	var candidate := load(path) as AshSkillDef
	if candidate == null:
		return null
	if _accepted.get(path) == candidate:
		return candidate
	if not _valid_candidate(def, candidate):
		return null
	_accepted[path] = candidate
	return candidate

## Both runner construction and runtime skill/HUD lookup use this same resolution.
## Supplying a candidate is solely a validation seam, not registration or admission.
static func resolve(def: WeaponDef, index: int, selection: StringName, candidate: AshSkillDef = null) -> AshSkillDef:
	var set_ := AshSkillSet.for_weapon(def)
	if set_ == null or index < 0 or index >= 2:
		return null
	var original: AshSkillDef = set_.list()[index]
	if selection == &"" or index != alternate_slot(def.id) or selection != alternate_id(def.id):
		return original
	var alternate := candidate if candidate != null and _valid_candidate(def, candidate) else (load_alternate(def) if candidate == null else null)
	return alternate if alternate != null else original

static func _valid_candidate(def: WeaponDef, candidate: AshSkillDef) -> bool:
	if candidate.id != alternate_id(def.id) or candidate.action == null or candidate.cooldown_ticks <= 0:
		return false
	var set_ := AshSkillSet.for_weapon(def)
	if set_ == null:
		return false
	var existing := {}
	var context: Array[CombatAction] = def.actions.duplicate()
	for action: CombatAction in context:
		if action != null:
			existing[action.action_id] = true
	for index: int in 2:
		var skill: AshSkillDef = set_.list()[index]
		if skill == null:
			continue
		for action: CombatAction in [skill.action, skill.follow_action]:
			if action == null:
				continue
			existing[action.action_id] = true
			if index != alternate_slot(def.id):
				context.append(action)
	var prefix := String(def.id) + "_"
	var first := context.size()
	for action: CombatAction in [candidate.action, candidate.follow_action]:
		if action == null:
			continue
		if existing.has(action.action_id) or not String(action.action_id).begins_with(prefix) or not action.tags.has(&"skill"):
			return false
		existing[action.action_id] = true
		context.append(action)
	# Validate the new actions in their real weapon context, including legal
	# follow-up destinations and animation keys. Existing base actions are unchanged.
	for error: Dictionary in CombatActionValidator.new().validate(context, def.animation_library):
		if int(error.get("action_index", -1)) >= first or int(error.get("action_index", -1)) < 0:
			return false
	return true
