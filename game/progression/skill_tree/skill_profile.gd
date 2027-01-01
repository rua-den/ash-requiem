class_name SkillProfile
extends RefCounted
## Persistent skill progress: Cinders, owned nodes with their Temper fork, Mastery per Style, presets, weapon upgrades,
## chapter rewards already paid.
## Stored as a versioned ConfigFile at `config_path` (settable; tests redirect it). A missing, corrupt or
## wrong-version file loads as an empty profile. A malformed preset is dropped alone. Either kind of damaged file is
## copied to "<path>.bak" (.bak2, ...) before a save replaces it. A chapter reward is not paid into such a file at all.

const VERSION := 1
const SECTION := "skills"
const PRESET_SLOTS := 3
## Weapon upgrade prices and the refund share.
const ARSENAL: AshArsenalRules = preload("res://game/progression/arsenal/arsenal_rules.tres")

const DEFAULT_PATH := "user://skills.cfg"

static var config_path := DEFAULT_PATH

var cinders := 0
## node id (String) -> fork ("" for unforked nodes, "a" or "b").
var unlocked: Dictionary = {}
## style name (String) -> xp.
var mastery_xp: Dictionary = {}
## character id (String) -> slot (String "0".."2") -> {node id -> fork}.
var presets: Dictionary = {}
## weapon id (String) -> upgrade level bought. Bought once; no refund or respec touches it.
var weapon_levels: Dictionary = {}
## chapter id (String) -> Cinders already paid for that chapter's best Style Rank (R02-05). Only rises; kept with the
## Cinders so one cannot be saved without the other.
var chapter_rewards: Dictionary = {}
## Set by `_read` when the file held presets, upgrade or chapter reward rows that had to be dropped.
var _dropped_parts := false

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

## Upgrade level of one weapon (0 = none), never past what this build sells.
func weapon_level(weapon_id: StringName) -> int:
	return clampi(int(weapon_levels.get(String(weapon_id), 0)), 0, ARSENAL.upgrade_costs.size())

## "" when the weapon's next upgrade can be bought, otherwise the reason.
func why_not_upgrade(weapon_id: StringName) -> String:
	if not WeaponRegistry.is_available(weapon_id):
		return "unknown weapon"
	var level := weapon_level(weapon_id)
	if level >= ARSENAL.upgrade_costs.size():
		return "fully upgraded"
	if cinders < ARSENAL.upgrade_costs[level]:
		return "not enough Cinders"
	return ""

## Buys the weapon's next upgrade level. Returns "" on success, otherwise the refusal reason (nothing changes).
func upgrade(weapon_id: StringName) -> String:
	var reason := why_not_upgrade(weapon_id)
	if reason != "":
		return reason
	var level := weapon_level(weapon_id)
	cinders -= ARSENAL.upgrade_costs[level]
	weapon_levels[String(weapon_id)] = level + 1
	return ""

## Brings what was paid for `chapter` up to `total` Cinders and saves. Returns the Cinders added, 0 when nothing is
## owed. -1 and nothing changes when the stored profile cannot be read whole or the save fails: it stays owed.
func pay_chapter_reward(chapter: StringName, total: int) -> int:
	var key := String(chapter)
	var paid := int(chapter_rewards.get(key, 0))
	var owed := total - paid
	if owed <= 0:
		return 0
	if FileAccess.file_exists(config_path):
		var stored := _read(config_path)
		if stored == null or stored._dropped_parts:
			return -1
	var before := chapter_rewards.duplicate()
	cinders += owed
	chapter_rewards[key] = total
	if save() != OK:
		cinders -= owed
		chapter_rewards = before
		return -1
	return owed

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

## Cinders a refund of a node costing `cost` gives back.
static func refund_value(cost: int) -> int:
	return cost * ARSENAL.respec_refund_permille / 1000

## Cinders a respec of everything owned gives back (floored node by node).
func respec_value(tree: SkillTree) -> int:
	var total := 0
	for id: String in unlocked:
		var node := tree.find(StringName(id))
		if node != null:
			total += refund_value(node.cost)
	return total

## Refunds one node at the refund share. Returns "" on success, otherwise the refusal reason (nothing changes).
func refund(node_id: StringName, tree: SkillTree) -> String:
	var reason := why_not_refund(node_id, tree)
	if reason != "":
		return reason
	cinders += refund_value(tree.find(node_id).cost)
	unlocked.erase(String(node_id))
	return ""

## Every owned node is refunded at the refund share. Mastery and weapon upgrades are kept.
func respec(tree: SkillTree) -> void:
	cinders += respec_value(tree)
	unlocked = {}

func save_preset(character_id: StringName, slot: int) -> bool:
	if slot < 0 or slot >= PRESET_SLOTS:
		return false
	var by_slot: Dictionary = presets.get(String(character_id), {})
	by_slot[str(slot)] = unlocked.duplicate()
	presets[String(character_id)] = by_slot
	return true

## Refunds (at the refund share) only the owned nodes the preset leaves out, switches kept forks for free, then buys
## the rest in tier order. Returns the ids that could not be bought.
func load_preset(character_id: StringName, slot: int, tree: SkillTree) -> Array[String]:
	var skipped: Array[String] = []
	var saved: Dictionary = (presets.get(String(character_id), {}) as Dictionary).get(str(slot), {})
	var ids: Array = _tier_order(saved.keys(), tree)
	var kept: Dictionary = {}
	for id: String in ids:
		var node := tree.find(StringName(id))
		if node == null or not unlocked.has(id) or not node.requires.all(func(req: StringName) -> bool: return kept.has(String(req))):
			continue
		var fork := String(saved[id])
		var valid := (fork == "a" or fork == "b") if node.has_fork() else fork == ""
		kept[id] = fork if valid else String(unlocked[id])
	for id: String in unlocked:
		var node := tree.find(StringName(id))
		if node != null and not kept.has(id):
			cinders += refund_value(node.cost)
	unlocked = kept
	for id: String in ids:
		if kept.has(id):
			continue
		if unlock(StringName(id), StringName(String(saved[id])), tree) != "":
			skipped.append(id)
	return skipped

## Drops owned nodes that are unknown or whose requirements or Mastery rank are not met (hand-edited files).
func sanitize(tree: SkillTree) -> void:
	var clean: Dictionary = {}
	var ids: Array = _tier_order(unlocked.keys(), tree)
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

## Node ids with requirements before the nodes that need them (unknown ids last).
static func _tier_order(ids: Array, tree: SkillTree) -> Array:
	var out := ids.duplicate()
	out.sort_custom(func(a: Variant, b: Variant) -> bool:
		var na := tree.find(StringName(a))
		var nb := tree.find(StringName(b))
		var ta := na.tier if na != null else 99
		var tb := nb.tier if nb != null else 99
		return ta < tb or (ta == tb and String(a) < String(b)))
	return out

func save(path: String = "") -> int:
	var target := path if path != "" else config_path
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, "cinders", cinders)
	cfg.set_value(SECTION, "unlocked", unlocked)
	cfg.set_value(SECTION, "mastery_xp", mastery_xp)
	cfg.set_value(SECTION, "presets", presets)
	cfg.set_value(SECTION, "weapon_levels", weapon_levels)
	cfg.set_value(SECTION, "chapter_rewards", chapter_rewards)
	if not UserConfig.is_blocked(target) and FileAccess.file_exists(target):
		var stored := _read(target)
		if (stored == null or stored._dropped_parts) and not UserConfig.back_up(target):
			return ERR_CANT_CREATE
	return UserConfig.save(cfg, target)

## Never fails: an unreadable file or malformed progress yields an empty profile; a malformed preset or upgrade row is
## left out.
static func load_profile(path: String = "", tree: SkillTree = null) -> SkillProfile:
	var profile := _read(path if path != "" else config_path)
	if profile == null:
		return SkillProfile.new()
	profile.sanitize(tree if tree != null else SkillTree.shared())
	return profile

## The stored profile without its malformed presets, upgrade and chapter reward rows, or null when the file is missing, unreadable or malformed.
static func _read(path: String) -> SkillProfile:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section(SECTION):
		return null
	# false stands for a missing key: no field accepts a bool, and get_value rejects a null default.
	var version: Variant = cfg.get_value(SECTION, "version", false)
	# Check the type first: comparing a String or Array with an int is a script error.
	if (typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT) or version != VERSION:
		return null
	var c: Variant = cfg.get_value(SECTION, "cinders", false)
	var u: Variant = cfg.get_value(SECTION, "unlocked", false)
	var m: Variant = cfg.get_value(SECTION, "mastery_xp", false)
	var p: Variant = cfg.get_value(SECTION, "presets", false)
	if typeof(c) != TYPE_INT or c < 0 or not _is_build(u) or typeof(m) != TYPE_DICTIONARY:
		return null
	for key: Variant in (m as Dictionary):
		if typeof(key) != TYPE_STRING or typeof((m as Dictionary)[key]) != TYPE_INT or (m as Dictionary)[key] < 0:
			return null
	var profile := SkillProfile.new()
	profile.cinders = c
	profile.unlocked = (u as Dictionary).duplicate()
	profile.mastery_xp = (m as Dictionary).duplicate()
	profile._read_presets(p)
	# Both absent in files written before they existed.
	profile._read_counts(cfg.get_value(SECTION, "weapon_levels", {}), profile.weapon_levels)
	profile._read_counts(cfg.get_value(SECTION, "chapter_rewards", {}), profile.chapter_rewards)
	return profile

## Takes the well-formed id -> count rows of `value` into `out` and notes whether any had to be left out.
func _read_counts(value: Variant, out: Dictionary) -> void:
	if typeof(value) != TYPE_DICTIONARY:
		_dropped_parts = true
		return
	for id: Variant in (value as Dictionary):
		var count: Variant = (value as Dictionary)[id]
		if typeof(id) != TYPE_STRING or typeof(count) != TYPE_INT or count < 0:
			_dropped_parts = true
			continue
		out[id] = count

## Takes the well-formed character -> slot -> build entries of `value` and notes whether any had to be left out.
func _read_presets(value: Variant) -> void:
	if typeof(value) != TYPE_DICTIONARY:
		_dropped_parts = true
		return
	for character: Variant in (value as Dictionary):
		var slots: Variant = (value as Dictionary)[character]
		if typeof(character) != TYPE_STRING or typeof(slots) != TYPE_DICTIONARY:
			_dropped_parts = true
			continue
		var kept: Dictionary = {}
		for slot: Variant in (slots as Dictionary):
			var build: Variant = (slots as Dictionary)[slot]
			if typeof(slot) != TYPE_STRING or not _is_build(build):
				_dropped_parts = true
				continue
			kept[slot] = (build as Dictionary).duplicate()
		presets[character] = kept

## A node id -> fork map, both Strings.
static func _is_build(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	for key: Variant in (value as Dictionary):
		if typeof(key) != TYPE_STRING or typeof((value as Dictionary)[key]) != TYPE_STRING:
			return false
	return true
