class_name AshR2TrainingSession
extends RefCounted
## The explicit Training prototype's selection lives only in RAM. A one-shot token
## admits one arena, never another practice mode or an ordinary standalone scene.
## The bound arena is weak; the only route that preserves a token is genuine retry.

static var _ids: Array[StringName] = []
static var _choices: Dictionary = {}
static var _pending := false
static var _arena_ref: WeakRef

static func begin(ids: Array[StringName], choices: Dictionary) -> bool:
	if _pending or _bound() != null or BossRematch.chapter != &"" or not _valid_selection(ids, choices):
		return false
	_ids = ids.duplicate()
	_choices = {}
	for raw: Variant in choices:
		var selection := StringName(choices[raw])
		if selection != &"":
			_choices[StringName(raw)] = selection
	_pending = true
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	return true

## A selection can only refer to an equipped weapon and a validated exact resource.
static func _valid_selection(ids: Array[StringName], choices: Dictionary) -> bool:
	if not WeaponRegistry.is_valid_loadout_ids(ids):
		return false
	var seen := {}
	for raw: Variant in choices:
		if not (raw is String or raw is StringName) or not (choices[raw] is String or choices[raw] is StringName):
			return false
		var id := StringName(raw)
		if not ids.has(id) or seen.has(id):
			return false
		seen[id] = true
		var selected := StringName(choices[raw])
		if selected != &"" and (selected != AshR2SkillCatalog.alternate_id(id)
				or AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(id)) == null):
			return false
	return true

static func _strict_mode() -> bool:
	return PlaytestSession.mode == PlaytestSession.Mode.TRAINING and not PlaytestSession.tutorial \
		and not PlaytestSession.endless and not BossRematch.active() and BossRematch.chapter == &""

## Only the actual standalone Training arena can consume the token, not an
## authored map using the arena script or another scene/node.
static func _valid_arena(arena: Node) -> bool:
	return is_instance_valid(arena) and arena is Node3D and arena.scene_file_path == PlaytestSession.ARENA_SCENE \
		and "campaign_stage" in arena and int(arena.get("campaign_stage")) == 0

static func _bound() -> Node:
	return _arena_ref.get_ref() as Node if _arena_ref != null else null

static func claim(arena: Node) -> bool:
	if not _pending:
		return false
	if not _valid_arena(arena) or not _strict_mode() or _bound() != null or not _valid_selection(_ids, _choices):
		clear()
		return false
	_pending = false
	_arena_ref = weakref(arena)
	return true

static func active_for(arena: Node) -> bool:
	return is_instance_valid(arena) and _bound() == arena and _strict_mode()

static func active_for_player(player: Node) -> bool:
	if not is_instance_valid(player):
		return false
	var host := player.get_parent()
	return active_for(host) and "player" in host and host.get("player") == player

static func loadout_for(arena: Node) -> WeaponLoadout:
	return WeaponRegistry.build_loadout(_ids) if active_for(arena) else null

static func chosen_for(player: Node, weapon_id: StringName) -> StringName:
	return StringName(_choices.get(weapon_id, &"")) if active_for_player(player) and _ids.has(weapon_id) else &""

static func prepare_restart(arena: Node) -> bool:
	if not active_for(arena) or _pending or not _valid_selection(_ids, _choices):
		return false
	_pending = true
	return true

static func release(arena: Node) -> void:
	if not is_instance_valid(arena) or _bound() != arena:
		return
	_arena_ref = null
	if not _pending or not _strict_mode():
		clear()

static func clear() -> void:
	_ids.clear()
	_choices.clear()
	_pending = false
	_arena_ref = null

static func clean_power(_weapon_id: StringName) -> Dictionary:
	return {"skill_b": true, "a_plus": false, "b_plus": false, "damage_mult": 1.0, "cooldown_mult": 1.0}
