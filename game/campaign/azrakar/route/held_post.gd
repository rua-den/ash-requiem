extends RefCounted
## Optional shelf off the slab road. A chain presses the ground, a spear takes whoever backs out of it.
## Nothing here is saved and nothing is paid: leaving stands the pair down, a reload restores the post.
const Plan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const CHAIN := preload("res://game/enemy/chainbearer/chainbearer.tscn")
const SPEAR := preload("res://game/enemy/lancer/lancer.tscn")
const READ_REACH := 1.85
const HELD_HINT := "The cohort's post   /   walk back to the road to leave it"
const QUIET_HINT := "The post is quiet   /   a ladder is still tied at its near edge"
const READ_PROMPT := "%s   ·   Unroll the post's ladder"
const READ_HINT := "Their ladder was still tied   /   they had a way down and held the line"

var _arena: Node3D
var _homes: Dictionary = {}
var _attackers := 1
var _cleared := false
var _read := false

func _init(arena: Node3D) -> void:
	_arena = arena

## `open` is false once the surrender fight owns the road. Returns the hint to show, or "" off the shelf.
func advance(at: Vector3, use: bool, open: bool) -> String:
	var across := at.z > Plan.SHELF.position.y and at.z < Plan.SHELF.end.y
	if not _homes.is_empty():
		if not open or at.x > Plan.SHELF_LEAVE: _stand_down()
	elif open and not _cleared and across and at.x < Plan.SHELF_ENTER:
		_wake()
	if not across or at.x > -8.2: return ""
	if not _homes.is_empty(): return HELD_HINT
	if not _cleared: return ""
	if _read: return READ_HINT
	if Vector2(at.x - Plan.POST_LADDER.x, at.z - Plan.POST_LADDER.z).length() > READ_REACH: return QUIET_HINT
	if use:
		_read = true
		_show_ladder()
		return READ_HINT
	return READ_PROMPT % AshCampaignInteract.label()

func owns(body: Node) -> bool:
	return _homes.has(body)

## A kill leaves the roster like any other, without a soul.
func note_death(body: Node) -> Dictionary:
	if not _homes.has(body) or not body.is_dead(): return {"accepted": false, "soul_awarded": false}
	_homes.erase(body)
	if _homes.is_empty():
		_cleared = true
		_arena.director.max_attackers = _attackers
	return {"accepted": true, "soul_awarded": false}

func recover(body: Node3D) -> void:
	body.global_position = _homes[body]
	body.set_meta(&"veyr_ground", 0.0)
	body.reset_physics_interpolation()

func _wake() -> void:
	_attackers = _arena.director.max_attackers
	_arena.director.max_attackers = 2
	for row: Array in [[CHAIN, Plan.POST_CHAIN], [SPEAR, Plan.POST_SPEAR]]:
		var enemy: Node3D = _arena._spawn_grunt(row[0], row[1])
		enemy.set_meta(&"veyr_ground", 0.0)
		enemy.rotation.y = -PI * 0.5
		_homes[enemy] = row[1]

func _stand_down() -> void:
	for body: Node in _homes.keys():
		_arena.despawn_enemy(body)
	_homes.clear()
	_arena.director.max_attackers = _attackers

func _show_ladder() -> void:
	var down := _arena.find_child("PostLadderDown", true, false) as Node3D
	var rolled := _arena.find_child("PostLadderRolled", true, false) as Node3D
	if down != null: down.show()
	if rolled != null: rolled.hide()
