extends SceneTree

const DEFAULT_SEED := 20261202
const SMOKE_ID := "deterministic_smoke"
const FAILURE_ID := "intentional_failure"
const SMOKE_SCENE := "res://tests/integration/deterministic_smoke.tscn"
const INPUT_PROBE_SCRIPT := "res://tests/integration/p2_f01_input_probe.gd"
const MOTOR_PROBE_SCRIPT := "res://tests/integration/p2_f02_motor_probe.gd"
const CAMERA_PROBE_SCRIPT := "res://tests/integration/p2_f03_camera_probe.gd"
const TARGETING_PROBE_SCRIPT := "res://tests/integration/p2_f04_targeting_probe.gd"
const COMBAT_ACTION_PROBE_SCRIPT := "res://tests/unit/p2_f05_combat_action_probe.gd"
const ACTION_RUNNER_PROBE_SCRIPT := "res://tests/integration/p2_f06_action_probe.gd"
const ANIMATION_PROBE_SCRIPT := "res://tests/integration/p2_f07_animation_probe.gd"
const HIT_PROBE_SCRIPT := "res://tests/integration/p2_f08_hit_probe.gd"
const HITSTOP_PROBE_SCRIPT := "res://tests/integration/p2_f09_hitstop_probe.gd"
const COMBAT_DEBUG_PROBE_SCRIPT := "res://tests/integration/p2_f10_combat_debug_probe.gd"
const COMBAT_CORE_PROBE_SCRIPT := "res://tests/integration/p2_f11_core_probe.gd"
const LIGHT_CHAIN_PROBE_SCRIPT := "res://tests/integration/p3_f01_light_chain_probe.gd"
const HEAVY_BRANCH_PROBE_SCRIPT := "res://tests/integration/p3_f02_heavy_branch_probe.gd"
const FAILURE_SCRIPT := "res://tests/unit/intentional_failure.gd"

var _results: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if "--p2-f06-replay" in OS.get_cmdline_args():
		var log_name := "p2-f06-replay"
		for argument in OS.get_cmdline_args():
			if String(argument).begins_with("--p2-f06-log-name="):
				log_name = String(argument).trim_prefix("--p2-f06-log-name=")
		print("P2_F06_REPLAY %s" % log_name)
	await _run_smoke()
	if OS.get_environment("AR_TEST_INCLUDE_FAILURE") == "1":
		_run_intentional_failure()
	_emit_summary()


func _run_smoke() -> void:
	if not ResourceLoader.exists(SMOKE_SCENE):
		_results.append(_failure(SMOKE_ID, "fixture_missing", "required scene %s was not found" % SMOKE_SCENE))
		return
	var packed := load(SMOKE_SCENE) as PackedScene
	if packed == null:
		_results.append(_failure(SMOKE_ID, "fixture_malformed", "scene %s did not load as PackedScene" % SMOKE_SCENE))
		return
	var fixture := packed.instantiate()
	if fixture == null or not fixture.has_method("run_fixture"):
		if fixture != null:
			fixture.free()
		_results.append(_failure(SMOKE_ID, "fixture_malformed", "scene must instantiate a node with run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if is_instance_valid(fixture):
		_results.append(_failure(SMOKE_ID, "cleanup_failed", "fixture remained alive after queue_free and one process frame"))
	elif not _valid_result(result, SMOKE_ID):
		_results.append(_failure(SMOKE_ID, "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)
	await _run_input_probe()
	await _run_motor_probe()
	await _run_camera_probe()
	await _run_targeting_probe()
	await _run_combat_action_probe()
	await _run_action_runner_probe()
	await _run_animation_probe()
	await _run_hit_probe()
	await _run_hitstop_probe()
	await _run_combat_debug_probe()
	await _run_combat_core_probe()
	await _run_light_chain_probe()
	await _run_heavy_branch_probe()

func _run_heavy_branch_probe() -> void:
	if not ResourceLoader.exists(HEAVY_BRANCH_PROBE_SCRIPT):
		_results.append(_failure("p3_f02_heavy_branch_probe", "fixture_missing", "required script %s was not found" % HEAVY_BRANCH_PROBE_SCRIPT)); return
	var script := load(HEAVY_BRANCH_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p3_f02_heavy_branch_probe", "fixture_malformed", "script must provide run_fixture(seed)")); return
	root.add_child(fixture); await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free(); await process_frame
	if not _valid_result(result, "p3_f02_heavy_branch_probe"):
		_results.append(_failure("p3_f02_heavy_branch_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else: _results.append(result)

func _run_light_chain_probe() -> void:
	if not ResourceLoader.exists(LIGHT_CHAIN_PROBE_SCRIPT):
		_results.append(_failure("p3_f01_light_chain_probe", "fixture_missing", "required script %s was not found" % LIGHT_CHAIN_PROBE_SCRIPT)); return
	var script := load(LIGHT_CHAIN_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p3_f01_light_chain_probe", "fixture_malformed", "script must provide run_fixture(seed)")); return
	root.add_child(fixture); await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free(); await process_frame
	if not _valid_result(result, "p3_f01_light_chain_probe"):
		_results.append(_failure("p3_f01_light_chain_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else: _results.append(result)

func _run_combat_core_probe() -> void:
	if not ResourceLoader.exists(COMBAT_CORE_PROBE_SCRIPT):
		_results.append(_failure("p2_f11_core_probe", "fixture_missing", "required script %s was not found" % COMBAT_CORE_PROBE_SCRIPT)); return
	var script := load(COMBAT_CORE_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f11_core_probe", "fixture_malformed", "script must provide run_fixture(seed)")); return
	root.add_child(fixture); await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free(); await process_frame
	if not _valid_result(result, "p2_f11_core_probe"):
		_results.append(_failure("p2_f11_core_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else: _results.append(result)

func _run_combat_debug_probe() -> void:
	if not ResourceLoader.exists(COMBAT_DEBUG_PROBE_SCRIPT):
		_results.append(_failure("p2_f10_combat_debug_probe", "fixture_missing", "required script %s was not found" % COMBAT_DEBUG_PROBE_SCRIPT)); return
	var script := load(COMBAT_DEBUG_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f10_combat_debug_probe", "fixture_malformed", "script must provide run_fixture(seed)")); return
	root.add_child(fixture); await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free(); await process_frame
	if not _valid_result(result, "p2_f10_combat_debug_probe"):
		_results.append(_failure("p2_f10_combat_debug_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else: _results.append(result)

func _run_hit_probe() -> void:
	if not ResourceLoader.exists(HIT_PROBE_SCRIPT):
		_results.append(_failure("p2_f08_hit_probe", "fixture_missing", "required script %s was not found" % HIT_PROBE_SCRIPT)); return
	var script := load(HIT_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f08_hit_probe", "fixture_malformed", "script must provide run_fixture(seed)")); return
	root.add_child(fixture); await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free(); await process_frame
	if not _valid_result(result, "p2_f08_hit_probe"):
		_results.append(_failure("p2_f08_hit_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else: _results.append(result)

func _run_hitstop_probe() -> void:
	if not ResourceLoader.exists(HITSTOP_PROBE_SCRIPT):
		_results.append(_failure("p2_f09_hitstop_probe", "fixture_missing", "required script %s was not found" % HITSTOP_PROBE_SCRIPT)); return
	var script := load(HITSTOP_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f09_hitstop_probe", "fixture_malformed", "script must provide run_fixture(seed)")); return
	root.add_child(fixture); await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free(); await process_frame
	if not _valid_result(result, "p2_f09_hitstop_probe"):
		_results.append(_failure("p2_f09_hitstop_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else: _results.append(result)

func _run_animation_probe() -> void:
	if not ResourceLoader.exists(ANIMATION_PROBE_SCRIPT):
		_results.append(_failure("p2_f07_animation_probe", "fixture_missing", "required script %s was not found" % ANIMATION_PROBE_SCRIPT))
		return
	var script := load(ANIMATION_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f07_animation_probe", "fixture_malformed", "script must provide run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if not _valid_result(result, "p2_f07_animation_probe"):
		_results.append(_failure("p2_f07_animation_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)

func _run_action_runner_probe() -> void:
	if not ResourceLoader.exists(ACTION_RUNNER_PROBE_SCRIPT):
		_results.append(_failure("p2_f06_action_probe", "fixture_missing", "required script %s was not found" % ACTION_RUNNER_PROBE_SCRIPT))
		return
	var script := load(ACTION_RUNNER_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f06_action_probe", "fixture_malformed", "script must provide run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if not _valid_result(result, "p2_f06_action_probe"):
		_results.append(_failure("p2_f06_action_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)

func _run_combat_action_probe() -> void:
	if not ResourceLoader.exists(COMBAT_ACTION_PROBE_SCRIPT):
		_results.append(_failure("p2_f05_combat_action_probe", "fixture_missing", "required script %s was not found" % COMBAT_ACTION_PROBE_SCRIPT))
		return
	var script := load(COMBAT_ACTION_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f05_combat_action_probe", "fixture_malformed", "script must provide run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if not _valid_result(result, "p2_f05_combat_action_probe"):
		_results.append(_failure("p2_f05_combat_action_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)

func _run_targeting_probe() -> void:
	if not ResourceLoader.exists(TARGETING_PROBE_SCRIPT):
		_results.append(_failure("p2_f04_targeting_probe", "fixture_missing", "required script %s was not found" % TARGETING_PROBE_SCRIPT))
		return
	var script := load(TARGETING_PROBE_SCRIPT) as Script
	if script == null or not script.can_instantiate():
		_results.append(_failure("p2_f04_targeting_probe", "script_parse_failed", "script %s failed to load" % TARGETING_PROBE_SCRIPT))
		return
	var fixture: Variant = script.new()
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f04_targeting_probe", "fixture_malformed", "script must provide run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if not _valid_result(result, "p2_f04_targeting_probe"):
		_results.append(_failure("p2_f04_targeting_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)

func _run_camera_probe() -> void:
	if not ResourceLoader.exists(CAMERA_PROBE_SCRIPT):
		_results.append(_failure("p2_f03_camera_probe", "fixture_missing", "required script %s was not found" % CAMERA_PROBE_SCRIPT))
		return
	var script := load(CAMERA_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f03_camera_probe", "fixture_malformed", "script must provide run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if not _valid_result(result, "p2_f03_camera_probe"):
		_results.append(_failure("p2_f03_camera_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)

func _run_motor_probe() -> void:
	if not ResourceLoader.exists(MOTOR_PROBE_SCRIPT):
		_results.append(_failure("p2_f02_motor_probe", "fixture_missing", "required script %s was not found" % MOTOR_PROBE_SCRIPT))
		return
	var script := load(MOTOR_PROBE_SCRIPT) as Script
	if script == null:
		_results.append(_failure("p2_f02_motor_probe", "script_parse_failed", "script %s failed to load" % MOTOR_PROBE_SCRIPT))
		return
	var fixture: Variant = script.new()
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f02_motor_probe", "fixture_malformed", "script must provide run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if not _valid_result(result, "p2_f02_motor_probe"):
		_results.append(_failure("p2_f02_motor_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)

func _run_input_probe() -> void:
	if not ResourceLoader.exists(INPUT_PROBE_SCRIPT):
		_results.append(_failure("p2_f01_input_probe", "fixture_missing", "required script %s was not found" % INPUT_PROBE_SCRIPT))
		return
	var script := load(INPUT_PROBE_SCRIPT) as Script
	var fixture: Variant = script.new() if script != null else null
	if fixture == null or not fixture.has_method("run_fixture"):
		_results.append(_failure("p2_f01_input_probe", "fixture_malformed", "script must provide run_fixture(seed)"))
		return
	root.add_child(fixture)
	await process_frame
	var result: Variant = await fixture.run_fixture(DEFAULT_SEED)
	fixture.queue_free()
	await process_frame
	if not _valid_result(result, "p2_f01_input_probe"):
		_results.append(_failure("p2_f01_input_probe", "malformed_result", "fixture result must include status, assertions, and failures"))
	else: _results.append(result)


func _run_intentional_failure() -> void:
	if not ResourceLoader.exists(FAILURE_SCRIPT):
		_results.append(_failure(FAILURE_ID, "fixture_missing", "required script %s was not found" % FAILURE_SCRIPT))
		return
	var script := load(FAILURE_SCRIPT) as Script
	if script == null:
		_results.append(_failure(FAILURE_ID, "fixture_malformed", "script %s did not load" % FAILURE_SCRIPT))
		return
	var fixture: Variant = script.new()
	if fixture == null or not is_instance_valid(fixture) or not fixture.has_method("run_fixture"):
		_results.append(_failure(FAILURE_ID, "fixture_malformed", "script must provide run_fixture()"))
		return
	var result: Variant = fixture.run_fixture()
	if not _valid_result(result, FAILURE_ID):
		_results.append(_failure(FAILURE_ID, "malformed_result", "fixture result must include status, assertions, and failures"))
	else:
		_results.append(result)


func _valid_result(result: Variant, expected_id: String) -> bool:
	return result is Dictionary and result.get("id") == expected_id \
		and result.get("status") in ["PASS", "FAIL"] \
		and result.get("assertions") is int and result.get("assertions") > 0 \
		and result.get("failures") is Array \
		and result.get("failures").size() <= result.get("assertions") \
		and ((result.get("status") == "PASS" and result.get("failures").is_empty()) \
		or (result.get("status") == "FAIL" and not result.get("failures").is_empty()))


func _failure(fixture_id: String, code: String, message: String) -> Dictionary:
	return {"id": fixture_id, "status": "FAIL", "assertions": 1, "failures": [{"code": code, "message": message}]}


func _emit_summary() -> void:
	var passed := 0
	var failed := 0
	for result in _results:
		if result["status"] == "PASS":
			passed += 1
		else:
			failed += 1
	var status := "PASS" if failed == 0 and not _results.is_empty() else "FAIL"
	print("AR_TEST_SUMMARY %s" % JSON.stringify({"status": status, "passed": passed, "failed": failed, "results": _results}))
	quit(0 if status == "PASS" else 1)
