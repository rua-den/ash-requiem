class_name BowRig
extends WeaponRig
## Ashen Longbow rig: mounts the procedural bow model (game/vfx/weapons/bow/bow_mesh.gd), animates the
## string draw from the charge/draw state and owns the BowShooter that fires the arrows from on_action.

const MOUNT_OFFSET := Vector3(0.1, 0.0, 0.0)
const DRAW_LIGHT_M := 0.22
const DRAW_MAX_M := 0.36
const DRAW_SPEED := 3.0
const RELEASE_SPEED := 14.0
const FLARE_DECAY := 5.0
## Presentation pose (world-aligned so the bow reads in profile whatever the hand clip does): limbs stay
## vertical, the string side faces the character. Idle holds the bow out to the side; drawing swings it
## round to the aim direction.
const IDLE_SIDE_BIAS := 0.3  # hysteresis: dead zone before the idle pose flips to the other side
const DRAWN_PITCH_DEG := 6.0
const POSE_SPEED := 9.0
const IDLE_HOLD_OUT := 0.3  # m the bow is held out from the hand while idle, clear of the body

var shooter: BowShooter
var bow: AshBowMesh
var _player: Node
var _pull := 0.0
var _pull_target := 0.0
var _charge_ratio := 0.0
var _flare := 0.0
var _charge_glow := 0.0
var _drawn := 0.0
var _side := 1.0

func _ready() -> void:
	process_priority = 2000  # after the character model has snapped the rig to the hand
	bow = AshBowMesh.build()
	bow.root.position = MOUNT_OFFSET
	add_child(bow.root)

func on_equipped(player: Node) -> void:
	_player = player
	visible = true
	shooter = BowShooter.new(player)
	shooter.arrow_hit.connect(on_hit)

func on_unequipped() -> void:
	shooter = null
	_pull_target = 0.0
	_pull = 0.0
	_charge_ratio = 0.0
	_flare = 0.0
	if bow != null:
		bow.set_pull(0.0)
		bow.set_glow(1.0)

func on_action(action_id: StringName, phase: String, elapsed: float) -> void:
	if shooter != null:
		shooter.on_action(action_id, phase, elapsed)
	if phase == "neutral" or action_id == &"":
		_pull_target = 0.0
		return
	var spec := shooter.tuning.shot_for(action_id) if shooter != null else null
	if spec != null:
		# Draw toward the fire moment, then let go.
		_pull_target = DRAW_LIGHT_M * clampf(elapsed / maxf(spec.fire_time_s, 0.01), 0.0, 1.0) if elapsed < spec.fire_time_s else 0.0
		if elapsed >= spec.fire_time_s:
			_pull = 0.0
			_flare = maxf(_flare, 0.5)
	elif _charge_ratio <= 0.0 and String(action_id).ends_with("_draw"):
		_pull_target = DRAW_LIGHT_M * clampf(elapsed / 0.18, 0.0, 1.0)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.2

func on_charge(_level: int, ratio: float) -> void:
	_charge_ratio = ratio
	if ratio > 0.0:
		_pull_target = lerpf(DRAW_LIGHT_M, DRAW_MAX_M, ratio)
	_charge_glow = ratio

func on_issen(_kind: String) -> void:
	_flare = 2.0

func _process(delta: float) -> void:
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	_pull = move_toward(_pull, _pull_target, delta * (DRAW_SPEED if _pull_target > _pull else RELEASE_SPEED))
	if bow != null:
		bow.set_pull(snappedf(_pull, 0.004))
		bow.set_glow(1.0 + _flare + _charge_glow * 1.2)
		_pose_bow(delta)

func _pose_bow(delta: float) -> void:
	var motor: Object = _player.get("motor") if _player != null and is_instance_valid(_player) else null
	var facing := Vector3.FORWARD
	if motor != null and motor.get("facing") is Vector3:
		facing = Vector3(motor.facing.x, 0.0, motor.facing.z)
	if facing.length_squared() < 0.0001:
		facing = Vector3.FORWARD
	facing = facing.normalized()
	var drawing := _pull_target > 0.0 or _pull > 0.02 or _charge_ratio > 0.0
	_drawn = move_toward(_drawn, 1.0 if drawing else 0.0, delta * POSE_SPEED)
	# Idle: bow plane square to the combat camera (so it reads in profile), string side toward the body.
	var profile := Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(AshCombatCamera.BASE_YAW_DEG))  # horizontal, square to the view
	var right := facing.cross(Vector3.UP)
	var side_dot := profile.dot(right)
	if side_dot * _side < 0.0 and absf(side_dot) > IDLE_SIDE_BIAS:
		_side = signf(side_dot)
	var idle_aim := profile * _side
	var aim := idle_aim.slerp(facing, _drawn) if idle_aim.dot(facing) > -0.99 else facing
	aim = aim.rotated(facing.cross(Vector3.UP).normalized(), deg_to_rad(DRAWN_PITCH_DEG) * _drawn)
	var z := aim.cross(Vector3.UP).normalized()
	var up := z.cross(aim).normalized()
	bow.root.global_basis = Basis(aim, up, z)
	bow.root.global_position = global_position + aim * (IDLE_HOLD_OUT * (1.0 - _drawn)) + Vector3.UP * 0.05
