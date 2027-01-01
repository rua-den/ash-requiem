class_name TwinRig
extends WeaponRig
## Ember & Rime rig. The same script serves the fire blade (right hand, under Sword) and the ice blade
## (left hand, under OffhandMount). Emission nodes named "Sparks" / "Mist" are CPUParticles3D whose
## rate rises while an action is active.

## Both approved Lab meshes preserve their own PBR materials in combat and armory.
const EMBER_SPEC := {"part": &"Ember", "length": 0.55}
const RIME_SPEC := {"part": &"Rime", "length": 0.50}
const TRAIL_BASE_X := 0.3
const ORBIT_ACTION := &"twin_blades_heavy_orbit"
## Two open crescent wakes follow the authored orbit, never the hit query. Radius is read from the animation.
## Narrow inner bleed, saturated elemental body, a hot outer cutting rim, and transparent outer falloff.
const WAKE_SEGMENTS := 32
const WAKE_SWEEP := 110.0
const WAKE_BANDS: Array[float] = [-0.36, -0.18, 0.025, 0.105, 0.17]
const EMBER_WAKE: Array[Color] = [
	Color(0.72, 0.10, 0.025, 0.0), Color(1.0, 0.24, 0.035, 0.72),
	Color(1.0, 0.53, 0.10, 0.88), Color(1.0, 0.92, 0.76, 0.96), Color(1.0, 0.37, 0.06, 0.0),
]
const RIME_WAKE: Array[Color] = [
	Color(0.035, 0.22, 0.73, 0.0), Color(0.08, 0.56, 1.0, 0.72),
	Color(0.21, 0.83, 1.0, 0.88), Color(0.78, 0.96, 1.0, 0.96), Color(0.12, 0.60, 1.0, 0.0),
]
static var _wake_meshes: Dictionary = {}

var _glows: Array = []
var _flare := 0.0
var _time := 0.0
var _particles: Array[CPUParticles3D] = []
var _held_motes: Array[CPUParticles3D] = []
var _player: Node
var _carry_hand: HeldSwordPose
var _model: SkeletalCharacterModel
var _held_blade: Node3D
var _blade_rest_basis := Basis.IDENTITY
var _fitted_carry := false
var _orbit: Node3D
var _orbit_active: bool = false
var _wakes: Array[MeshInstance3D] = []

func _ready() -> void:
	process_priority = 1200 # The skeletal body mounts the arm chains first.
	_orbit = get_node_or_null("OrbitPivot") as Node3D
	var held_path: String = "LArm/LFore/LHand/Blade" if _orbit != null else "Blade"
	_held_blade = get_node_or_null(held_path) as Node3D
	if _held_blade != null:
		_blade_rest_basis = _held_blade.basis
	for container in find_children("Blade", "Node3D", true, false):
		if not container is MeshInstance3D:
			if container == _held_blade:
				_swap_blade(_held_blade)
			else:
				_strip_solid_echo(container as Node3D)
	_glows = RigGlow.collect(self)
	for node in find_children("*", "CPUParticles3D", true, false):
		var emitter := node as CPUParticles3D
		_particles.append(emitter)
		if _held_blade != null and _held_blade.is_ancestor_of(emitter):
			emitter.scale_amount_min = 0.45
			emitter.scale_amount_max = 0.65
			emitter.emitting = false
			_held_motes.append(emitter)

## The armory is an equipment stand, not a paused fighter: remove the left-arm
## animation transform and hide spectral geometry before stage framing.
func prepare_for_display() -> void:
	super.prepare_for_display()
	if _orbit != null:
		_orbit.hide()
	if _held_blade != null:
		_held_blade.global_transform = global_transform
		# Both point up after the stage auto-orient, while their silver edges
		# still open outward. Turn the display faces slightly toward the key.
		_held_blade.rotate_object_local(Vector3.RIGHT, deg_to_rad(-12.0 if _orbit == null else 12.0))

## The orbit animation still draws its fiery and frosty wake around the player.
## The solid blade meshes stay in the hands throughout that move.
func _strip_solid_echo(container: Node3D) -> void:
	for child: Node in container.get_children():
		if child is MeshInstance3D:
			if child.name in [&"HeatShimmer", &"FrostAura"]:
				_shape_wake(child as MeshInstance3D)
			else:
				child.queue_free()

## Replace each isolated spindle with one open swept blade of light. Its transparent tail/inner side and
## tapered cutting edge keep the fighter and targets in view; the old emitters supply the loose fire/ice motes.
func _shape_wake(wake: MeshInstance3D) -> void:
	wake.mesh = _wake_mesh(wake.name == &"FrostAura")
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	wake.material_override = mat
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wakes.append(wake)
	_align_wake(wake)

## Static indexed strip: five colour bands across a gently raised, tapered crescent. Two small meshes
## per orbit (no per-frame mesh allocation, shader, or new texture); the opponent's depth still occludes them.
static func _wake_mesh(ice: bool) -> ArrayMesh:
	if _wake_meshes.has(ice):
		return _wake_meshes[ice] as ArrayMesh
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var palette: Array[Color] = RIME_WAKE if ice else EMBER_WAKE
	var bands: int = WAKE_BANDS.size()
	for i: int in range(WAKE_SEGMENTS + 1):
		var u: float = float(i) / float(WAKE_SEGMENTS)
		var angle: float = deg_to_rad(-WAKE_SWEEP * (1.0 - u))
		var taper: float = pow(maxf(sin(PI * u), 0.0), 0.65)
		var strength: float = minf(taper * 1.5, 1.0) * lerpf(0.28, 1.0, u)
		for j: int in range(bands):
			var radius: float = lerpf(0.96, 1.0, u) + WAKE_BANDS[j] * taper
			var lift: float = 0.13 * taper * (1.0 - float(j) / float(bands - 1)) + 0.08 * taper * (1.0 - u)
			vertices.append(Vector3(cos(angle) * radius, lift, sin(angle) * radius))
			var tint: Color = palette[j]
			tint.a *= strength
			colors.append(tint)
			if i < WAKE_SEGMENTS and j < bands - 1:
				var k: int = i * bands + j
				indices.append_array(PackedInt32Array([k, k + bands, k + 1, k + 1, k + bands, k + bands + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_wake_meshes[ice] = mesh
	return mesh

## Preserve animation-driven visibility and particle nodes under each OrbitFire/OrbitIce station,
## but centre the crescent on OrbitPivot instead of the old tangent shell. As the throw expands/retracts,
## its sweep follows the same animated radius. Opposite station headings keep a clear gap between the colours.
func _align_wake(wake: MeshInstance3D) -> void:
	var blade: Node3D = wake.get_parent_node_3d()
	var station: Node3D = blade.get_parent_node_3d()
	var radius: float = maxf(Vector2(station.position.x, station.position.z).length(), 0.01)
	var heading: float = -atan2(station.position.z, station.position.x)
	var sweep_basis := Basis(Vector3.UP, heading) * Basis.from_scale(Vector3(radius, 1.0, radius))
	wake.transform = (station.transform * blade.transform).affine_inverse() * Transform3D(sweep_basis, Vector3.ZERO)

## Replaces the placeholder meshes under one Blade container with the falchion model; markers and particles stay.
func _swap_blade(container: Node3D) -> void:
	var rel := String(get_path_to(container))
	var ice := rel.contains("Ice") or rel.contains("LHand")
	for child in container.get_children():
		if child is MeshInstance3D:
			container.remove_child(child)
			child.queue_free()
	var model := TwinBladeModel.build(RIME_SPEC if ice else EMBER_SPEC)
	container.add_child(model)
	var tip_x := (model.get_node("Tip") as Node3D).position.x
	for pair in [["TrailBase", TRAIL_BASE_X], ["TrailTip", tip_x], ["Sparks", tip_x * 0.5], ["Mist", tip_x * 0.5]]:
		var node := container.get_node_or_null(String(pair[0])) as Node3D
		if node != null:
			node.position.x = float(pair[1])
	for emitter in container.find_children("*", "CPUParticles3D", false, false):
		(emitter as CPUParticles3D).emission_box_extents.x = tip_x * 0.4

## Keep the procedural hierarchy intact. On anatomical Lab skins the actual held
## blades follow the final wrists instead of inheriting the invisible procedural arms.
func preserves_authored_grip_basis() -> bool:
	return true

func _exit_tree() -> void:
	_bind_model(null)

func on_unequipped() -> void:
	_clear_carry_fit()
	_orbit_active = false
	_player = null
	_bind_model(null)
	_flare = 0.0
	for emitter in _held_motes:
		emitter.emitting = false
	RigGlow.set_mult(_glows, 1.0)

func on_equipped(player: Node) -> void:
	_player = player
	_orbit_active = false

func on_action(action_id: StringName, phase: String, _elapsed: float) -> void:
	if is_instance_valid(_carry_hand):
		_carry_hand.set_finishing_cut(action_id == &"twin_blades_light_3")
	_orbit_active = action_id == ORBIT_ACTION and phase != "neutral"
	if phase == "active":
		_flare = maxf(_flare, 0.5)
		for p in _particles:
			p.speed_scale = 1.8

func on_hit(_event: Dictionary) -> void:
	_flare = 1.2

func on_issen(_kind: String) -> void:
	_flare = 2.2

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _orbit != null:
		_orbit.visible = _orbit_active
		if _orbit_active:
			for wake in _wakes:
				_align_wake(wake)
				var mat := wake.material_override as StandardMaterial3D
				mat.albedo_color.a = 0.70 if GameSettings.effects_level() == 0 else 1.0
	if _held_blade != null:
		_held_blade.visible = true
		if is_instance_valid(_player):
			var body := _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
			if body != _model:
				_bind_model(body)
			_fit_palm()
	_time += delta
	_flare = maxf(_flare - delta * 4.0, 0.0)
	var glow := 1.0 + _flare + 0.06 * sin(_time * 6.0)
	RigGlow.set_mult(_glows, glow)

	for emitter in _held_motes:
		emitter.emitting = _flare > 0.24
	for p in _particles:
		p.speed_scale = move_toward(p.speed_scale, 1.0, delta * 2.0)

func _bind_model(model: SkeletalCharacterModel) -> void:
	if is_instance_valid(_carry_hand):
		_carry_hand.release()
	_carry_hand = HeldSwordPose.bind(model, self, _orbit != null)
	# Only the physical blades/markers follow skinning's current pose. Leave
	# the procedural arm and spectral orbit on their original interpolation.
	if is_instance_valid(_held_blade):
		_held_blade.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if is_instance_valid(_carry_hand) and _carry_hand.follows_final_hand() else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if is_instance_valid(_model) and _model.skeleton != null and _model.skeleton.skeleton_updated.is_connected(_fit_palm):
		_model.skeleton.skeleton_updated.disconnect(_fit_palm)
	_model = model
	if _model != null and _model.skeleton != null:
		_model.skeleton.skeleton_updated.connect(_fit_palm)

func _fit_palm() -> void:
	if not is_visible_in_tree() or not is_instance_valid(_held_blade) or not _held_blade.is_inside_tree() or not is_instance_valid(_model):
		return
	var left: bool = _orbit != null
	var palm: BoneAttachment3D = _model.offhand_attachment if left else _model.hand_attachment
	# The skeleton can publish its last update while the blade and attachments leave the arena.
	if is_instance_valid(palm) and palm.is_inside_tree():
		_held_blade.global_position = _model.palm_position(left)
		if is_instance_valid(_carry_hand) and _carry_hand.follows_final_hand():
			# The two meshes already carry opposite edge rolls in the grip frame.
			# Keep that frame rigid to the actual hand through attack and recovery.
			_held_blade.global_basis = _model.weapon_grip_basis(left)
			_fitted_carry = true
			return
		var carry := _carry_hand.carry_weight() if is_instance_valid(_carry_hand) else (1.0 if _model.is_neutral_carry_pose() else 0.0)
		var mount := _held_blade.get_parent_node_3d()
		if carry > 0.0 and mount != null:
			var authored := mount.global_basis * _blade_rest_basis
			_held_blade.global_basis = HeldSwordPose.blend_grip(authored, _model.weapon_grip_basis(left), carry)
			_fitted_carry = true
		else:
			_clear_carry_fit()

func _clear_carry_fit() -> void:
	if _fitted_carry and is_instance_valid(_held_blade):
		_held_blade.basis = _blade_rest_basis
	_fitted_carry = false
