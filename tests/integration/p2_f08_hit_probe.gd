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
	var first := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var repeat := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T01", first.size() == 1 and setup.receiver.health == 90.0, "active overlap applies authored damage once reason=%s samples=%d results=%d" % [hitbox.last_reason, hitbox.last_sample_count, hitbox.last_query_result_count])
	_check("P2-F08-T01", repeat.is_empty() and setup.receiver.hit_count == 1, "same instance deduplicates repeated samples")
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

func _run_t03() -> void:
	var setup := await _setup(Vector3.ZERO)
	var hitbox: MeleeHitbox = setup.hitbox
	hitbox.attacker_receiver_id = 0
	var invalid := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T03", invalid.is_empty() and hitbox.last_reason == "invalid_attacker_identity", "invalid attacker identity rejects damage")
	hitbox.attacker_receiver_id = 1
	setup.receiver.team_id = 1
	var ally := hitbox.step_hit(OPENER, {"instance_id": 2, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T03", ally.is_empty() and setup.receiver.health == 100.0, "equal-team receiver is excluded")
	_check("P2-F08-T03", setup.receiver.apply_damage({"damage": 2.0})["health_after"] == 98.0, "receiver health event is inspectable")
	setup.root.free()

func _run_t04() -> void:
	var setup := await _setup(Vector3.ZERO)
	var action: CombatAction = OPENER.duplicate()
	action.hit_windows = [Vector2(0.1, 0.15), Vector2(0.2, 0.25)]
	action.multi_hit = true
	action.hit_reset_policy = CombatAction.HitResetPolicy.RESET_PER_WINDOW
	var hitbox: MeleeHitbox = setup.hitbox
	var first := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var closed := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.16}, Vector3(0, 0, 1), Vector3.FORWARD)
	var second := hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": 0.2}, Vector3(0, 0, 1), Vector3.FORWARD)
	_check("P2-F08-T04", first.size() == 1 and closed.is_empty(), "inactive authored window cannot hit")
	_check("P2-F08-T04", second.size() == 1 and setup.receiver.hit_count == 2, "multi-hit reset re-hits only in later window")
	setup.root.free()

func _run_t05() -> void:
	var setup := await _setup(Vector3.ZERO)
	var hitbox: MeleeHitbox = setup.hitbox
	var hit := hitbox.step_hit(OPENER, {"instance_id": 1, "elapsed_seconds": 0.1}, Vector3(0, 0, 1), Vector3.FORWARD)
	var payload := hit[0] if not hit.is_empty() else {}
	_check("P2-F08-T05", hit.size() == 1 and payload.is_read_only(), "accepted payload is immutable")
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

func _check(case_id: String, condition: bool, message: String) -> void:
	_assertions += 1; _case_assertions[case_id] = _case_assertions.get(case_id, 0) + 1
	if not condition: _failures.append({"code": case_id, "message": message})
