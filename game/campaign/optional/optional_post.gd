extends RefCounted
## An optional encounter off a chapter's main road. Walking in wakes it, walking out stands it down. Nothing is saved
## and nothing is paid, so it never gates the road or a seal. A body already killed stays dead until the map is loaded
## again: leaving cannot be used to fight it twice.

const READ_REACH := 1.85

## One place. Rects are (x, z) on the floor.
class Spec:
	## [PackedScene, Vector3] per body.
	var foes: Array = []
	var attackers := 2
	var yaw := 0.0
	## Walking in here wakes the bodies.
	var wake := Rect2()
	## They stay up while Kane is inside; leaving it stands them down.
	var hold := Rect2()
	## Where the place speaks: the fight, the quiet after it and the thing to read.
	var area := Rect2()
	## Where the road points at it before it has been cleared.
	var near := Rect2()
	var near_hint := ""
	var held_hint := ""
	var quiet_hint := ""
	var read_prompt := ""
	var read_hint := ""
	var note := Vector3.ZERO
	## Node names shown and hidden by reading, if the place has them.
	var shown := ""
	var hidden := ""

var _arena: Node3D
var _spec: Spec
var _homes: Dictionary = {}  # body -> index in Spec.foes
var _down: Dictionary = {}  # index -> true
var _attackers := 1
var _read := false

func _init(arena: Node3D, spec: Spec) -> void:
	_arena = arena
	_spec = spec

## `open` is false while the chapter's own fight owns the road. Returns the hint to show, or "" elsewhere.
func advance(at: Vector3, use: bool, open: bool) -> String:
	var flat := Vector2(at.x, at.z)
	if not _homes.is_empty():
		if not open or not _spec.hold.has_point(flat): dismiss()
	elif open and not cleared() and _spec.wake.has_point(flat):
		_wake()
	if not _spec.area.has_point(flat):
		return _spec.near_hint if open and _homes.is_empty() and not cleared() and _spec.near.has_point(flat) else ""
	if not _homes.is_empty(): return _spec.held_hint
	if not cleared(): return _spec.near_hint if open else ""
	if _read: return _spec.read_hint
	if Vector2(at.x - _spec.note.x, at.z - _spec.note.z).length() > READ_REACH: return _spec.quiet_hint
	if use:
		_read = true
		_reveal()
		return _spec.read_hint
	return _spec.read_prompt % AshCampaignInteract.label()

func cleared() -> bool:
	return _down.size() == _spec.foes.size()

func owns(body: Node) -> bool:
	return _homes.has(body)

## A kill leaves the roster like any other, without a soul.
func note_death(body: Node) -> Dictionary:
	if not _homes.has(body) or not body.is_dead(): return {"accepted": false, "soul_awarded": false}
	_down[_homes[body]] = true
	_homes.erase(body)
	if _homes.is_empty():
		_arena.director.max_attackers = _attackers
	return {"accepted": true, "soul_awarded": false}

func recover(body: Node3D) -> void:
	body.global_position = _spec.foes[_homes[body]][1]
	body.set_meta(&"veyr_ground", 0.0)
	body.reset_physics_interpolation()

## Stands the living down. A route calls this before it sets the director up for its own fight.
func dismiss() -> void:
	if _homes.is_empty(): return
	for body: Node in _homes.keys():
		_arena.despawn_enemy(body)
	_homes.clear()
	_arena.director.max_attackers = _attackers

func _wake() -> void:
	_attackers = _arena.director.max_attackers
	_arena.director.max_attackers = _spec.attackers
	for index: int in _spec.foes.size():
		if _down.has(index): continue
		var enemy: Node3D = _arena._spawn_grunt(_spec.foes[index][0], _spec.foes[index][1])
		enemy.set_meta(&"veyr_ground", 0.0)
		enemy.rotation.y = _spec.yaw
		_homes[enemy] = index

func _reveal() -> void:
	var shown := _arena.find_child(_spec.shown, true, false) as Node3D if not _spec.shown.is_empty() else null
	var hidden := _arena.find_child(_spec.hidden, true, false) as Node3D if not _spec.hidden.is_empty() else null
	if shown != null: shown.show()
	if hidden != null: hidden.hide()
