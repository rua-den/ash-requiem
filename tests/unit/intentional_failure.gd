extends RefCounted


func run_fixture() -> Dictionary:
	var expected := 7
	var actual := 6
	var failures: Array[Dictionary] = []
	if expected != actual:
		failures.append({"code": "intentional_failure_sentinel", "message": "expected %d, observed %d" % [expected, actual]})
	return {
		"id": "intentional_failure",
		"status": "PASS" if failures.is_empty() else "FAIL",
		"assertions": 1,
		"failures": failures,
	}
