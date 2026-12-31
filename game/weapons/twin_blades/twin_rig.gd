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
## Orbit wake: width per shell radius, and how strong the soft core is.
const WAKE_WIDTH := 0.9
const WAKE_INTENSITY := 0.4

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
				_soften_wake(child as MeshInstance3D)
			else:
				child.queue_free()

## The shimmer shells were fitted around a blade. Alone, their rims and flat ends read as two pipes circling the
## fighter, so each becomes a thin spindle of soft light along the same axis.
func _soften_wake(shell: MeshInstance3D) -> void:
	var tube := shell.mesh as CylinderMesh
	var material := shell.material_override as ShaderMaterial
	if tube == null or material == null:
		return
	var spindle := SphereMesh.new()
	spindle.radius = 0.5
	spindle.height = 1.0
	spindle.radial_segments = 12
	spindle.rings = 6
	shell.mesh = spindle
	shell.scale = Vector3(tube.top_radius * WAKE_WIDTH, tube.height, tube.top_radius * WAKE_WIDTH)
	var soft := material.duplicate() as ShaderMaterial
	soft.set_shader_parameter(&"core_soft", 1.0)
	soft.set_shader_parameter(&"core_power", 3.0)
	soft.set_shader_parameter(&"intensity", WAKE_INTENSITY)
	shell.material_override = soft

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
