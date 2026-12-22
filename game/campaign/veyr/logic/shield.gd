extends AshElite

signal opening_bash_resolved

const TUNING := preload("res://game/campaign/veyr/logic/combat_tuning.tres")

var _bash_direction: Vector3 = Vector3.FORWARD
var _opening_resolved: bool = false
var _plate: MeshInstance3D

func _ready() -> void:
	_plate = MeshInstance3D.new()
	_plate.name = "WeirShieldPlate"
	var plate: CylinderMesh = CylinderMesh.new()
	plate.radial_segments = 8
	plate.top_radius = 0.50
	plate.bottom_radius = 0.55
	plate.height = 0.13
	_plate.mesh = plate
	var metal: StandardMaterial3D = StandardMaterial3D.new()
	metal.albedo_color = Color("#946948")
	metal.metallic = 0.55
	metal.roughness = 0.45
	_plate.material_override = metal
	_plate.position = Vector3(0.0, 1.05, -0.65)
	_plate.rotation.x = PI * 0.5
	_plate.scale.z = 1.35
	get_node("Body").add_child(_plate)
	super._ready()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_bash_direction = Vector3.FORWARD
	_opening_resolved = false

func shield_raised() -> bool:
	return state in [State.APPROACH, State.CLOSE, State.WINDUP, State.ACTIVE]

func adjust_campaign_hit(payload: Dictionary) -> Dictionary:
	var style: String = payload.get("style_event", "")
	if not shield_raised() or style.begins_with("issen") or EnemyStatus.is_status_damage(style):
		return payload
	var target: Variant = _player_position()
	if not target is Vector3:
		return payload
	var offset: Vector3 = _flat_strike_offset(target)
	if offset.is_zero_approx() or -global_transform.basis.z.dot(offset.normalized()) < TUNING.shield_guard_dot:
		return payload
	var blocked: Dictionary = {"damage": 0.0, "style_event": "shield_block", "shield_blocked": true}
	for key: String in ["attack_instance", "receiver_id", "window_index", "latched_direction"]:
		if payload.has(key):
			blocked[key] = payload[key]
	return blocked

func _on_hit(event: Dictionary) -> void:
	if event.get("shield_blocked", false):
		var facing: Vector3 = -global_transform.basis.z
		AshHitSpark.spawn(get_parent(), global_position + Vector3.UP + facing * 0.65, facing,
			Color("#be9f78"), 15, 5.0, 0.10)
		var audio: Node = get_tree().root.get_node_or_null("AudioDirector")
		if audio != null:
			audio.call("play", "hit_armored_clank")
		return
	super._on_hit(event)

func _approach(_delta: float, dir: Vector3, dist: float) -> Vector3:
	if dist > TUNING.shield_bash_start:
		return dir * WALK_SPEED
	if _director == null or _director.request_token(self):
		_has_token = _director != null
		state = State.CLOSE
		_close_time = 0.0
	return Vector3.ZERO

func _close(delta: float, dir: Vector3, dist: float) -> Vector3:
	_close_time += delta
	if dist > TUNING.shield_bash_start or _close_time >= tuning.close_timeout:
		_end_attack()
		state = State.APPROACH
	elif dir.is_zero_approx() or -global_transform.basis.z.dot(dir) >= TUNING.shield_aim_dot:
		_bash_direction = -global_transform.basis.z
		_begin_windup("lunge")
	return Vector3.ZERO

func _face(dir: Vector3, delta: float) -> void:
	if state != State.WINDUP:
		super._face(dir, delta)

func _begin_active(target: Variant, dist: float, _dir: Vector3) -> void:
	super._begin_active(target, dist, _bash_direction)
	_lunge_left = TUNING.shield_bash_distance

func _tick_active(delta: float, target: Variant, dist: float) -> Vector3:
	var step: float = minf(TUNING.shield_bash_speed * delta, _lunge_left)
	if target is Vector3 and not _lunge_hit_done and _bash_contains(target, step):
		_lunge_hit_done = true
		_strike_at(target, dist, TUNING.shield_bash_damage, dist, -2.0, false)
	_lunge_left -= step
	if _lunge_left <= 0.001 and state == State.ACTIVE:
		_finish_active()
	return _bash_direction * (step / maxf(delta, 0.0001))

func _bash_contains(target: Vector3, step: float) -> bool:
	var offset: Vector3 = _flat_strike_offset(target)
	var forward: float = _bash_direction.dot(offset)
	var sideways: float = (offset - _bash_direction * forward).length()
	if absf(target.y - global_position.y) > TUNING.strike_height or forward < -0.1:
		return false
	if forward > step + TUNING.shield_bash_width or sideways > TUNING.shield_bash_width * 0.5:
		return false
	var from: Vector3 = global_position + Vector3.UP
	var to: Vector3 = Vector3(target.x, from.y, target.z)
	return from.is_equal_approx(to) or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()

func _finish_active() -> void:
	super._finish_active()
	if not _opening_resolved:
		_opening_resolved = true
		opening_bash_resolved.emit()

func _recovery_len() -> float:
	return TUNING.shield_recovery_seconds

func _apply_visuals() -> void:
	super._apply_visuals()
	if _plate != null:
		_plate.position.y = 1.05 if shield_raised() else 0.59
		_plate.rotation.x = PI * 0.5 if shield_raised() else PI * 0.73
