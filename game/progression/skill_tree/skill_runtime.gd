class_name SkillRuntime
extends RefCounted
## The bridge between the persisted skill profile and gameplay tuning. Gameplay asks here and gets the unmodified
## resource back unless the feature flag is on, the mode is not Training and the owned nodes touch that resource.
## Only the Styles listed in ENABLED_STYLES are ever applied (S2 Pyre, S3 Vigil, S4 Edge), and only their non-pending effects.

## Styles that are purchasable and applied in this milestone (all three since S4).
const ENABLED_STYLES: Array[SkillNode.Style] = [SkillNode.Style.PYRE, SkillNode.Style.VIGIL, SkillNode.Style.EDGE]

enum Status { OWNED, AVAILABLE, UNAFFORDABLE, LOCKED, PENDING, COMING }

## Loaded lazily on the first gameplay request; tests inject their own.
static var profile: SkillProfile

static func active() -> bool:
	return SkillTreeFlags.enabled and not PlaytestSession.is_training()

static func current_profile() -> SkillProfile:
	if profile == null:
		var override := SkillTreeFlags.smoke_override()
		profile = max_profile(override) if override != &"" else SkillProfile.load_profile()
	return profile

## Every node owned (fork `fork` on forked nodes) with full Mastery. For smoke-time balance runs, never saved.
static func max_profile(fork: StringName = &"a", tree: SkillTree = null) -> SkillProfile:
	var skill_tree := tree if tree != null else SkillTree.shared()
	var maxed := SkillProfile.new()
	for node in skill_tree.nodes:
		maxed.unlocked[String(node.id)] = String(fork) if node.has_fork() else ""
	for style in [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]:
		maxed.add_mastery_xp(style, 1 << 20, skill_tree)
	return maxed

static func soul_tuning(base: AshSoulTuning) -> AshSoulTuning:
	return _modified(&"soul", base) as AshSoulTuning

static func style_config(base: StyleConfig) -> StyleConfig:
	return _modified(&"style", base) as StyleConfig

static func _modified(key: StringName, base: Resource) -> Resource:
	if not active() or base == null:
		return base
	var applied := SkillApplier.apply(enabled_only(current_profile()), VowRun.vows(), {key: base})
	return applied.get(key, base) as Resource

## A copy of `source` that owns only the nodes of ENABLED_STYLES (a hand-edited file cannot switch on a Style that is not enabled).
static func enabled_only(source: SkillProfile, tree: SkillTree = null) -> SkillProfile:
	var skill_tree := tree if tree != null else SkillTree.shared()
	var copy := SkillProfile.new()
	copy.cinders = source.cinders
	copy.mastery_xp = source.mastery_xp.duplicate()
	for id: String in source.unlocked:
		var node := skill_tree.find(StringName(id))
		if node != null and ENABLED_STYLES.has(node.style):
			copy.unlocked[id] = source.unlocked[id]
	return copy

## True when `node` may be bought in this milestone (its Style is enabled and no effect waits on a missing field).
static func is_buyable_kind(node: SkillNode) -> bool:
	return ENABLED_STYLES.has(node.style) and not node.pending_field and not node.any_pending()

static func status(node: SkillNode, owned: SkillProfile, tree: SkillTree) -> Status:
	if owned.is_unlocked(node.id):
		return Status.OWNED
	if not ENABLED_STYLES.has(node.style):
		return Status.COMING
	if node.pending_field or node.any_pending():
		return Status.PENDING
	var reason := owned.why_not(node, &"a" if node.has_fork() else &"", tree)
	if reason == "":
		return Status.AVAILABLE
	if reason == "not enough Cinders":
		# Cheaper is not "locked": affordability only matters once requirements and Mastery are met.
		var rich := SkillProfile.new()
		rich.unlocked = owned.unlocked
		rich.mastery_xp = owned.mastery_xp
		rich.cinders = node.cost
		return Status.UNAFFORDABLE if rich.why_not(node, &"a" if node.has_fork() else &"", tree) == "" else Status.LOCKED
	return Status.LOCKED

## S3 (Vigil): the player's CharacterDef (max health, dodge, post-hit invulnerability, Last Stand heal).
static func character_def(base: CharacterDef) -> CharacterDef:
	return _modified(&"character", base) as CharacterDef

## S3 (Vigil): one weapon's guard / Issen fields. The copy is keyed by the weapon id so weapon-flavoured nodes stay inert elsewhere.
static func weapon_def(base: WeaponDef) -> WeaponDef:
	if not active() or base == null:
		return base
	var applied := SkillApplier.apply(enabled_only(current_profile()), VowRun.vows(), {&"weapons": {base.id: base}})
	return (applied.get(&"weapons", {}) as Dictionary).get(base.id, base) as WeaponDef

## S3 (Vigil): Chain Issen follow-up window.
static func chain_issen_tuning(base: AshChainIssenTuning) -> AshChainIssenTuning:
	return _modified(&"chain_issen", base) as AshChainIssenTuning

## S4 (Edge): the aerial budget (player_max_air_actions). Enemies and the juggle rules keep the shared tuning.
static func aerial_tuning(base: AshAerialTuning) -> AshAerialTuning:
	return _modified(&"aerial", base) as AshAerialTuning
