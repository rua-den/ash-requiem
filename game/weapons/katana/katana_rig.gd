class_name KatanaRig
extends WeaponRig
## Requiem blade visual: the CC0 Quaternius claymore, dark steel with an ember rim and a heat glow toward
## the tip. Presentation only; the trail markers follow the visual blade (reach comes from the actions).

const SPEC := {
	"mesh": "res://game/weapons/third_party/quaternius_medieval_weapons/Claymore.obj",
	"grip_y": 0.75,
	"tip_y": 6.27,
	"length": 1.7,
	"roll": 0.0,
	"girth": 1.5,
	"width": 1.3,
	"thick": 1.6,
	"rim_power": 4.0,
	"pitch": 22.0,
	"edge_dark": 0.75,
	"metallic": 0.35,
	"kind_map": {"Red": &"steel", "LightRed": &"gem"},
	"gem_heat": 1.1,
	"offset": Vector3(0.08, 0.0, 0.0),
	"steel": Color(0.5, 0.56, 0.7),
	"rim": Color(1.0, 0.45, 0.12),
	"heat": Color(1.0, 0.3, 0.05),
	"heat_amount": 0.06,
	"rim_strength": 0.9,
	"accent": Color(0.34, 0.17, 0.07),
	"wood": Color(0.09, 0.05, 0.045),
}
## Art direction (revert: empty this table): a cool blade for the Warden so he does not read as the knight with the same ember sword.
const FIGHTER_BLADE := {
	&"warden": {"steel": Color(0.32, 0.46, 0.9), "rim": Color(0.35, 0.74, 1.0), "heat": Color(0.2, 0.55, 1.0)},
}
const TRAIL_BASE_FRACTION := 0.3  # of the visible blade, from the grip
const FLARE_DECAY := 4.0
const NEUTRAL_SETTLE_SECONDS := 0.10
## Fit to the animated fist, with a slight bias into the thumb/index channel.
const GRIP_CHANNEL_BLEND := 0.65
const GRIP_BONES: Array[StringName] = [
	&"thumb_02_r", &"thumb_03_r", &"index_01_r", &"index_02_r", &"pinky_01_r",
]

var model: Node3D
var _flare: float = 0.0
var _player: Node
var _character_model: SkeletalCharacterModel
var _blade_pose: Node3D
var _source_mesh_basis: Basis = Basis.IDENTITY
var _authored_pose: Transform3D = Transform3D.IDENTITY
var _neutral_weight: float = 1.0
var _last_held_pose: Transform3D = Transform3D.IDENTITY
var _grip_bones: Dictionary[StringName, int] = {}

func _ready() -> void:
	# Between the skeletal hand mount (1000) and the sword trail sampling (2000).
	process_priority = 1200
	_blade_pose = $BladePose
	var grip_offset: Vector3 = SPEC["offset"]
	_authored_pose.origin = grip_offset
	_restore_authored_pose()
	model = AshWeaponModel.build(SPEC)
	model.position = -grip_offset
	_blade_pose.add_child(model)
	var authored_tip := model.get_node_or_null("Tip") as Node3D
	var blade_mesh := model.get_node_or_null("Mesh") as MeshInstance3D
	if authored_tip == null or blade_mesh == null:
		return
	_source_mesh_basis = blade_mesh.transform.basis.orthonormalized()
	var base := get_node_or_null(trail_base) as Node3D
	var tip := get_node_or_null(trail_tip) as Node3D
	if base != null:
		base.position = authored_tip.position * TRAIL_BASE_FRACTION - grip_offset
	if tip != null:
		tip.position = authored_tip.position - grip_offset

func on_equipped(player: Node) -> void:
	_player = player if player != null and player.has_method("get_state_label") else null
	_neutral_weight = 1.0
	_restore_authored_pose()
	visible = true
	var tint: Dictionary = FIGHTER_BLADE.get(CharacterRegistry.resolve_id(CharacterRegistry.selected()), {})
	if not tint.is_empty() and model != null:
		_tint_blade(tint)

## Presentation only: recolours the rim / heat glow and the steel of the built model.
func _tint_blade(tint: Dictionary) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(s) as ShaderMaterial
			if mat == null:
				mat = mi.mesh.surface_get_material(s) as ShaderMaterial
			if mat == null:
				continue
			mat.set_shader_parameter("rim_color", tint["rim"])
			mat.set_shader_parameter("heat_color", tint["heat"])
			if mat.get_shader_parameter("edge_dark") != null:
				mat.set_shader_parameter("albedo", tint["steel"])

func on_unequipped() -> void:
	_player = null
	_bind_model(null)
	_restore_authored_pose()
	_flare = 0.0
	AshWeaponModel.set_energy(self, 1.0)

func on_action(_action_id: StringName, phase: String, _elapsed: float) -> void:
	if phase == "active":
		_flare = maxf(_flare, 0.6)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.4

func on_issen(_kind: String) -> void:
	_flare = 2.2

func _process(delta: float) -> void:
	if is_instance_valid(_player) and is_visible_in_tree():
		var character_model := _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
		if character_model != _character_model:
			_bind_model(character_model)
		_pose_held_blade(delta)
	if _flare <= 0.0:
		return
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	AshWeaponModel.set_energy(self, 1.0 + _flare)

func _bind_model(character_model: SkeletalCharacterModel) -> void:
	if is_instance_valid(_character_model) and is_instance_valid(_character_model.skeleton):
		if _character_model.skeleton.skeleton_updated.is_connected(_on_hand_pose_updated):
			_character_model.skeleton.skeleton_updated.disconnect(_on_hand_pose_updated)
	_character_model = character_model
	_grip_bones.clear()
	if _character_model == null or _character_model.skeleton == null:
		return
	var skeleton := _character_model.skeleton
	for bone in GRIP_BONES:
		var id := skeleton.find_bone(bone)
		if id < 0:
			# KayKit/chibi has a hand slot but no thumb and knuckle chain.
			_grip_bones.clear()
			return
		_grip_bones[bone] = id
	skeleton.skeleton_updated.connect(_on_hand_pose_updated)

func _on_hand_pose_updated() -> void:
	# The skeletal model can update the hand again at the end of this frame.
	# Refresh the same grip correction after that mount without advancing the blend.
	if is_instance_valid(_player) and is_inside_tree() and is_visible_in_tree():
		_pose_held_blade(0.0)

## Fit the visible grip and trail as one piece; never touch the arm or combat rig.
func _pose_held_blade(delta: float) -> void:
	var state: String = _player.get_state_label()
	if state not in ["idle", "move", "land"]:
		_neutral_weight = 0.0
		_pose_authored(state)
		return
	if _grip_bones.is_empty() or not is_instance_valid(_character_model) or not is_instance_valid(_character_model.hand_attachment):
		_restore_authored_pose()
		return
	_neutral_weight = minf(1.0, _neutral_weight + delta / NEUTRAL_SETTLE_SECONDS)
	var weight := smoothstep(0.0, 1.0, _neutral_weight)
	_last_held_pose = _authored_pose.interpolate_with(_fist_pose(_character_model.skeleton), weight)
	_blade_pose.transform = _last_held_pose

func _fist_pose(skeleton: Skeleton3D) -> Transform3D:
	var thumb_base := _bone_world(skeleton, &"thumb_02_r")
	var thumb_end := _bone_world(skeleton, &"thumb_03_r")
	var index_knuckle := _bone_world(skeleton, &"index_01_r")
	var index_fold := _bone_world(skeleton, &"index_02_r")
	var pinky_knuckle := _bone_world(skeleton, &"pinky_01_r")
	# The thumb curls into the fist; the blade exits beside its base, in
	# the opposite direction along the proximal segment's line.
	var blade_axis := (thumb_base - thumb_end).normalized()
	var edge_axis := (index_knuckle - pinky_knuckle).slide(blade_axis).normalized()
	if blade_axis.is_zero_approx() or edge_axis.is_zero_approx():
		return _authored_pose
	# The original mesh is +Y to the tip, +X across the cutting edges and Z through its thin faces.
	# Set both axes from the fist so a yaw turn cannot change the grip, and align the roll as well.
	var hand_frame := Basis(edge_axis, blade_axis, edge_axis.cross(blade_axis))
	var correction := global_basis.orthonormalized().inverse() * hand_frame * _source_mesh_basis.inverse()
	var thumb_channel := thumb_end.lerp(index_knuckle.lerp(index_fold, GRIP_CHANNEL_BLEND), 0.5)
	var grip := _character_model.palm_position(false).lerp(thumb_channel, GRIP_CHANNEL_BLEND)
	return Transform3D(correction.orthonormalized(), to_local(grip))

func _bone_world(skeleton: Skeleton3D, bone: StringName) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(_grip_bones[bone]).origin)

func _restore_authored_pose() -> void:
	_last_held_pose = _authored_pose
	_blade_pose.transform = _authored_pose

func _pose_authored(state: String) -> void:
	# Ease out of the fitted hold during wind-up only. Reach the unmodified clip
	# before the first trail sample; active/recovery and guard stay authored.
	if state.begins_with("attack:") and not _last_held_pose.is_equal_approx(_authored_pose):
		var runner := _player.get("action_runner") as ActionRunner
		if runner != null and runner.current_action != null:
			var windup := minf(NEUTRAL_SETTLE_SECONDS, runner.current_action.startup_seconds - SwordTrail.LEAD_IN_SECONDS)
			var elapsed := float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
			if windup > 0.0 and elapsed < windup:
				var ease := smoothstep(0.0, 1.0, elapsed / windup)
				_blade_pose.transform = _last_held_pose.interpolate_with(_authored_pose, ease)
				return
	_restore_authored_pose()
