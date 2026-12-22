class_name GauntletRig
extends WeaponRig
## Radiant Fists rig (used for the right-hand fist under Sword and for the offhand fist + greaves
## under OffhandMount). Glow swells while a heavy is charging and flares on hit / issen.

const FLARE_DECAY := 5.0

var _glows: Array = []
var _charge := 0.0
var _flare := 0.0
var _time := 0.0
var _level := 0
var _halos: Array[MeshInstance3D] = []
var _foot_glows: Array[MeshInstance3D] = []
var _sparks: Array[CPUParticles3D] = []

## Per charge level: halo tint, halo scale, extra energy. Level 0 warm gold, 1 ember orange, 2 white-hot.
const LEVEL_TINT := [Color(1.0, 0.85, 0.45), Color(1.0, 0.58, 0.18), Color(1.0, 0.97, 0.86)]
const LEVEL_SCALE := [1.0, 1.35, 1.8]
const LEVEL_ENERGY := [0.0, 0.25, 0.7]

# The fitting origin is the center of the palm, with X pointing toward the fingers.
const FIST_SPEC := {
	"steel": Color(0.12, 0.105, 0.17),
	"edge_dark": 0.35,
	"metallic": 0.42,
	"rim": Color(0.73, 0.54, 0.94),
	"rim_strength": 0.55,
	"accent": Color(0.49, 0.36, 0.72),
	"wood": Color(0.09, 0.08, 0.12),
}
## Glowing violet edge lines on the plates (gem-kind material: emissive, cheap).
const EDGE_SPEC := {"rim": Color(0.62, 0.38, 1.0), "gem_heat": 1.0}
const HAND_PARTS := ["Vambrace", "VambraceTrim", "Cuff", "Fist", "Knuckles", "Spike0", "Spike1", "Spike2", "WingL", "WingR"]
const GREAVE_PARTS := ["Shin", "ShinTrim", "Knee", "Boot", "ToeSpike"]
const HALO_RADIUS := 0.085
const GREAVE_GLOW_SCALE := 0.42
const FIST_EXTENT := 0.098
const FITTED_FIST_SCALE := 1.14
## R34's leather toe cap ends 0.201 m ahead of the ankle, versus 0.248 m for the
## Lab sabaton. Re-seat the module over the shorter, downward sloping boot.
const R34_FOOT_SCALE := Vector3(1.0, 1.0, 0.70)
const R34_FOOT_SEAT := Vector3(0.0, -0.012, 0.033)
const R34_FOOT_DROP_DEG := 5.0

var _player: Node
var _model: SkeletalCharacterModel
var _left: bool = false
var _fist: Node3D
var _hand_anchor: BoneAttachment3D
var _hand_frame: Transform3D = Transform3D.IDENTITY
var _shin_shells: Array[Node3D] = []
var _foot_shells: Array[Node3D] = []
var _boot_mounts: Array[BoneAttachment3D] = []
var _shin_mounts: Array[BoneAttachment3D] = []
var _boot_frames: Array[Transform3D] = []
var _shin_frames: Array[Transform3D] = []

var _covered_stock_greaves: Dictionary = {}

const MOON_ART := preload("res://game/weapons/gauntlets/moon.glb")

## Keep the existing six fitting origins. Rigid subparts (claws, thumb, knee, instep)
## retain their authored pivots and PBR surfaces; never add a second body, boot or skeleton.
func _mount_moon(anchor: Node3D, part_name: StringName) -> void:
	var source := MOON_ART.instantiate()
	var part := source.find_child(String(part_name), true, false) as MeshInstance3D
	assert(part != null and part.transform.is_equal_approx(Transform3D.IDENTITY))
	part.owner = null
	for child in part.find_children("*", "", true, false):
		child.owner = null
	part.get_parent().remove_child(part)
	anchor.add_child(part)
	source.free()

func _ready() -> void:
	process_priority = 1200 # Apply the fit to the current skeletal pose after the model's mount update.
	_left = has_node("LArm/LFore/LHand")
	_restyle()
	_glows = RigGlow.collect(self)
	for node: Node in find_children("*Halo", "MeshInstance3D", true, false):
		var halo := node as MeshInstance3D
		_halos.append(halo)
		if halo.name == &"Halo":
			_sparks.append(_make_sparks(halo))

func on_equipped(player: Node) -> void:
	_player = player
	visible = true

func _restyle() -> void:
	for side: String in ["L", "R"]:
		var pivot := get_node_or_null("Greave" + side) as Node3D
		if pivot != null:
			_build_greave(pivot)
	var hand: Node3D = get_node("LArm/LFore/LHand") as Node3D if _left else self
	var halo := hand.get_node("Halo") as MeshInstance3D
	var sphere := SphereMesh.new()
	sphere.radius = HALO_RADIUS
	sphere.height = HALO_RADIUS * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	halo.mesh = sphere
	_fist = Node3D.new()
	_fist.name = "FistModel"
	_fist.scale = Vector3.ONE * FITTED_FIST_SCALE
	hand.add_child(_fist)
	halo.reparent(_fist, false)
	halo.position = Vector3(0.028, 0.0, 0.0)
	for old: String in HAND_PARTS:
		var part: Node = hand.get_node(old)
		hand.remove_child(part)
		part.queue_free()
	_mount_moon(_fist, &"FistL" if _left else &"FistR")

func _build_greave(pivot: Node3D) -> void:
	for part: String in GREAVE_PARTS:
		pivot.get_node(part).queue_free()
	var shin := Node3D.new()
	shin.name = "ShinShell"
	shin.rotation.y = PI # The legacy procedural body faces -Z.
	pivot.add_child(shin)
	_shin_shells.append(shin)
	var foot := Node3D.new()
	foot.name = "FootShell"
	foot.position = Vector3(0, -0.42, 0.02)
	foot.rotation.y = PI
	pivot.add_child(foot)
	_foot_shells.append(foot)
	var side := "L" if pivot.name == &"GreaveL" else "R"
	_mount_moon(shin, StringName("Shin" + side))
	_mount_moon(foot, StringName("Foot" + side))
	var glow := pivot.get_node("FootGlow") as MeshInstance3D
	glow.reparent(foot, false)
	glow.position = Vector3(0, -0.065, 0.068)
	glow.scale = Vector3.ONE * GREAVE_GLOW_SCALE
	glow.visible = false
	_foot_glows.append(glow)
	var halo := pivot.get_node("GreaveHalo") as MeshInstance3D
	var old_shell := halo.mesh as SphereMesh
	halo.mesh = _sphere(old_shell.radius * GREAVE_GLOW_SCALE, 12)

func _sphere(radius: float, sides: int) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = sides
	sphere.rings = 4
	return sphere

# MOON replaces the stock *outer calf plates*, not the character's leg or boots.
# Store each exact mesh's prior visibility and restore it on switch, replacement, or teardown.
func _restore_stock_greaves() -> void:
	for id: int in _covered_stock_greaves:
		var piece := instance_from_id(id) as MeshInstance3D
		if is_instance_valid(piece):
			piece.visible = bool(_covered_stock_greaves[id])
	_covered_stock_greaves.clear()

func _exit_tree() -> void:
	_restore_stock_greaves()

func _bind_fitted_armor(model: SkeletalCharacterModel) -> void:
	_restore_stock_greaves()
	if is_instance_valid(_model) and _model.skeleton != null and _model.skeleton.skeleton_updated.is_connected(_apply_fitted_armor):
		_model.skeleton.skeleton_updated.disconnect(_apply_fitted_armor)
	_model = model
	_hand_anchor = null
	_shin_mounts.clear()
	_boot_mounts.clear()
	_shin_frames.clear()
	_boot_frames.clear()
	if _model == null or _model.skeleton == null:
		for shell: Node3D in _shin_shells + _foot_shells:
			shell.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		return
	var skeleton: Skeleton3D = _model.skeleton
	if _left:
		var kit := skeleton.get_node_or_null("AshArmorKit")
		if kit != null:
			for key in ["greave_l/Mesh","greave_r/Mesh"]:
				var piece := kit.get_node_or_null(key) as MeshInstance3D
				if piece != null:
					_covered_stock_greaves[piece.get_instance_id()] = piece.visible
					piece.visible = false
	var side: String = "l" if _left else "r"
	var hand: int = skeleton.find_bone("hand_" + side)
	if hand >= 0:
		var rest: Transform3D = skeleton.get_bone_global_rest(hand)
		var palm: Vector3 = rest * SkeletalBowPose.palm_local(skeleton, hand, side)
		var x: Vector3 = (palm - rest.origin).normalized()
		if not x.is_zero_approx():
			var z: Vector3 = x.cross(Vector3.UP).normalized()
			_hand_anchor = _model.offhand_attachment if _left else _model.hand_attachment
			_hand_frame = rest.affine_inverse() * Transform3D(Basis(x, z.cross(x), z), palm)
	for index: int in _shin_shells.size():
		var leg: String = "l" if index == 0 else "r"
		var shin: int = skeleton.find_bone("calf_" + leg)
		var foot: int = skeleton.find_bone("foot_" + leg)
		var r34_ball: int = skeleton.find_bone("ball_" + leg) if _model is KagariR34Model else -1
		_shin_mounts.append(_model.wearable_attachment("calf_" + leg))
		var boot_bone: String = "ball_" + leg if r34_ball >= 0 else "foot_" + leg
		# The skeleton signal already supplies the final skin pose. Independently
		# interpolating these rigid render children lags the fast R34 leg by a frame.
		var interpolation := Node.PHYSICS_INTERPOLATION_MODE_OFF if r34_ball >= 0 else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		_shin_shells[index].physics_interpolation_mode = interpolation
		_foot_shells[index].physics_interpolation_mode = interpolation
		_boot_mounts.append(_model.wearable_attachment(boot_bone))
		if shin < 0 or foot < 0:
			_shin_frames.append(Transform3D.IDENTITY)
			_boot_frames.append(Transform3D.IDENTITY)
			continue
		var knee: Transform3D = skeleton.get_bone_global_rest(shin)
		var ankle: Transform3D = skeleton.get_bone_global_rest(foot)
		var y: Vector3 = (knee.origin - ankle.origin).normalized()
		var x: Vector3 = y.cross(Vector3.BACK).normalized()
		var shin_basis := Basis(x, y, x.cross(y))
		_shin_frames.append(knee.affine_inverse() * Transform3D(shin_basis, knee.origin))
		var boot_fit := Transform3D(Basis.IDENTITY, ankle.origin)
		if r34_ball >= 0:
			# The authored kicks articulate the toe separately from the ankle.
			# Retain the original rest-pose assembly; drive it from the toe joint.
			boot_fit.basis = Basis(Vector3.RIGHT, deg_to_rad(R34_FOOT_DROP_DEG)) * Basis.from_scale(R34_FOOT_SCALE)
			boot_fit.origin += R34_FOOT_SEAT
		var driver_rest := skeleton.get_bone_global_rest(r34_ball) if r34_ball >= 0 else ankle
		_boot_frames.append(driver_rest.affine_inverse() * boot_fit)

	# The final modifier pose is temporary. The attachments cache it for this frame.
	_model.skeleton.skeleton_updated.connect(_apply_fitted_armor)

func _apply_fitted_armor() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	if is_instance_valid(_hand_anchor):
		var fit := Transform3D(_hand_frame.basis.scaled(Vector3.ONE * FITTED_FIST_SCALE), _hand_frame.origin)
		_fist.global_transform = _hand_anchor.global_transform * fit
	for index: int in _shin_mounts.size():
		var shin: BoneAttachment3D = _shin_mounts[index]
		var foot: BoneAttachment3D = _boot_mounts[index]
		if is_instance_valid(shin) and is_instance_valid(foot):
			_shin_shells[index].global_transform = shin.global_transform * _shin_frames[index]
			_foot_shells[index].global_transform = foot.global_transform * _boot_frames[index]
	if not _left:
		(get_node("TrailBase") as Node3D).global_position = _fist.to_global(Vector3(-0.17, 0, 0))
		(get_node("TrailTip") as Node3D).global_position = _fist.to_global(Vector3(FIST_EXTENT + 0.014, 0, 0))

func _cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	c.rings = 1
	return c

func _add(parent: Node3D, node_name: String, mesh: Mesh, pos: Vector3, rot: Vector3, material: Material, scl := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.material_override = material
	parent.add_child(mi)

## Gold-white motes that only emit at max charge.
func _make_sparks(halo: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "ChargeSparks"
	p.emitting = false
	p.amount = 18
	p.lifetime = 0.55
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := SphereMesh.new()
	quad.radius = 0.03
	quad.height = 0.06
	quad.radial_segments = 6
	quad.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.85, 0.5)
	quad.material = m
	p.mesh = quad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28
	p.direction = Vector3.UP
	p.spread = 70.0
	p.gravity = Vector3(0, 1.8, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 0.5, 0.1, 0))
	p.color_ramp = ramp
	halo.add_child(p)
	return p

func on_unequipped() -> void:
	_player = null
	_bind_fitted_armor(null)
	_level = 0
	_apply_level(0.0)
	_charge = 0.0
	_flare = 0.0
	RigGlow.set_mult(_glows, 1.0)

func on_charge(level: int, ratio: float) -> void:
	_level = clampi(level, 0, 2)
	_charge = 0.0 if ratio <= 0.0 else clampf(ratio, 0.0, 1.0) * 0.5 + LEVEL_ENERGY[_level]

func _apply_level(ratio: float) -> void:
	var tint: Color = LEVEL_TINT[_level]
	var scl: float = LEVEL_SCALE[_level] * (1.0 + ratio * 0.08)
	var charged: bool = _charge > 0.05 or _level > 0
	for halo in _halos:
		halo.scale = Vector3.ONE * (scl if halo.name == &"Halo" else lerpf(1.0, scl, 0.5))
		halo.visible = charged or _flare > (0.15 if halo.name == &"Halo" else 0.7)
		var mat := halo.material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("color", tint)
	for glow in _foot_glows:
		glow.visible = charged or _flare > 0.7
	for p in _sparks:
		p.emitting = _level >= 2

func on_action(action_id: StringName, phase: String, _elapsed: float) -> void:
	if phase == "active":
		_flare = maxf(_flare, 0.6)
	if String(action_id).begins_with("gauntlets_heavy") and phase != "neutral":
		_flare = maxf(_flare, 0.4)
	if phase == "neutral" or action_id == &"":
		_charge = 0.0
		if _level != 0:
			_level = 0
			_apply_level(0.0)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.4

func on_issen(_kind: String) -> void:
	_flare = 2.5

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if is_instance_valid(_player):
		var model := _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
		if model != _model:
			_bind_fitted_armor(model)
	_apply_fitted_armor()
	_time += delta
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	_apply_level(_charge)
	RigGlow.set_mult(_glows, 1.0 + _charge + _flare + 0.08 * sin(_time * 5.0))
