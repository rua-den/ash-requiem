extends Node

const HITBOX_SCRIPT := preload("res://game/combat/melee_hitbox.gd")
const HURTBOX_SCRIPT := preload("res://game/combat/hurtbox.gd")
const RECEIVER_SCRIPT := preload("res://game/combat/hit_receiver.gd")
const OPENER := preload("res://tests/fixtures/p2_f08/dummy_opener.tres")
const LAB_SCENE := preload("res://tests/scenarios/p2_f08_hit_lab.tscn")

var _failures: Array[Dictionary] = []
var _assertions := 0
var _case_assertions: Dictionary = {}

func run_fixture(_seed: int) -> Dictionary:
	_failures.clear(); _assertions = 0; _case_assertions.clear()
	await _run_t01(); await _run_t02(); await _run_t03(); await _run_t04(); await _run_t05()
	var cases: Array[Dictionary] = []
	for case_id in ["P2-F08-T01", "P2-F08-T02", "P2-F08-T03", "P2-F08-T04", "P2-F08-T05"]:
		var failures: Array[Dictionary] = []
		for failure in _failures:
			if failure["code"] == case_id: failures.append(failure)
		cases.append({"id": case_id, "status": "PASS" if failures.is_empty() else "FAIL", "assertions": _case_assertions.get(case_id, 0), "failures": failures})
	return {"id": "p2_f08_hit_probe", "status": "PASS" if _failures.is_empty() else "FAIL", "assertions": _assertions, "failures": _failures, "cases": cases}

func _run_t01() -> void:
	var setup := await _setup(Vector3.ZERO)
	var hitbox: MeleeHitbox = setup.hitbox
	_add_hurtbox(setup.root, Vector3.ZERO)
	await get_tree().physics_frame
	var first := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var trace_events: Array = hitbox.snapshot()["last_events"]
	var repeat := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T01", first.size() == 1 and setup.receiver.health == 90.0 and hitbox.last_query_result_count >= 2, "two hurtboxes resolve one authored damage event")
	_check("P2-F08-T01", repeat.is_empty() and setup.receiver.hit_count == 1 and setup.receiver.last_event["attack_instance"] == 1, "same instance deduplicates repeated samples and freezes last event")
	_check("P2-F08-T01", trace_events.size() == 1 and trace_events[0].is_read_only(), "snapshot exposes ordered immutable per-tick events")
	var fresh := hitbox.step_hit(OPENER, {"instance_id": 2, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T01", fresh.size() == 1 and fresh[0]["attack_instance"] == 2, "new instance clears registry")
	setup.root.free()

func _run_t02() -> void:
	var setup := await _setup(Vector3.ZERO)
	var hitbox: MeleeHitbox = setup.hitbox
	var first := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(-2, 0, 0), Vector3.RIGHT)
	var crossing := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(2, 0, 0), Vector3.RIGHT)
	_check("P2-F08-T02", first.is_empty() and crossing.size() == 1 and hitbox.last_sample_count <= 17, "four metre crossing is sampled within bounds")
	var invalid := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(INF, 0, 0), Vector3.RIGHT)
	_check("P2-F08-T02", invalid.is_empty() and hitbox.last_reason != "hit", "nonfinite movement fails closed")
	var no_bridge := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(2, 0, 0), Vector3.RIGHT)
	_check("P2-F08-T02", no_bridge.is_empty() and hitbox.last_sample_count == 1, "invalid movement invalidates the previous sweep anchor")
	setup.root.free()
	var reverse := await _setup(Vector3.ZERO)
	var reverse_hitbox: MeleeHitbox = reverse.hitbox
	var reverse_first := reverse_hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(2, 0, 0), Vector3.LEFT)
	var reverse_crossing := reverse_hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(-2, 0, 0), Vector3.LEFT)
	_check("P2-F08-T02", reverse_first.is_empty() and reverse_crossing.size() == 1, "reverse four metre crossing is also deterministic first=%d crossing=%d reason=%s samples=%d" % [reverse_first.size(), reverse_crossing.size(), reverse_hitbox.last_reason, reverse_hitbox.last_sample_count])
	reverse.root.free()
	var miss := await _setup(Vector3(0, 0, 5))
	var miss_hitbox: MeleeHitbox = miss.hitbox
	var miss_result := miss_hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(-2, 0, 0), Vector3.RIGHT)
	miss_result = miss_hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(2, 0, 0), Vector3.RIGHT)
	_check("P2-F08-T02", miss_result.is_empty() and miss.receiver.health == 100.0, "both endpoints and swept path miss without partial damage")
	var too_far := miss_hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(7, 0, 0), Vector3.RIGHT)
	_check("P2-F08-T02", too_far.is_empty() and miss_hitbox.last_reason == "travel_out_of_bounds", "travel beyond four metres fails closed")
	miss.root.free()
	var saturated := await _setup(Vector3.ZERO)
	for index in 15:
		_add_hurtbox(saturated.root, Vector3.ZERO).name = "SaturatedHurtbox%d" % index
	var saturated_result: Array[Dictionary] = saturated.hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T02", saturated_result.is_empty() and saturated.hitbox.last_reason == "query_saturated" and saturated.receiver.health == 100.0, "sixteen query results reject the whole tick without partial damage")
	saturated.root.free()

func _run_t03() -> void:
	var setup := await _setup(Vector3.ZERO)
	var hitbox: MeleeHitbox = setup.hitbox
	var plain := Area3D.new()
	plain.collision_layer = 1 << 4
	setup.root.add_child(plain)
	var plain_shape := CollisionShape3D.new()
	var plain_sphere := SphereShape3D.new(); plain_sphere.radius = 0.3; plain_shape.shape = plain_sphere
	plain.add_child(plain_shape)
	await get_tree().physics_frame
	hitbox.attacker_receiver_id = 0
	var invalid := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T03", invalid.is_empty() and hitbox.last_reason == "invalid_attacker_identity", "invalid attacker identity rejects damage")
	hitbox.attacker_receiver_id = 1
	setup.receiver.team_id = 1
	var ally := hitbox.step_hit(OPENER, {"instance_id": 2, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T03", ally.is_empty() and setup.receiver.health == 100.0 and setup.receiver.hit_count == 0, "equal-team receiver and plain Area3D are excluded")
	_check("P2-F08-T03", setup.receiver.apply_damage({"damage": 2.0})["health_after"] == 98.0 and setup.receiver.last_event.is_read_only(), "receiver health event is inspectable and immutable")
	setup.hurtbox.collision_layer = 0
	var disabled := hitbox.step_hit(OPENER, {"instance_id": 3, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T03", disabled.is_empty() and setup.receiver.hit_count == 1, "disabled hurtbox is ignored")
	setup.hurtbox.collision_layer = 1 << 4
	setup.receiver.health = 0.0
	var dead := hitbox.step_hit(OPENER, {"instance_id": 4, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T03", dead.is_empty() and setup.receiver.hit_count == 1, "dead receiver is ignored")
	setup.root.free()
	var ordered := await _setup(Vector3.ZERO)
	var r102 := _add_target(ordered.root, 102, 2, Vector3.ZERO)
	var r100 := _add_target(ordered.root, 100, 2, Vector3.ZERO)
	var r_self := _add_target(ordered.root, 1, 2, Vector3.ZERO)
	var r_ally := _add_target(ordered.root, 103, 1, Vector3.ZERO)
	_add_hurtbox(ordered.root, Vector3.ZERO).receiver_path = NodePath("../MissingReceiver")
	var r_zero := _add_target(ordered.root, 0, 2, Vector3.ZERO)
	var r_team_zero := _add_target(ordered.root, 104, 0, Vector3.ZERO)
	var r_disabled := _add_target(ordered.root, 105, 2, Vector3.ZERO)
	r_disabled.enabled = false
	var disabled_hurtbox := _find_hurtbox(ordered.root, r102)
	disabled_hurtbox.enabled = false
	var ordered_events: Array[Dictionary] = ordered.hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var ordered_ids: Array[int] = []
	for event in ordered_events:
		ordered_ids.append(int(event["receiver_id"]))
	_check("P2-F08-T03", ordered_ids == [100, 101] and r100.health == 90.0 and r102.health == 100.0 and r_self.health == 100.0 and r_ally.health == 100.0 and r_zero.health == 100.0 and r_team_zero.health == 100.0 and r_disabled.health == 100.0, "reversed insertion resolves valid targets while filtering self ally invalid and disabled identities")
	ordered.root.free()
	var ordered_all := await _setup(Vector3.ZERO)
	_add_target(ordered_all.root, 102, 2, Vector3.ZERO)
	_add_target(ordered_all.root, 100, 2, Vector3.ZERO)
	var ordered_all_events: Array[Dictionary] = ordered_all.hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var ordered_all_ids: Array[int] = []
	for event in ordered_all_events:
		ordered_all_ids.append(int(event["receiver_id"]))
	ordered_all.root.free()
	var contrasting := await _setup(Vector3.ZERO)
	var c100 := _add_target(contrasting.root, 100, 2, Vector3.ZERO)
	var c102 := _add_target(contrasting.root, 102, 2, Vector3.ZERO)
	var contrasting_events: Array[Dictionary] = contrasting.hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var contrasting_ids: Array[int] = []
	for event in contrasting_events:
		contrasting_ids.append(int(event["receiver_id"]))
	_check("P2-F08-T03", ordered_all_ids == [100, 101, 102] and contrasting_ids == ordered_all_ids and c100.health == 90.0 and c102.health == 90.0, "contrasting insertion orders preserve the same stable target order")
	contrasting.root.free()
	var ambiguous := await _setup(Vector3.ZERO)
	var duplicate_a := _add_target(ambiguous.root, 201, 2, Vector3.ZERO)
	var duplicate_b := _add_target(ambiguous.root, 201, 2, Vector3.ZERO)
	var valid_other := _add_target(ambiguous.root, 202, 2, Vector3.ZERO)
	var ambiguous_events: Array[Dictionary] = ambiguous.hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T03", ambiguous_events.is_empty() and ambiguous.hitbox.last_reason == "ambiguous_receiver_id" and duplicate_a.health == 100.0 and duplicate_b.health == 100.0 and valid_other.health == 100.0, "duplicate eligible identity rejects the entire tick")
	ambiguous.root.free()

func _run_t04() -> void:
	var setup := await _setup(Vector3.ZERO)
	var action: CombatAction = OPENER.duplicate()
	action.active_seconds = 0.2
	action.hit_windows = [Vector2(0.1, 0.15), Vector2(0.16, 0.2)]
	action.multi_hit = true
	action.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	var hitbox: MeleeHitbox = setup.hitbox
	var before := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.099999}, Vector3(0, 0, 1), Vector3.FORWARD)
	var first := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var first_repeat := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var exact_end := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.15}, Vector3(0, 0, 1), Vector3.FORWARD)
	var exact_end_samples := hitbox.last_sample_count
	var second := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.16}, Vector3(0, 0, 1), Vector3.FORWARD)
	var second_repeat := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.16}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T04", before.is_empty() and first.size() == 1 and first_repeat.is_empty() and exact_end.is_empty() and exact_end_samples == 0, "before/exact-start/repeated and exact-end boundaries do not query outside windows")
	_check("P2-F08-T04", second.size() == 1 and second_repeat.is_empty() and setup.receiver.hit_count == 2, "multi-hit reset re-hits exactly once in each separated window")
	var ordinary: CombatAction = OPENER.duplicate()
	ordinary.active_seconds = 0.2
	ordinary.hit_windows = [Vector2(0.1, 0.15), Vector2(0.16, 0.2)]
	ordinary.multi_hit = false
	var ordinary_first := hitbox.step_hit(ordinary, {"instance_id": 2, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var ordinary_second := hitbox.step_hit(ordinary, {"instance_id": 2, "elapsed_seconds": 0.16}, Vector3(0, 0, 1), Vector3.FORWARD)
	var ordinary_second_samples := hitbox.last_sample_count
	var ordinary_repeat := hitbox.step_hit(ordinary, {"instance_id": 2, "elapsed_seconds": 0.16}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T04", ordinary_first.size() == 1 and ordinary_second.size() == 0 and ordinary_second_samples > 0 and ordinary_repeat.is_empty(), "ordinary instances do not re-hit across authored windows after a real open-window query")
	setup.hurtbox.position = Vector3(5, 0, 0)
	var late_action: CombatAction = OPENER.duplicate()
	late_action.active_seconds = 0.2
	late_action.hit_windows = [Vector2(0.1, 0.15), Vector2(0.16, 0.2)]
	await get_tree().physics_frame
	var late_closed := hitbox.step_hit(late_action, {"instance_id": 3, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	setup.hurtbox.position = Vector3.ZERO
	await get_tree().physics_frame
	var late_after := hitbox.step_hit(late_action, {"instance_id": 3, "elapsed_seconds": 0.15}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T04", late_closed.is_empty() and late_after.is_empty(), "target entering after a closed window cannot bridge an inactive sample closed=%d after=%d reason=%s" % [late_closed.size(), late_after.size(), hitbox.last_reason])
	setup.root.free()

func _run_t05() -> void:
	var setup := await _setup(Vector3.ZERO)
	var hitbox: MeleeHitbox = setup.hitbox
	var hit := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var payload := hit[0] if not hit.is_empty() else {}
	_check("P2-F08-T05", hit.size() == 1 and payload.is_read_only(), "accepted payload is immutable")
	var held := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T05", held.is_empty() and setup.receiver.hit_count == 1, "held overlap and repeated collector step do not multi-hit")
	hitbox.reset()
	var after := hitbox.step_hit(OPENER, {"instance_id": 2, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T05", after.size() == 1 and hitbox.snapshot()["registry_size"] == 1, "reset enables fresh replay")
	setup.root.free()
	var debug_on := await _run_lab_variant(true)
	var debug_off := await _run_lab_variant(false)
	var fresh := await _run_lab_variant(false)
	_check("P2-F08-T05", debug_on["health"] == 90.0 and debug_off["health"] == 90.0 and debug_on["hits"] == 1 and debug_off["hits"] == 1, "real lab collector J route has identical damage with debug on or off")
	_check("P2-F08-T05", debug_on["moved"] and fresh["health"] == 90.0 and fresh["hits"] == 1, "fresh native-tree restart repeats movement and one hit")

func _setup(hurt_position: Vector3) -> Dictionary:
	var root := Node3D.new(); add_child(root)
	var receiver := RECEIVER_SCRIPT.new() as HitReceiver
	receiver.name = "HitReceiver"
	receiver.receiver_id = 101; receiver.team_id = 2; receiver.max_health = 100.0
	root.add_child(receiver)
	var hurtbox := HURTBOX_SCRIPT.new() as Hurtbox
	hurtbox.receiver_path = NodePath("../HitReceiver"); hurtbox.collision_layer = 1 << 4; hurtbox.collision_mask = 0; hurtbox.monitoring = true; hurtbox.monitorable = true
	root.add_child(hurtbox)
	var shape := CollisionShape3D.new(); var sphere := SphereShape3D.new(); sphere.radius = 0.3; shape.shape = sphere; hurtbox.add_child(shape); hurtbox.position = hurt_position
	var hitbox := HITBOX_SCRIPT.new() as MeleeHitbox; hitbox.attacker_receiver_id = 1; hitbox.attacker_team = 1; root.add_child(hitbox)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	return {"root": root, "receiver": receiver, "hurtbox": hurtbox, "hitbox": hitbox}

func _add_hurtbox(root: Node3D, position: Vector3) -> Hurtbox:
	var hurtbox := HURTBOX_SCRIPT.new() as Hurtbox
	hurtbox.name = "HurtboxExtra"
	hurtbox.receiver_path = NodePath("../HitReceiver")
	hurtbox.collision_layer = 1 << 4
	hurtbox.collision_mask = 0
	root.add_child(hurtbox)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new(); sphere.radius = 0.3; shape.shape = sphere
	hurtbox.add_child(shape)
	hurtbox.position = position
	return hurtbox

func _find_hurtbox(root: Node3D, receiver: HitReceiver) -> Hurtbox:
	for child in root.get_children():
		if child is Hurtbox and (child as Hurtbox).get_hit_receiver() == receiver:
			return child as Hurtbox
	return null

func _add_target(root: Node3D, receiver_id: int, team_id: int, position: Vector3) -> HitReceiver:
	var receiver := RECEIVER_SCRIPT.new() as HitReceiver
	receiver.name = "Receiver%d_%d" % [receiver_id, root.get_child_count()]
	receiver.receiver_id = receiver_id
	receiver.team_id = team_id
	receiver.max_health = 100.0
	root.add_child(receiver)
	var hurtbox := HURTBOX_SCRIPT.new() as Hurtbox
	hurtbox.name = "Hurtbox%d_%d" % [receiver_id, root.get_child_count()]
	hurtbox.receiver_path = NodePath("../%s" % receiver.name)
	hurtbox.collision_layer = 1 << 4
	hurtbox.collision_mask = 0
	root.add_child(hurtbox)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new(); sphere.radius = 0.3; shape.shape = sphere
	hurtbox.add_child(shape)
	hurtbox.position = position
	return receiver

func _run_lab_variant(debug_visible: bool) -> Dictionary:
	var lab := LAB_SCENE.instantiate()
	add_child(lab)
	(lab.get_node("DebugSphere") as Node3D).visible = debug_visible
	var player := lab.get_node("Player")
	var collector: Node = player.get_node("PlayerInput")
	var move_press := InputEventKey.new(); move_press.physical_keycode = KEY_W; move_press.pressed = true
	collector.accept_input_event(move_press)
	for _index in 15:
		await get_tree().physics_frame
	var move_release := InputEventKey.new(); move_release.physical_keycode = KEY_W; move_release.pressed = false
	collector.accept_input_event(move_release)
	var attack_press := InputEventKey.new(); attack_press.physical_keycode = KEY_J; attack_press.pressed = true
	collector.accept_input_event(attack_press)
	for _index in 45:
		await get_tree().physics_frame
	var receiver: HitReceiver = lab.get_node("Dummy/HitReceiver")
	var result := {"health": receiver.health, "hits": receiver.hit_count, "moved": player.motor.global_position.length() > 0.01}
	lab.free()
	await get_tree().physics_frame
	return result


func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1; _case_assertions[case_id] = _case_assertions.get(case_id, 0) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
