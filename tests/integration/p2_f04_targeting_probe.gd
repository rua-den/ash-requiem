extends Node

const CAMERA_SCENE := "res://game/camera/combat_camera.tscn"
const CANDIDATE_SCRIPT := preload("res://game/targeting/target_candidate.gd")
const SELECTOR_SCRIPT := preload("res://game/targeting/target_selector.gd")
var target_event_count := 0
var mode_event_count := 0

func run_fixture(_seed: int) -> Dictionary:
	var failures: Array[Dictionary] = []
	var assertions := 0
	var origin := Node3D.new()
	var camera: Node = load(CAMERA_SCENE).instantiate()
	var a: Node = CANDIDATE_SCRIPT.new()
	var b: Node = CANDIDATE_SCRIPT.new()
	var c: Node = CANDIDATE_SCRIPT.new()
	a.stable_id = 1
	b.stable_id = 2
	c.stable_id = 3
	a.position = Vector3(0.0, 0.9, -4.0)
	b.position = Vector3(1.69, 0.9, -3.63)
	c.position = Vector3(-1.69, 0.9, -3.63)
	add_child(origin)
	add_child(camera)
	add_child(a)
	add_child(b)
	add_child(c)
	origin.position = Vector3(0.0, 0.9, 0.0)
	camera.set_physics_process(false)
	camera.bind_anchors(origin)
	await get_tree().physics_frame
	camera.step_camera(1.0 / 60.0)
	var selector: Node = SELECTOR_SCRIPT.new()
	add_child(selector)
	selector.configure(origin, camera, [a, b, c])
	target_event_count = 0
	mode_event_count = 0
	selector.target_changed.connect(func(_snapshot: Dictionary) -> void: target_event_count += 1)
	selector.mode_changed.connect(func(_mode: String, _reason: String) -> void: mode_event_count += 1)

	var manual: Dictionary = selector.step_selection(1, Vector3.ZERO)
	_check(failures, "P2-F04-T01", int(manual["selected_id"]) == 1 or int(manual["selected_id"]) == 0, "neutral raw aim fallback is finite")
	assertions += 1
	selector.set_manual_mode(true)
	var manual_mode: Dictionary = selector.step_selection(2, Vector3(1.0, 0.0, 0.0))
	_check(failures, "P2-F04-T01", manual_mode["mode"] == "manual" and int(manual_mode["selected_id"]) == 0 and (manual_mode["raw_aim"] as Vector3).is_finite(), "manual selects no target")
	assertions += 1
	selector.set_manual_mode(false)

	var scored: Dictionary = selector.step_selection(3, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T02", int(scored["selected_id"]) == 1 and int(scored["ray_count"]) == 3, "best soft candidate and bounded rays")
	assertions += 1
	var candidate_rows: Array = scored["candidates"]
	_check(failures, "P2-F04-T02", candidate_rows.size() == 3 and float(candidate_rows[0]["score"]) >= float(candidate_rows[1]["score"]), "candidate scores exposed")
	assertions += 1
	# Exercise the exact global range/height/cone boundaries and their just-outside cases.
	c.position = Vector3(0.0, 0.9, -8.0)
	var range_edge: Dictionary = selector.step_selection(4, Vector3(0.0, 0.0, -1.0))
	var range_row: Dictionary = _row(range_edge, 3)
	_check(failures, "P2-F04-T02", String(range_row.get("global_reason", "")) == "eligible" and bool(range_row.get("soft_eligible", false)), "8m candidate is soft and globally eligible")
	assertions += 1
	c.position = Vector3(0.0, 0.9, -8.001)
	var soft_outside: Dictionary = selector.step_selection(5, Vector3(0.0, 0.0, -1.0))
	var soft_row := _row(soft_outside, 3)
	_check(failures, "P2-F04-T02", String(soft_row.get("global_reason", "")) == "eligible" and not bool(soft_row.get("soft_eligible", true))
		and String(soft_row.get("soft_reason", "")) == "out_of_range", "just outside 8m leaves soft aim but stays lockable")
	assertions += 1
	c.position = Vector3(0.0, 0.9, -15.001)
	var range_outside: Dictionary = selector.step_selection(6, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T02", String(_row(range_outside, 3).get("global_reason", "")) in ["out_of_range", "off_screen"], "just outside the 15m lock range rejected (off screen counts)")
	assertions += 1
	c.position = Vector3(0.0, 3.0, -4.0)
	var jump_gap: Dictionary = selector.step_selection(7, Vector3(0.0, 0.0, -1.0))
	var jump_row := _row(jump_gap, 3)
	_check(failures, "P2-F04-T02", String(jump_row.get("global_reason", "")) == "eligible" and String(jump_row.get("soft_reason", "")) == "height_out_of_range",
		"height delta above 2m leaves soft aim but a lock survives a jump")
	assertions += 1
	c.position = Vector3(0.0, 9.0, -4.0)
	var height_outside: Dictionary = selector.step_selection(8, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T02", String(_row(height_outside, 3).get("global_reason", "")) in ["height_out_of_range", "off_screen"], "height delta above 7m rejected (off screen counts)")
	assertions += 1
	var edge_angle := deg_to_rad(50.0)
	c.position = Vector3(sin(edge_angle) * 4.0, 0.9, -cos(edge_angle) * 4.0)
	var cone_edge: Dictionary = selector.step_selection(9, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T02", bool(_row(cone_edge, 3).get("soft_eligible", false)), "50 degree cone edge accepted")
	assertions += 1
	var outside_angle := deg_to_rad(50.01)
	c.position = Vector3(sin(outside_angle) * 4.0, 0.9, -cos(outside_angle) * 4.0)
	var cone_outside: Dictionary = selector.step_selection(10, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T02", not bool(_row(cone_outside, 3).get("soft_eligible", true)), "just outside 50 degree cone rejected")
	assertions += 1
	c.position = Vector3(-1.69, 0.9, -3.63)
	# Maximum-score ties use stable ID, independent of roster order; outside epsilon uses score.
	a.position = Vector3(0.0, 0.9, -4.0)
	b.position = Vector3(0.0, 0.9, -4.00002)
	selector.configure(origin, camera, [b, a, c])
	var tie_reversed: Dictionary = selector.step_selection(11, Vector3(0.0, 0.0, -1.0))
	var tie_delta := absf(float(_row(tie_reversed, 1).get("score", 0.0)) - float(_row(tie_reversed, 2).get("score", 0.0)))
	_check(failures, "P2-F04-T03", int(tie_reversed["selected_id"]) == 1 and tie_delta <= 0.000001, "near tie picks lower ID in reversed roster delta=%f" % tie_delta)
	assertions += 1
	selector.configure(origin, camera, [a, b, c])
	var tie_forward: Dictionary = selector.step_selection(12, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T03", int(tie_forward["selected_id"]) == 1, "near tie picks lower ID in forward roster")
	assertions += 1
	a.position = Vector3(0.0, 0.9, -4.00007)
	selector.reset_selection()
	var outside_tie: Dictionary = selector.step_selection(13, Vector3(0.0, 0.0, -1.0))
	var outside_delta := absf(float(_row(outside_tie, 1).get("score", 0.0)) - float(_row(outside_tie, 2).get("score", 0.0)))
	_check(failures, "P2-F04-T03", int(outside_tie["selected_id"]) == 2 and outside_delta > 0.0000015, "outside epsilon picks higher score delta=%f" % outside_delta)
	assertions += 1
	a.position = Vector3(0.0, 0.9, -4.0)
	b.position = Vector3(1.69, 0.9, -3.63)
	selector.configure(origin, camera, [a, b, c])

	# Duplicate positive stable IDs are fail-closed rather than order-dependent.
	c.stable_id = 1
	var duplicate_ids: Dictionary = selector.step_selection(14, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T03", int(duplicate_ids["selected_id"]) != 1 and String(_row(duplicate_ids, 1).get("global_reason", "")) == "duplicate_stable_id", "duplicate stable ID excluded selected=%d" % int(duplicate_ids["selected_id"]))
	assertions += 1
	c.stable_id = 3
	c.position = Vector3.INF
	var invalid_position: Dictionary = selector.step_selection(15, Vector3(0.0, 0.0, -1.0))
	var invalid_row := _row(invalid_position, 3)
	var invalid_distance := float(invalid_row.get("distance", NAN))
	var invalid_angle := float(invalid_row.get("angle", NAN))
	var invalid_score := float(invalid_row.get("score", NAN))
	_check(failures, "P2-F04-T03", String(invalid_row.get("global_reason", "")) == "invalid_position" and invalid_distance < INF and invalid_distance > -INF and invalid_angle < INF and invalid_angle > -INF and invalid_score < INF and invalid_score > -INF, "nonfinite candidate has finite diagnostics")
	assertions += 1
	c.position = Vector3(-1.69, 0.9, -3.63)
	a.enabled = false
	var fallback: Dictionary = selector.step_selection(16, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T03", int(fallback["selected_id"]) != 1 and (String(fallback["reason"]).contains("fallback") or String(fallback["reason"]).contains("loss")), "disabled incumbent immediately falls back id=%d reason=%s" % [int(fallback["selected_id"]), String(fallback["reason"])])
	assertions += 1
	a.enabled = true
	b.enabled = false
	var fresh: Dictionary = selector.step_selection(17, Vector3(1.69, 0.0, -3.63))
	_check(failures, "P2-F04-T03", int(fresh["selected_id"]) == 1, "legal candidate recovers id=%d reason=%s" % [int(fresh["selected_id"]), String(fresh["reason"])])
	assertions += 1
	b.enabled = true

	selector.reset_selection()
	var lead_start: Dictionary = selector.step_selection(10, Vector3(1.69, 0.0, -3.63))
	var retained := true
	for tick in range(11, 16):
		var retained_sample: Dictionary = selector.step_selection(tick, Vector3(0.0, 0.0, -1.0))
		retained = retained and int(retained_sample["selected_id"]) == int(lead_start["selected_id"])
	var switched: Dictionary = selector.step_selection(16, Vector3(0.0, 0.0, -1.0))
	_check(failures, "P2-F04-T04", retained and int(switched["selected_id"]) != int(lead_start["selected_id"]), "six-tick challenger lead start=%d end=%d reason=%s" % [int(lead_start["selected_id"]), int(switched["selected_id"]), String(switched["reason"])])
	assertions += 1
	var repeated: Dictionary = selector.step_selection(16, Vector3(1.0, 0.0, 0.0))
	_check(failures, "P2-F04-T04", int(repeated["selected_id"]) == int(switched["selected_id"]) and repeated["reason"] == "duplicate_tick", "duplicate tick does not advance")
	assertions += 1

	selector.reset_selection()
	var lock_command: Array[StringName] = [&"target_lock"]
	var acquired: Dictionary = selector.step_selection(20, Vector3(0.0, 0.0, -1.0), lock_command)
	_check(failures, "P2-F04-T05", int(acquired["locked_id"]) > 0 and acquired["mode"] == "hard_lock", "explicit lock acquire")
	assertions += 1
	var reversed: Dictionary = selector.step_selection(21, Vector3(1.0, 0.0, 0.0))
	_check(failures, "P2-F04-T05", int(reversed["locked_id"]) == int(acquired["locked_id"]), "lock resists aim reversal")
	assertions += 1
	var switch_command: Array[StringName] = [&"target_switch"]
	var cycled: Dictionary = selector.step_selection(22, Vector3(1.0, 0.0, 0.0), switch_command)
	_check(failures, "P2-F04-T05", int(cycled["locked_id"]) != int(acquired["locked_id"]) and cycled["reason"] == "explicit_cycle", "stable lock cycle")
	assertions += 1
	var release_command: Array[StringName] = [&"target_release"]
	var released: Dictionary = selector.step_selection(23, Vector3(1.0, 0.0, 0.0), release_command)
	_check(failures, "P2-F04-T05", int(released["locked_id"]) == 0 and released["reason"] == "explicit_release", "explicit release")
	assertions += 1
	var relocked: Dictionary = selector.step_selection(24, Vector3.FORWARD, lock_command)
	a.enabled = false
	var lock_loss: Dictionary = selector.step_selection(25, Vector3.FORWARD)
	_check(failures, "P2-F04-T05", int(relocked["locked_id"]) == int(a.stable_id) and int(lock_loss["locked_id"]) == 0
		and lock_loss["reason"] == "lock_lost_dead_or_disabled", "disabling the locked actor drops lock, never transfers")
	assertions += 1
	a.enabled = true
	relocked = selector.step_selection(26, Vector3.FORWARD, lock_command)
	a.alive = false
	selector.note_target_defeated(int(a.stable_id))
	var successor: Dictionary = selector.step_selection(27, Vector3.FORWARD)
	_check(failures, "P2-F04-T05", int(relocked["locked_id"]) == int(a.stable_id) and int(successor["locked_id"]) > 0
		and int(successor["locked_id"]) != int(a.stable_id) and successor["reason"] == "successor_after_death",
		"explicit defeat transfers to the next valid enemy")
	assertions += 1
	var dropped: Dictionary = selector.step_selection(28, Vector3.FORWARD, release_command)
	_check(failures, "P2-F04-T05", int(dropped["locked_id"]) == 0 and dropped["reason"] == "explicit_release", "explicit release drops a successor lock for good")
	assertions += 1
	a.alive = true
	var reacquired: Dictionary = selector.step_selection(29, Vector3.FORWARD, lock_command)
	_check(failures, "P2-F04-T05", int(reacquired["locked_id"]) == int(a.stable_id) and reacquired["reason"] == "explicit_acquire",
		"fresh lock reacquires after invalidation")
	assertions += 1
	_check(failures, "P2-F04-T05", target_event_count > 0 and mode_event_count > 0, "selection and mode signals emitted target=%d mode=%d" % [target_event_count, mode_event_count])
	assertions += 1
	var blocker := StaticBody3D.new()
	var blocker_shape := CollisionShape3D.new()
	var blocker_box := BoxShape3D.new()
	blocker_box.size = Vector3(2.0, 2.0, 0.2)
	blocker_shape.shape = blocker_box
	blocker.position = Vector3(0.0, 0.9, -2.0)
	blocker.add_child(blocker_shape)
	add_child(blocker)
	await get_tree().physics_frame
	var blocked: Dictionary = selector.step_selection(30, Vector3.FORWARD)
	_check(failures, "P2-F04-T03", String(_row(blocked, 1).get("global_reason", "")) == "blocked_los", "world blocker rejects line of sight")
	assertions += 1
	_check(failures, "P2-F04-T05", int(blocked["locked_id"]) == 0 and blocked["reason"] == "lock_lost_blocked_los",
		"blocked line of sight drops lock without transferring")
	assertions += 1
	blocker.queue_free()
	var actual_camera: Camera3D = camera.get_node("Camera3D") as Camera3D
	c.global_position = actual_camera.global_position + actual_camera.global_basis.z * 2.0
	var behind: Dictionary = selector.step_selection(31, Vector3.FORWARD)
	_check(failures, "P2-F04-T03", String(_row(behind, 3).get("global_reason", "")) == "behind_camera", "behind-camera candidate rejected reason=%s" % String(_row(behind, 3).get("global_reason", "")))
	assertions += 1
	c.position = Vector3(-1.69, 0.9, -3.63)

	_check(failures, "P2-F04-T08", ResourceLoader.exists(CAMERA_SCENE) and ResourceLoader.exists("res://game/targeting/target_candidate.gd") and ResourceLoader.exists("res://game/targeting/target_selector.gd"), "production resources present")
	assertions += 1
	selector.queue_free()
	camera.queue_free()
	origin.queue_free()
	a.queue_free()
	b.queue_free()
	c.queue_free()
	blocker.queue_free()
	return {"id": "p2_f04_targeting_probe", "status": "PASS" if failures.is_empty() else "FAIL", "assertions": assertions, "failures": failures}

func _check(failures: Array[Dictionary], case_id: String, condition: bool, message: String) -> void:
	if not condition:
		failures.append({"case_id": case_id, "message": message})

func _row(snapshot: Dictionary, stable_id: int) -> Dictionary:
	for row in snapshot.get("candidates", []):
		if int(row.get("id", 0)) == stable_id:
			return row
	return {}
