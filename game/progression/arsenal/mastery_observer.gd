class_name AshMasteryObserver
extends Node
## Listens to one arena run and credits Mastery XP to the weapon that landed each hit that took health (a blocked
## or projected hit pays nothing), up to the per-run cap. Read-only toward combat. XP is held in memory and written
## when Kane dies, the run ends, the arena is left or the window closes.

const HANDOFF := &"weapon_mastery_map_handoff"

var rules: AshArsenalRules = AshStoryArsenal.RULES
var _player: Node
var _pending: Dictionary[StringName, int] = {}
## XP this run has credited per weapon, saved or not: what the cap is measured against.
var _earned: Dictionary[StringName, int] = {}
## The Issen event last paid for, so a refused strike cannot pay for the one before it.
var _last_issen: Dictionary = {}
## Rows of actual successful writes in this attempt, including a previous connected map.
var _committed: Dictionary = {}

func committed_rows() -> Dictionary:
	return _committed.duplicate(true)

func has_pending() -> bool:
	return not _pending.is_empty()

## Only a genuine map crossing supplies this transient handoff. A retry/abandon never does.
func pass_to_next_map(run: RefCounted) -> void:
	run.set_meta(HANDOFF, {"run": run.get("run_id"), "rows": committed_rows(), "pending": _pending.duplicate()})

func enter_map(run: RefCounted) -> void:
	if not run.has_meta(HANDOFF):
		return
	var data: Dictionary = run.get_meta(HANDOFF)
	run.remove_meta(HANDOFF)
	if data.run == run.get("run_id"):
		_committed = data.rows
		_pending.assign(data.pending)

## `arena` is the node the player and its projectiles are children of.
func bind(arena: Node, player: Node) -> void:
	_player = player
	player.connect("melee_hits_confirmed", _on_melee_hits)
	player.connect("issen_performed", _on_issen)
	player.connect("died", flush)
	arena.child_entered_tree.connect(_on_arena_child)

func pending_xp(weapon_id: StringName) -> int:
	return _pending.get(weapon_id, 0)

## Adds the held XP to the saved file. Kept for the next call when the write fails.
func flush() -> void:
	if _pending.is_empty():
		return
	var store := AshWeaponMastery.load_saved()
	var writes := {}
	for weapon_id in _pending:
		var before := store.xp_of(weapon_id)
		store.add(weapon_id, _pending[weapon_id])
		var after := store.xp_of(weapon_id)
		var row: Dictionary = _committed.get(weapon_id, {"xp_before": before, "rank_before": rules.rank_for(before), "xp_delta": 0}).duplicate()
		row["xp_delta"] = int(row.xp_delta) + _pending[weapon_id]
		row["xp_after"] = after
		row["rank_after"] = rules.rank_for(after)
		writes[weapon_id] = row
	if store.save() == OK:
		_committed.merge(writes, true)
		_pending.clear()

func _active_weapon() -> StringName:
	var loadout := _player.get("weapon_loadout") as WeaponLoadout
	var def := loadout.active_def() if loadout != null else null
	return def.id if def != null else &""

func _credit(weapon_id: StringName, hits: int) -> void:
	if weapon_id == &"" or hits <= 0:
		return
	var paid: int = _earned.get(weapon_id, 0)
	var gain := mini(hits * rules.xp_per_hit, rules.run_xp_cap - paid)
	if gain <= 0:
		return
	_earned[weapon_id] = paid + gain
	_pending[weapon_id] = pending_xp(weapon_id) + gain

static func _drew_blood(event: Dictionary) -> bool:
	return float(event.get("health_after", 0.0)) < float(event.get("health_before", 0.0))

func _on_melee_hits(_action: CombatAction, events: Array[Dictionary]) -> void:
	_credit(_active_weapon(), events.filter(_drew_blood).size())

func _on_issen(_kind: String, target: Node) -> void:
	var receiver := target.get_node_or_null("HitReceiver") as HitReceiver if is_instance_valid(target) else null
	if receiver == null:
		return
	var event := receiver.last_event
	if String(event.get("style_event", "")).begins_with("issen_") and _drew_blood(event) and not is_same(event, _last_issen):
		_last_issen = event
		_credit(_active_weapon(), 1)

## An arrow keeps the weapon that loosed it, even when it lands after a switch.
func _on_arena_child(node: Node) -> void:
	if node is BowArrow:
		var weapon_id := _active_weapon()
		(node as BowArrow).hit.connect(func(event: Dictionary, _receiver: HitReceiver) -> void: _credit(weapon_id, int(_drew_blood(event))))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()

func _exit_tree() -> void:
	flush()
