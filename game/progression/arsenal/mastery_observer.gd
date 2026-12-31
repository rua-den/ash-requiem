class_name AshMasteryObserver
extends Node
## Listens to one arena run and credits Mastery XP to the weapon that landed each confirmed hit. Read-only
## toward combat. XP is held in memory and written when Kane dies, the arena is left or the window closes.

var rules: AshArsenalRules = AshStoryArsenal.RULES
var _player: Node
var _pending: Dictionary[StringName, int] = {}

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
	for weapon_id in _pending:
		store.add(weapon_id, _pending[weapon_id])
	if store.save() == OK:
		_pending.clear()

func _active_weapon() -> StringName:
	var loadout := _player.get("weapon_loadout") as WeaponLoadout
	var def := loadout.active_def() if loadout != null else null
	return def.id if def != null else &""

func _credit(weapon_id: StringName, hits: int) -> void:
	if weapon_id != &"" and hits > 0:
		_pending[weapon_id] = pending_xp(weapon_id) + hits * rules.xp_per_hit

func _on_melee_hits(_action: CombatAction, events: Array[Dictionary]) -> void:
	_credit(_active_weapon(), events.size())

func _on_issen(_kind: String, _target: Node) -> void:
	_credit(_active_weapon(), 1)

## An arrow keeps the weapon that loosed it, even when it lands after a switch.
func _on_arena_child(node: Node) -> void:
	if node is BowArrow:
		var weapon_id := _active_weapon()
		(node as BowArrow).hit.connect(func(_event: Dictionary, _receiver: HitReceiver) -> void: _credit(weapon_id, 1))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()

func _exit_tree() -> void:
	flush()
