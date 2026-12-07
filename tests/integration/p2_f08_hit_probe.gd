extends Node

const HITBOX_SCRIPT := preload("res://game/combat/melee_hitbox.gd")
const HURTBOX_SCRIPT := preload("res://game/combat/hurtbox.gd")
const RECEIVER_SCRIPT := preload("res://game/combat/hit_receiver.gd")
const OPENER := preload("res://tests/fixtures/p2_f08/dummy_opener.tres")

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
	_add_hurtbox(setup.root, setup.receiver, Vector3.ZERO)
	await get_tree().physics_frame
	var first := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var repeat := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T01", first.size() == 1 and setup.receiver.health == 90.0 and hitbox.last_query_result_count >= 2, "two hurtboxes resolve one authored damage event")
	_check("P2-F08-T01", repeat.is_empty() and setup.receiver.hit_count == 1 and setup.receiver.last_event["attack_instance"] == 1, "same instance deduplicates repeated samples and freezes last event")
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

func _run_t04() -> void:
	var setup := await _setup(Vector3.ZERO)
	var action: CombatAction = OPENER.duplicate()
	action.hit_windows = [Vector2(0.1, 0.15), Vector2(0.2, 0.25)]
	action.multi_hit = true
	action.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	var hitbox: MeleeHitbox = setup.hitbox
	var before := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.099999}, Vector3(0, 0, 1), Vector3.FORWARD)
	var first := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var closed := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.16}, Vector3(0, 0, 1), Vector3.FORWARD)
	var second := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.2}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T04", before.is_empty() and first.size() == 1 and closed.is_empty(), "before/exact boundary and inactive authored window behavior")
	_check("P2-F08-T04", second.size() == 1 and setup.receiver.hit_count == 2, "multi-hit reset re-hits only in later window")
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

func _add_hurtbox(root: Node3D, receiver: HitReceiver, position: Vector3) -> Hurtbox:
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

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1; _case_assertions[case_id] = _case_assertions.get(case_id, 0) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
