extends AshElite

signal opening_bash_resolved

const TUNING := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
const ArmHold := preload("res://game/enemy/models/enemy_arm_hold.gd")
const MAX_BLOCK_HITSTOP_SECONDS := 2.0 / 60.0
const SHIELD_UP_Y := 1.3
const SHIELD_Z := -0.72
## Where the off hand holds the shield, on its back face.
const GRIP := Vector3(-0.12, 0.45, 0.12)
const ARM: Array = ["upperarm_l", "lowerarm_l", "hand_l"]
## Hand positions (Body space): bash drawn back, bash thrust, and dropped to the side while it recovers.
const HAND_DRAWN := Vector3(-0.14, 1.86, -0.62)
const HAND_THRUST := Vector3(-0.1, 1.85, -0.98)
const HAND_LOW := Vector3(-0.7, 1.45, -0.22)
const BAR_Y := 3.45

var _bash_direction: Vector3 = Vector3.FORWARD
var _opening_resolved: bool = false
var _plate: MeshInstance3D
var _hold: ArmHold
var _grip_basis := Basis.IDENTITY
## Turns the hand bone's rotation into the carried shield's, so a limp arm takes the shield with it.
var _carried := Basis.IDENTITY

func _ready() -> void:
	_plate = MeshInstance3D.new()
	_plate.name = "WeirShieldPlate"
	# A tower shield: red field, bronze rim bars and a boss. Presentation only; blocking is angle logic below.
	_plate.mesh = _slab(Vector3(1.0, 1.5, 0.1))
	_plate.material_override = _shield_metal(Color("#7A2A1E"), 0.2)
	_plate.position = Vector3(0.0, SHIELD_UP_Y, SHIELD_Z)
	var bronze: SurfaceTool = SurfaceTool.new()
	for bar: Array in [[Vector3(1.1, 0.11, 0.14), Vector3(0.0, 0.75, 0.0)], [Vector3(1.1, 0.11, 0.14), Vector3(0.0, -0.75, 0.0)],
			[Vector3(0.11, 1.56, 0.14), Vector3(0.52, 0.0, 0.0)], [Vector3(0.11, 1.56, 0.14), Vector3(-0.52, 0.0, 0.0)],
			[Vector3(0.09, 1.5, 0.12), Vector3.ZERO], [Vector3(0.4, 0.09, 0.08), Vector3(GRIP.x, GRIP.y, 0.08)]]:
		bronze.append_from(_slab(bar[0]), 0, Transform3D(Basis.IDENTITY, bar[1]))
	_shield_part(bronze.commit(), Vector3.ZERO, _shield_metal(Color("#B4854F"), 0.55))
	var knob: SphereMesh = SphereMesh.new()
	knob.radius = 0.17
	knob.height = 0.34
	knob.radial_segments = 8
	knob.rings = 4
	_shield_part(knob, Vector3(0.0, 0.05, -0.08), _shield_metal(Color("#D9C3A0"), 0.6))
	get_node("Body").add_child(_plate)
	super._ready()
	receiver.call("enable_body_recoil")
	_look.bar.position.y = BAR_Y
	_take_up_shield()

## The off arm holds the shield wherever the body faces; guard facing and blocking stay angle logic.
func _take_up_shield() -> void:
	var skeleton: Skeleton3D = model.skeleton
	_hold = ArmHold.new()
	_hold.name = "ShieldArm"
	skeleton.add_child(_hold)
	_hold.frame = get_node("Body")
	_hold.add_arm(skeleton, ARM, _raised_hand(), Vector3(-1.0, -0.5, 0.4))
	_carried = _hold.bone_in_frame(ARM[2]).basis.inverse() * Basis(Vector3.UP, 1.35)
	_hold.drive = _drive_shield_arm
	_hold.placed = _place_shield

func _raised_hand() -> Vector3:
	return Vector3(0.0, SHIELD_UP_Y, SHIELD_Z) + GRIP

## Raised: in front, drawn back through the windup and thrust out with the bash. Recovering: dropped to the side,
## the front left open. Hit, broken, launched, getting up or dying: the arm plays its clip and drags the shield.
func _drive_shield_arm(delta: float) -> void:
	var hand: Vector3 = _raised_hand()
	var facing: Basis = Basis.IDENTITY
	_hold.want = 1.0
	if state == State.WINDUP:
		hand = hand.lerp(HAND_DRAWN, clampf(_timer / _windup_len, 0.0, 1.0))
	elif state == State.ACTIVE:
		hand = HAND_THRUST
	elif state == State.RECOVERY:
		hand = HAND_LOW
		facing = Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, 0.4)
	elif not shield_raised():
		_hold.want = 0.0
	var k: float = 1.0 - exp(-18.0 * delta)
	_hold.aim(0, _hold.target_of(0).lerp(hand, k))
	_grip_basis = _grip_basis.slerp(facing, k)

func _place_shield() -> void:
	var hand: Transform3D = _hold.bone_in_frame(ARM[2])
	var limp: Basis = hand.basis * _carried
	var held: Basis = limp.slerp(_grip_basis, _hold.weight).orthonormalized()
	var at: Vector3 = hand.origin - held * GRIP
	at.y = maxf(at.y, 0.1)
	_plate.transform = Transform3D(held, at)

func _slab(size: Vector3) -> BoxMesh:
	var slab: BoxMesh = BoxMesh.new()
	slab.size = size
	return slab

func _shield_metal(color: Color, metallic: float) -> StandardMaterial3D:
	var metal: StandardMaterial3D = StandardMaterial3D.new()
	metal.albedo_color = color
	metal.metallic = metallic
	metal.roughness = 0.5
	return metal

func _shield_part(mesh: Mesh, at: Vector3, material: Material) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plate.add_child(part)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_bash_direction = Vector3.FORWARD
	_opening_resolved = false
	_grip_basis = Basis.IDENTITY
	_plate.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, SHIELD_UP_Y, SHIELD_Z))
	_hold.aim(0, _raised_hand())
	_hold.want = 1.0
	_hold.weight = 1.0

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
	var hitstop: Variant = payload.get("hitstop_seconds", 0.0)
	if (hitstop is float or hitstop is int) and is_finite(hitstop) and hitstop > 0.0:
		blocked["hitstop_seconds"] = minf(hitstop, MAX_BLOCK_HITSTOP_SECONDS)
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
