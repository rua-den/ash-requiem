extends SmokeBase
## R-3-01: target choice does not depend on roster order.
##   godot --headless --path . --script res://tests/playtest/target_tie_smoke.gd

func _run() -> void:
	_lock_ties()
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
