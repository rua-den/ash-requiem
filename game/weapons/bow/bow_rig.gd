class_name BowRig
extends WeaponRig
## Jupiter rig: mounts the Lab bow model (game/vfx/weapons/bow/bow_mesh.gd), animates the
## string draw from the charge/draw state and owns the BowShooter that fires the arrows from on_action.

const MOUNT_OFFSET := Vector3(0.1, 0.0, 0.0)
const DRAW_LIGHT_M := 0.2
const DRAW_MAX_M := 0.3
const DRAW_SPEED := 3.0
const RELEASE_SPEED := 14.0
const FLARE_DECAY := 5.0
## Archery pose (rigged characters): how fast the arms come up / drop, the release kick and string twang.
const RAISE_SPEED := 8.0
const LOWER_SPEED := 4.5
const RECOIL_DECAY := 4.5
const TWANG_AMPLITUDE_M := 0.05
const TWANG_DECAY := 14.0
const TWANG_HZ := 9.0
## Carried bow (arms down): points out to the character's left, tipped forward, limbs near vertical.
const CARRY_YAW_DEG := 50.0  # swing from straight left toward the front: the bow rests along the body side
const CARRY_TILT_DEG := 8.0  # top of the bow leans forward (limbs stay near vertical)
## Presentation pose (world-aligned so the bow reads in profile whatever the hand clip does): limbs stay
## vertical, the string side faces the character. Idle holds the bow out to the side; drawing swings it
## round to the aim direction.
const IDLE_SIDE_BIAS := 0.3  # hysteresis: dead zone before the idle pose flips to the other side
const DRAWN_PITCH_DEG := 6.0
const POSE_SPEED := 9.0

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
var _model: SkeletalCharacterModel
var _model_retry := 0
var _draw_w := 0.0
var _draw_target := 0.0
var _recoil := 0.0
var _twang := -1.0
var _released := false
var _slot_bone := -1
## Carry/draw orientation relative to the skeleton. Origin always comes from the current final palm.
var _bow_basis_local := Basis.IDENTITY
var _bow_local_valid := false

func _ready() -> void:
	process_priority = 2000  # after the character model has snapped the rig to the hand
	bow = AshBowMesh.build()
	bow.root.position = MOUNT_OFFSET
	add_child(bow.root)
	# World-placed every frame from the hand bone, so the weapon mount moving after this node's update never drags it.
	bow.root.top_level = true

	# The visible bow rides the left palm independently of the default right-hand rig.
	# Move the *existing* ribbon anchors under that exact rendered model, before the
	# player resolves WeaponRig's marker paths. Every later skeletal/guard/display
	# transform then moves the ribbon endpoints with the actual bow.
	trail_base = _attach_trail_anchor(trail_base, AshBowMesh.BOTTOM)
	trail_tip = _attach_trail_anchor(trail_tip, AshBowMesh.TOP)

func _attach_trail_anchor(path: NodePath, at: Vector3) -> NodePath:
	var anchor := get_node_or_null(path) as Marker3D
	if anchor == null:
		return path
	anchor.reparent(bow.root, false)
	anchor.position = at
	return get_path_to(anchor)

## A turntable has no character hand. Let the stage center/rotate the complete imported bow.
func prepare_for_display() -> void:
	super.prepare_for_display()
	set_process(false)
	bow.root.top_level = false
	bow.root.transform = Transform3D.IDENTITY
	bow.set_pull(0.0)

func guard_pose_root() -> Node3D:
	return bow.root if bow != null else null

func skill_projectile_snapshot() -> Dictionary:
	return shooter.parallel_snapshot() if shooter != null else {}

func on_equipped(player: Node) -> void:
	_player = player
	_model_retry = 0
	visible = true
	shooter = BowShooter.new(player)
	shooter.arrow_hit.connect(on_hit)

func on_unequipped() -> void:
	_player = null
	_unbind_model()
	_draw_w = 0.0
	_draw_target = 0.0
	_recoil = 0.0
	_twang = -1.0
	_released = false
	shooter = null
	_pull_target = 0.0
	_pull = 0.0
	_charge_ratio = 0.0
	_flare = 0.0
	if bow != null:
		bow.set_pull(0.0)
		bow.set_glow(1.0)

func _exit_tree() -> void:
	_unbind_model()

func _unbind_model() -> void:
	if is_instance_valid(_model):
		if is_instance_valid(_model.bow_pose):
			_model.bow_pose.set_state(0.0, 0.0, 0.0)
		var skeleton := _model.skeleton
		if is_instance_valid(skeleton) and skeleton.skeleton_updated.is_connected(_place_on_model):
			skeleton.skeleton_updated.disconnect(_place_on_model)
		if _model.tree_exiting.is_connected(_unbind_model):
			_model.tree_exiting.disconnect(_unbind_model)
	_model = null
	_slot_bone = -1
	_bow_local_valid = false
	_model_retry = 0

func on_action(action_id: StringName, phase: String, elapsed: float) -> void:
	if shooter != null:
		shooter.on_action(action_id, phase, elapsed)
	# The shared launcher is a close-range free-hand lift, not a projectile shot. Do not carry IK
	# from a just-fired arrow into it; the bow remains in the off palm while the free hand strikes.
	if action_id == AshAerialMoveset.LAUNCHER:
		_draw_w = 0.0
		_draw_target = 0.0
		_pull = 0.0
		_pull_target = 0.0
		_recoil = 0.0
		_released = false
		_twang = -1.0
		return
	if phase == "neutral" or action_id == &"":
		_pull_target = 0.0
		_draw_target = 0.0
		_released = false
		return
	var spec := shooter.tuning.shot_for(action_id) if shooter != null else null
	if spec != null:
		# Draw toward the fire moment, then let go.
		_draw_target = 1.0
		var before := elapsed < spec.fire_time_s
		_pull_target = DRAW_LIGHT_M * clampf(elapsed / maxf(spec.fire_time_s, 0.01), 0.0, 1.0) if before else 0.0
		if before:
			_released = false
		elif not _released:
			_released = true
			_release()
		if not before:
			_pull = 0.0
			_flare = maxf(_flare, 0.5)
	elif _charge_ratio <= 0.0 and String(action_id).ends_with("_draw"):
		_draw_target = 1.0
		_released = false
		_pull_target = DRAW_LIGHT_M * clampf(elapsed / 0.18, 0.0, 1.0)

## Presentation of letting go: the string twangs forward and the draw hand flings back.
func _release() -> void:
	_recoil = 1.0
	_twang = 0.0
	_pull = 0.0

func on_hit(_event: Dictionary) -> void:
	_flare = 1.2

func on_charge(_level: int, ratio: float) -> void:
	_charge_ratio = ratio
	if ratio > 0.0:
		_draw_target = 1.0
		_pull_target = lerpf(DRAW_LIGHT_M, DRAW_MAX_M, ratio)
	_charge_glow = ratio

func on_issen(_kind: String) -> void:
	_flare = 2.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	_pull = move_toward(_pull, _pull_target, delta * (DRAW_SPEED if _pull_target > _pull else RELEASE_SPEED))
	if _twang >= 0.0:
		_twang += delta
		if _twang * TWANG_DECAY > 4.0:
			_twang = -1.0
	_recoil = maxf(_recoil - delta * RECOIL_DECAY, 0.0)
	_draw_w = move_toward(_draw_w, _draw_target, delta * (RAISE_SPEED if _draw_target > _draw_w else LOWER_SPEED))
	if bow != null:
		var shown := _pull + (sin(_twang * TAU * TWANG_HZ) * exp(-_twang * TWANG_DECAY) * TWANG_AMPLITUDE_M if _twang >= 0.0 else 0.0)
		bow.set_pull(snappedf(shown, 0.004))
		bow.set_glow(1.0 + _flare + _charge_glow * 1.2)
		if not _pose_on_model(delta):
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
	bow.root.global_position = global_position

## Rigged characters: the bow sits in the left hand slot and SkeletalBowPose raises both arms. False when
## the player has no such model (primitive body), so the world-aligned fallback pose runs instead.
func _pose_on_model(_delta: float) -> bool:
	if not _model_in_tree(_model):
		if is_instance_valid(_model):
			_unbind_model()
		_model_retry -= 1
		if _model_retry <= 0 and is_instance_valid(_player) and _player.is_inside_tree():
			_model_retry = 20
			for node: Node in _player.find_children("*", "Node3D", true, false):
				var candidate := node as SkeletalCharacterModel
				if not _model_in_tree(candidate):
					continue
				var slot := candidate.skeleton.find_bone(candidate.offhand_bone)
				if slot < 0:
					continue
				_model = candidate
				_slot_bone = slot
				_bow_local_valid = false
				# Read the final hand pose, not the animation pose before IK.
				_model.skeleton.skeleton_updated.connect(_place_on_model)
				_model.tree_exiting.connect(_unbind_model)
				break
	if not _model_in_tree(_model):
		return false
	_model.bow_pose.set_state(_draw_w, _pull, _recoil, true)
	_apply_bow_local()
	return true

static func _model_in_tree(model: SkeletalCharacterModel) -> bool:
	return is_instance_valid(model) and model.is_inside_tree() \
		and is_instance_valid(model.skeleton) and model.skeleton.is_inside_tree() \
		and is_instance_valid(model.bow_pose) and model.bow_pose.is_inside_tree() \
		and is_instance_valid(model.offhand_attachment) and model.offhand_attachment.is_inside_tree()

## Deferred skeleton updates can run in the same frame as scene removal, when valid object
## references no longer support global transforms. Require both source and destination in-tree.
func _can_place_on_model() -> bool:
	return is_visible_in_tree() and _slot_bone >= 0 and _model_in_tree(_model) \
		and bow != null and is_instance_valid(bow.root) and bow.root.is_inside_tree()

## Puts the bow in the left palm and turns it between the carry and the drawn orientation. Runs from
## `Skeleton3D.skeleton_updated`, i.e. after the animation and SkeletalBowPose posed the arms this frame.
func _place_on_model() -> void:
	if not _can_place_on_model():
		return
	var skeleton := _model.skeleton
	_bow_local_valid = true
	var forward := skeleton.global_basis * Vector3.BACK  # glTF +Z is the way the body faces
	forward = forward.normalized()
	var aim := (skeleton.global_basis * SkeletalBowPose.aim_dir()).normalized()
	var left := (skeleton.global_basis * Vector3.RIGHT).normalized()
	var flat_left := Vector3(left.x, 0.0, left.z).normalized()
	var flat_fwd := Vector3(forward.x, 0.0, forward.z).normalized()
	var carry_aim := (flat_left * cos(deg_to_rad(CARRY_YAW_DEG)) + flat_fwd * sin(deg_to_rad(CARRY_YAW_DEG))).normalized()
	# Limbs vertical, leaning a few degrees toward the front: tilt about the aim axis, toward the body's forward side.
	var lean := carry_aim.cross(Vector3.UP).normalized()
	lean = lean if lean.dot(flat_fwd) >= 0.0 else -lean
	var carry_up := (Vector3.UP * cos(deg_to_rad(CARRY_TILT_DEG)) + lean * sin(deg_to_rad(CARRY_TILT_DEG))).normalized()
	var carry := Basis(carry_aim, carry_up, carry_aim.cross(carry_up).normalized())
	var drawn := _basis_from(aim, Vector3.UP)
	var t := smoothstep(0.0, 1.0, _draw_w)
	var basis := Basis(carry.get_rotation_quaternion().slerp(drawn.get_rotation_quaternion(), t))
	# Kept in skeleton space: the character body may still move after this signal, and the bow rides with it.
	_bow_basis_local = skeleton.global_basis.inverse() * basis
	_apply_bow_local()

func _apply_bow_local() -> void:
	if _bow_local_valid and _can_place_on_model():
		bow.root.global_transform = Transform3D(_model.skeleton.global_basis * _bow_basis_local, _model.palm_position(true))

static func _basis_from(aim: Vector3, up_hint: Vector3) -> Basis:
	var z := aim.cross(up_hint).normalized()
	var y := z.cross(aim).normalized()
	return Basis(aim, y, z)
