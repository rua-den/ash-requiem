extends SmokeBase
## R-3-01 / R-3-02: target choice does not depend on roster order, and melee aim assist respects the
## selector's height and sight rules without giving up launched enemies.
##   godot --headless --path . --script res://tests/playtest/target_tie_smoke.gd

const TARGETING := preload("res://game/player/player_targeting.gd")

class Stub extends Node3D:
	var stable_id := 0
	var alive := true
	var enabled := true
	var airborne := false
	func is_airborne() -> bool:
		return airborne

func _stub(id: int, at: Vector3) -> Stub:
	var stub := Stub.new()
	stub.stable_id = id
	root.add_child(stub)
	stub.global_position = at
	return stub

func _run() -> void:
	_lock_ties()
	_melee_ties()
	_melee_height_and_sight()
	_finish("TARGET_TIE_SMOKE")

func _row(id: int, distance: float) -> Dictionary:
	return {"id": id, "distance": distance, "soft_eligible": false, "globally_eligible": true, "score": 0.0}

func _lock_ties() -> void:
	var selector := AshTargetSelector.new()
	var rows: Array[Dictionary] = [_row(1, 10.00001), _row(2, 10.0)]
	var forward := int(selector._best_lock(rows)["id"])
	rows.reverse()
	var backward := int(selector._best_lock(rows)["id"])
	_check(forward == 1 and backward == 1, "near-equal lock distances pick the lowest ID in any order (%d, %d)" % [forward, backward])
	rows = [_row(1, 10.5), _row(2, 10.0)]
	_check(int(selector._best_lock(rows)["id"]) == 2, "a clearly nearer target still wins the lock")
	selector.free()

func _facing(targeting: RefCounted, candidates: Array) -> Vector3:
	targeting.set_candidates(candidates)
	return targeting.melee_aim(Vector3.ZERO, Vector3.FORWARD).facing

func _melee_ties() -> void:
	var targeting: RefCounted = TARGETING.new()
	var left := _stub(2, Vector3(-1.0, 0.0, -1.732))
	var right := _stub(1, Vector3(1.0, 0.0, -1.732))
	var a := _facing(targeting, [left, right])
	var b := _facing(targeting, [right, left])
	_check(a == b and a.x > 0.0, "equal melee distances pick the lowest ID in any order (%s, %s)" % [a, b])
	left.free()
	right.free()

func _melee_height_and_sight() -> void:
	var targeting: RefCounted = TARGETING.new()
	var at := Vector3(1.0, 0.0, -2.0)
	var stub := _stub(7, at + Vector3.UP * 4.0)
	_check(_facing(targeting, [stub]) == Vector3.FORWARD, "a grounded target 4 m above gets no aim assist")
	stub.airborne = true
	_check(_facing(targeting, [stub]).x > 0.4, "a launched enemy 4 m up is still assisted")
	stub.airborne = false
	stub.global_position = at
	targeting.set_candidates([stub])
	_check(targeting.melee_aim(Vector3.UP * 4.0, Vector3.FORWARD).has_target, "attacking down from above is still assisted")
	for row: Array in [["blocked_los", false], ["off_screen", false], ["behind_camera", false], ["eligible", true], ["out_of_range", true]]:
		targeting.snapshot = {"candidates": [{"id": 7, "global_reason": row[0]}]}
		_check(_facing(targeting, [stub]).x > 0.4 if row[1] else _facing(targeting, [stub]) == Vector3.FORWARD,
			"selector reason %s: assist %s" % [row[0], row[1]])
	stub.airborne = true
	targeting.snapshot = {"candidates": [{"id": 7, "global_reason": "off_screen"}]}
	_check(_facing(targeting, [stub]).x > 0.4, "a launched enemy above the view edge is still assisted")
	targeting.snapshot = {"candidates": [{"id": 7, "global_reason": "blocked_los"}]}
	_check(_facing(targeting, [stub]) == Vector3.FORWARD, "a wall still blocks assist on a launched enemy")
	stub.free()
