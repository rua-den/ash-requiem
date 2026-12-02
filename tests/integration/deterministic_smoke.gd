extends Node3D

@onready var _box: MeshInstance3D = $Box


func run_fixture(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x_positions: Array[float] = []
	for _step in range(3):
		_box.position.x = rng.randf_range(-2.0, 2.0)
		x_positions.append(snappedf(_box.position.x, 0.0001))
	var assertions := 0
	var failures: Array[Dictionary] = []
	assertions += 1
	if seed_value != 20261202:
		failures.append({"code": "seed_mismatch", "message": "expected 20261202, received %d" % seed_value})
	assertions += 1
	if x_positions.size() != 3:
		failures.append({"code": "step_count", "message": "expected 3 steps, received %d" % x_positions.size()})
	assertions += 1
	if x_positions != _sequence_for_seed(seed_value):
		failures.append({"code": "sequence_mismatch", "message": "seeded primitive positions did not reproduce"})
	return {
		"id": "deterministic_smoke",
		"status": "PASS" if failures.is_empty() else "FAIL",
		"assertions": assertions,
		"failures": failures,
		"seed": seed_value,
		"steps": 3,
		"positions": x_positions,
	}


func _sequence_for_seed(seed_value: int) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var positions: Array[float] = []
	for _step in range(3):
		positions.append(snappedf(rng.randf_range(-2.0, 2.0), 0.0001))
	return positions
