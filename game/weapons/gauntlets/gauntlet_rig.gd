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
	var steel: Material = AshWeaponModel.make_material(&"steel", FIST_SPEC, 0.0, 1.0)
	var trim: Material = AshWeaponModel.make_material(&"accent", FIST_SPEC, 0.0, 1.0)
	var leather: Material = AshWeaponModel.make_material(&"wood", FIST_SPEC, 0.0, 1.0)
	for side: String in ["L", "R"]:
		var pivot := get_node_or_null("Greave" + side) as Node3D
		if pivot != null:
			_build_greave(pivot, steel, trim)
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
	_build_fist(steel, trim, leather, AshWeaponModel.make_material(&"gem", EDGE_SPEC, 0.0, 1.0))

func _build_fist(steel: Material, trim: Material, leather: Material, edge: Material) -> void:
	var turn := Vector3(0.0, 0.0, PI * 0.5)
	# Short octagonal vambrace, beveled cuff and padded palm cover the wrist and hand.
	_add(_fist, "Vambrace", _cylinder(0.050, 0.042, 0.124, 8), Vector3(-0.106, 0, 0), turn, steel, Vector3(0.86, 1, 1.08))
	_add(_fist, "CuffBevel", _cylinder(0.050, 0.048, 0.012, 8), Vector3(-0.051, 0, 0), turn, trim, Vector3(0.87, 1, 1.08))
	_add(_fist, "Glove", _sphere(0.061, 12), Vector3(0.001, -0.006, 0), Vector3.ZERO, leather, Vector3(1.13, 0.61, 0.86))
	# Three overlapping facets over the back of the hand, from the cuff to the knuckles.
	var panel := _cylinder(0.052, 0.039, 0.038, 6)
	for index: int in 3:
		_add(_fist, "HandPlate%d" % index, panel, Vector3(-0.037 + index * 0.034, 0.028, 0), turn, steel, Vector3(0.37, 1.10, 1.0))
	var joint := _sphere(0.019, 8)
	for index: int in 4:
		var z: float = (float(index) - 1.5) * 0.026
		_add(_fist, "Knuckle%d" % index, joint, Vector3(0.063 - absf(z) * 0.18, 0.015, z), Vector3.ZERO, steel, Vector3(1.45, 0.85, 0.8))
	_add(_fist, "ThumbPlate", joint, Vector3(-0.006, -0.014, 0.049 if _left else -0.049), Vector3.ZERO, steel, Vector3(1.37, 0.83, 0.65))
	_add(_fist, "HandRidge", _cylinder(0.005, 0.005, 0.067, 5), Vector3(0.005, 0.05, 0), turn, edge)
	# Tall flared cuff fins (the gauntlet's silhouette from the combat camera) with a violet edge line down each.
	var fin := _cylinder(0.003, 0.05, 0.1, 4)
	for side: float in [-1.0, 1.0]:
		_add(_fist, "CuffFin", fin, Vector3(-0.1, 0.045, 0.036 * side), Vector3(side * 0.18, 0, 0.42), steel, Vector3(0.8, 1, 0.22))
		_add(_fist, "FinEdge", _cylinder(0.0025, 0.0025, 0.1, 4), Vector3(-0.088, 0.047, 0.045 * side), Vector3(side * 0.18, 0, 0.42), edge)
		_add(_fist, "VambraceEdge", _cylinder(0.0028, 0.0028, 0.115, 4), Vector3(-0.106, 0.002, 0.046 * side), turn, edge)
	_add(_fist, "CuffRing", _cylinder(0.054, 0.052, 0.008, 8), Vector3(-0.047, 0, 0), turn, edge, Vector3(0.87, 1, 1.08))
	# Knuckle spikes (reach stays inside FIST_EXTENT + trail margin) and back-of-hand thorns.
	var spike := _cylinder(0.0, 0.013, 0.042, 5)
	for index: int in 4:
		var z: float = (float(index) - 1.5) * 0.026
		_add(_fist, "KnuckleSpike%d" % index, spike, Vector3(0.081 - absf(z) * 0.2, 0.017, z), Vector3(0, 0, -PI * 0.5), steel, Vector3(1, 1, 1.0 + 0.25 * (1.0 - absf(z) * 15.0)))
	var thorn := _cylinder(0.0, 0.01, 0.034, 4)
	for index: int in 3:
		_add(_fist, "Thorn%d" % index, thorn, Vector3(-0.037 + index * 0.034, 0.066, 0), Vector3(0, 0, 0.5), steel)

func _build_greave(pivot: Node3D, steel: Material, trim: Material) -> void:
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
	# Curved, beveled front shield with a narrow highlight. The underlying boot stays apparent at the cuff.
	var armor := _cylinder(0.084, 0.052, 0.364, 7)
	_add(shin, "CalfPlate", armor, Vector3(0, -0.213, 0.064), Vector3.ZERO, steel, Vector3(0.91, 1, 0.59))
	_add(shin, "KneeLame", _sphere(0.076, 8), Vector3(0, -0.039, 0.073), Vector3.ZERO, steel, Vector3(1.0, 0.72, 0.59))
	_add(shin, "CalfRidge", _cylinder(0.004, 0.003, 0.268, 5), Vector3(0, -0.212, 0.103), Vector3(-0.066, 0, 0), trim)
	_add(shin, "AnkleLame", _cylinder(0.057, 0.053, 0.035, 7), Vector3(0, -0.392, 0.072), Vector3.ZERO, steel, Vector3(1.0, 1, 0.62))
	_add(foot, "FootPlate", _sphere(0.056, 8), Vector3(0, -0.024, 0.106), Vector3.ZERO, steel, Vector3(1.01, 0.48, 1.41))
	_add(foot, "ToeLame", _sphere(0.044, 8), Vector3(0, -0.039, 0.16), Vector3.ZERO, steel, Vector3(1.1, 0.37, 0.73))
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

func _bind_fitted_armor(model: SkeletalCharacterModel) -> void:
	if is_instance_valid(_model) and _model.skeleton != null and _model.skeleton.skeleton_updated.is_connected(_apply_fitted_armor):
		_model.skeleton.skeleton_updated.disconnect(_apply_fitted_armor)
	_model = model
	_hand_anchor = null
	_shin_mounts.clear()
	_boot_mounts.clear()
	_shin_frames.clear()
	_boot_frames.clear()
	if _model == null or _model.skeleton == null:
		return
	var skeleton: Skeleton3D = _model.skeleton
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
		_shin_mounts.append(_model.wearable_attachment("calf_" + leg))
		_boot_mounts.append(_model.wearable_attachment("foot_" + leg))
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
		_boot_frames.append(ankle.affine_inverse() * Transform3D(Basis.IDENTITY, ankle.origin))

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
