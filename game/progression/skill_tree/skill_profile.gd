class_name SkillProfile
extends RefCounted
## Persistent skill progress: Cinders, owned nodes with their Temper fork, Mastery per Style, presets.
## Stored as a versioned ConfigFile at `config_path` (settable; tests redirect it). A missing, corrupt or
## wrong-version file loads as an empty profile.

const VERSION := 1
const SECTION := "skills"
const PRESET_SLOTS := 3

const DEFAULT_PATH := "user://skills.cfg"

static var config_path := DEFAULT_PATH

var cinders := 0
## node id (String) -> fork ("" for unforked nodes, "a" or "b").
var unlocked: Dictionary = {}
## style name (String) -> xp.
var mastery_xp: Dictionary = {}
## character id (String) -> slot (String "0".."2") -> {node id -> fork}.
var presets: Dictionary = {}

func is_unlocked(node_id: StringName) -> bool:
	return unlocked.has(String(node_id))

func fork_of(node_id: StringName) -> StringName:
	return StringName(String(unlocked.get(String(node_id), "")))

func mastery_rank(style: SkillNode.Style, tree: SkillTree) -> int:
	var xp := int(mastery_xp.get(String(SkillNode.STYLE_NAMES[style]), 0))
	var rank := 0
	for threshold in tree.mastery_xp_thresholds:
		if xp >= threshold:
			rank += 1
	return rank

## Adds Mastery xp (never negative), capped at the top threshold. Returns the new rank.
func add_mastery_xp(style: SkillNode.Style, amount: int, tree: SkillTree) -> int:
	var key := String(SkillNode.STYLE_NAMES[style])
	var top: int = tree.mastery_xp_thresholds[tree.mastery_xp_thresholds.size() - 1] if tree.max_rank() > 0 else 0
	mastery_xp[key] = mini(int(mastery_xp.get(key, 0)) + maxi(amount, 0), top)
	return mastery_rank(style, tree)

## "" when the node can be bought with `fork`, otherwise the reason.
func why_not(node: SkillNode, fork: StringName, tree: SkillTree) -> String:
	if node == null:
		return "unknown node"
	if is_unlocked(node.id):
		return "already owned"
	if cinders < node.cost:
		return "not enough Cinders"
	for req in node.requires:
		if not is_unlocked(req):
			return "missing requirement %s" % req
	if mastery_rank(node.style, tree) < node.mastery_rank_required:
		return "needs %s mastery rank %d" % [node.style_name(), node.mastery_rank_required]
	if node.has_fork() and fork != &"a" and fork != &"b":
		return "choose fork a or b"
	if not node.has_fork() and fork != &"":
		return "node has no fork"
	return ""

## Buys a node. Returns "" on success, otherwise the refusal reason (nothing changes).
func unlock(node_id: StringName, fork: StringName, tree: SkillTree) -> String:
	var node := tree.find(node_id)
	var reason := why_not(node, fork, tree)
	if reason != "":
		return reason
	cinders -= node.cost
	unlocked[String(node.id)] = String(fork)
	return ""

## Switches the fork of an owned node. Free (equal cost), returns "" on success.
func set_fork(node_id: StringName, fork: StringName, tree: SkillTree) -> String:
	var node := tree.find(node_id)
	if node == null or not is_unlocked(node_id):
		return "not owned"
	if not node.has_fork() or (fork != &"a" and fork != &"b"):
		return "invalid fork"
	unlocked[String(node_id)] = String(fork)
	return ""

## Owned nodes that list `node_id` as a requirement.
func dependents_of(node_id: StringName, tree: SkillTree) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: String in unlocked:
		var node := tree.find(StringName(id))
		if node != null and node.requires.has(node_id):
			out.append(node.id)
	return out

## "" when the node can be refunded alone, otherwise the reason (a node others build on stays).
func why_not_refund(node_id: StringName, tree: SkillTree) -> String:
	if tree.find(node_id) == null or not is_unlocked(node_id):
		return "not owned"
	if not dependents_of(node_id, tree).is_empty():
		return "other owned nodes need it"
	return ""

## Refunds one node in full. Returns "" on success, otherwise the refusal reason (nothing changes).
func refund(node_id: StringName, tree: SkillTree) -> String:
	var reason := why_not_refund(node_id, tree)
	if reason != "":
		return reason
	cinders += tree.find(node_id).cost
	unlocked.erase(String(node_id))
	return ""

## Free respec: every owned node is refunded in full. Mastery is kept.
func respec(tree: SkillTree) -> void:
	for id: String in unlocked:
		var node := tree.find(StringName(id))
		if node != null:
			cinders += node.cost
	unlocked = {}

func save_preset(character_id: StringName, slot: int) -> bool:
	if slot < 0 or slot >= PRESET_SLOTS:
		return false
	var by_slot: Dictionary = presets.get(String(character_id), {})
	by_slot[str(slot)] = unlocked.duplicate()
	presets[String(character_id)] = by_slot
	return true

## Respecs, then buys the preset's nodes in tier order. Returns the ids that could not be bought.
func load_preset(character_id: StringName, slot: int, tree: SkillTree) -> Array[String]:
	var skipped: Array[String] = []
	var saved: Dictionary = (presets.get(String(character_id), {}) as Dictionary).get(str(slot), {})
	respec(tree)
	var ids: Array = saved.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		var na := tree.find(StringName(a))
		var nb := tree.find(StringName(b))
		var ta := na.tier if na != null else 99
		var tb := nb.tier if nb != null else 99
		return ta < tb or (ta == tb and String(a) < String(b)))
	for id: String in ids:
		if unlock(StringName(id), StringName(String(saved[id])), tree) != "":
			skipped.append(id)
	return skipped

## Drops owned nodes that are unknown or whose requirements or Mastery rank are not met (hand-edited files).
func sanitize(tree: SkillTree) -> void:
	var clean: Dictionary = {}
	var ids: Array = unlocked.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		var na := tree.find(StringName(a))
		var nb := tree.find(StringName(b))
		var ta := na.tier if na != null else 99
		var tb := nb.tier if nb != null else 99
		return ta < tb or (ta == tb and String(a) < String(b)))
	for id: String in ids:
		var node := tree.find(StringName(id))
		if node == null:
			continue
		var fork := String(unlocked[id])
		if node.has_fork() != (fork != ""):
			continue
		if node.has_fork() and fork != "a" and fork != "b":
			continue
		var ok := mastery_rank(node.style, tree) >= node.mastery_rank_required
		for req in node.requires:
			ok = ok and clean.has(String(req))
		if ok:
			clean[id] = fork
	unlocked = clean

func save(path: String = "") -> int:
	var target := path if path != "" else config_path
	# The debug max-profile override must never overwrite the real profile on disk.
	if SkillTreeFlags.smoke_override() != &"" and target == DEFAULT_PATH:
		return OK
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, "cinders", cinders)
	cfg.set_value(SECTION, "unlocked", unlocked)
	cfg.set_value(SECTION, "mastery_xp", mastery_xp)
	cfg.set_value(SECTION, "presets", presets)
	return UserConfig.save(cfg, target)

## Never fails: anything unreadable or malformed yields an empty profile.
static func load_profile(path: String = "", tree: SkillTree = null) -> SkillProfile:
	var profile := SkillProfile.new()
	var cfg := ConfigFile.new()
	if cfg.load(path if path != "" else config_path) != OK:
		return profile
	if not cfg.has_section(SECTION) or cfg.get_value(SECTION, "version", -1) != VERSION:
		return profile
	var c: Variant = cfg.get_value(SECTION, "cinders", null)
	var u: Variant = cfg.get_value(SECTION, "unlocked", null)
	var m: Variant = cfg.get_value(SECTION, "mastery_xp", null)
	var p: Variant = cfg.get_value(SECTION, "presets", null)
	if typeof(c) != TYPE_INT or c < 0 or typeof(u) != TYPE_DICTIONARY or typeof(m) != TYPE_DICTIONARY or typeof(p) != TYPE_DICTIONARY:
		return profile
	for key: Variant in (u as Dictionary):
		if typeof(key) != TYPE_STRING or typeof((u as Dictionary)[key]) != TYPE_STRING:
			return profile
	for key: Variant in (m as Dictionary):
		if typeof(key) != TYPE_STRING or typeof((m as Dictionary)[key]) != TYPE_INT or (m as Dictionary)[key] < 0:
			return profile
	profile.cinders = c
	profile.unlocked = (u as Dictionary).duplicate()
	profile.mastery_xp = (m as Dictionary).duplicate()
	profile.presets = (p as Dictionary).duplicate(true)
	profile.sanitize(tree if tree != null else SkillTree.shared())
	return profile
