class_name KatanaRig
extends WeaponRig
## Requiem blade visual: a procedural gothic katana (AshKatanaMesh): dark steel, bright bevelled edge, winged guard,
## ember rim and a heat glow toward the tip. Presentation only; the trail markers follow the visual blade (reach comes from the actions).

const SPEC := {
	# Grip centre (the middle of the tsuka) is the mesh origin; length is grip-to-tip.
	"grip_y": 0.0,
	"length": AshKatanaMesh.GRIP_TO_TIP,
	"offset": Vector3.ZERO,
	"steel": Color(0.2, 0.22, 0.28),
	"rim": Color(1.0, 0.45, 0.12),
	"heat": Color(1.0, 0.3, 0.05),
	"heat_amount": 0.1,
	"rim_strength": 0.3,
	"gem_heat": 1.3,
	"edge_dark": 0.25,
	"metallic": 0.7,
	"accent": Color(0.5, 0.32, 0.12),
	"wood": Color(0.07, 0.045, 0.05),
}
## Art direction (revert: empty this table): a cool blade for the Warden so he does not read as the knight with the same ember sword.
const FIGHTER_BLADE := {
	&"warden": {"steel": Color(0.32, 0.46, 0.9), "rim": Color(0.35, 0.74, 1.0), "heat": Color(0.2, 0.55, 1.0)},
}
const TRAIL_BASE_FRACTION := 0.3  # of the visible blade, from the grip
const FLARE_DECAY := 4.0

## Local X/Y/Z rotation for the entire sword, authored in degrees.
## Zero preserves the calibrated stock pose and grip pivot.
@export var sword_rotation_degrees := Vector3.ZERO

var model: Node3D
var _flare := 0.0
var _wearer: Node
var _body: SkeletalCharacterModel
var _carry_hand: HeldSwordPose
var _rest_basis: Basis
var _fitted_ready := false

func _ready() -> void:
	process_priority = 1200
	_rest_basis = self.basis
	model = AshKatanaMesh.build(SPEC)
	add_child(model)
	var model_tip := model.get_node_or_null("Tip") as Node3D
	if model_tip == null:
		return
	var base := get_node_or_null(trail_base) as Node3D
	var tip := get_node_or_null(trail_tip) as Node3D
	var grip := Vector3.ZERO
	var basis := Basis.from_euler(sword_rotation_degrees * (PI / 180.0))
	# Keep the calibrated wrapped-handle pivot fixed while rotating the whole
	# model. The origin is the negative rotated grip in rig-local space.
	model.transform = Transform3D(basis, -(basis * grip))
	var blade_tip := model.transform * model_tip.position
	if base != null:
		base.position = blade_tip * TRAIL_BASE_FRACTION
	if tip != null:
		tip.position = blade_tip

func preserves_authored_grip_basis() -> bool:
	return true

func requests_authored_hand_socket() -> bool:
	return true

func mounts_at_palm_center() -> bool:
	return true

func on_equipped(player: Node) -> void:
	_wearer = player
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
				var steel: Color = tint["steel"]
				mat.set_shader_parameter("albedo", steel.lightened(0.55) if mat.resource_name == "edge" else steel)

func on_unequipped() -> void:
	_wearer = null
	_bind_body(null)
	_clear_ready()
	_flare = 0.0
	AshWeaponModel.set_energy(self, 1.0)

func on_action(action_id: StringName, phase: String, _elapsed: float) -> void:
	if is_instance_valid(_carry_hand):
		_carry_hand.set_finishing_cut(action_id == &"light_finish")
	if phase == "active":
		_flare = maxf(_flare, 0.6)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.4

func on_issen(_kind: String) -> void:
	_flare = 2.2

func _exit_tree() -> void:
	_bind_body(null)

func _bind_body(body: SkeletalCharacterModel) -> void:
	if is_instance_valid(_body) and _body.skeleton != null and _body.skeleton.skeleton_updated.is_connected(_fit_ready):
		_body.skeleton.skeleton_updated.disconnect(_fit_ready)
	if is_instance_valid(_carry_hand):
		_carry_hand.release()
	_body = body
	_carry_hand = HeldSwordPose.bind(body, self, false)
	# The skin renders its finalized bones immediately. A second interpolation
	# on the solid prop would render the blade a physics pose behind the fist.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if is_instance_valid(_carry_hand) and _carry_hand.follows_final_hand() else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if body != null and body.skeleton != null:
		body.skeleton.skeleton_updated.connect(_fit_ready)

func _clear_ready() -> void:
	if _fitted_ready:
		basis = _rest_basis
		_fitted_ready = false

func _fit_ready() -> void:
	if not is_visible_in_tree() or not is_instance_valid(_body):
		return
	if is_instance_valid(_carry_hand) and _carry_hand.follows_final_hand():
		# Whole prop, including physical tip and trail markers, in the final animated wrist.
		global_transform = Transform3D(_body.weapon_grip_basis(false), _body.palm_position(false))
		_fitted_ready = true
		return
	var carry := _carry_hand.carry_weight() if is_instance_valid(_carry_hand) else (1.0 if _body.is_neutral_carry_pose() else 0.0)
	var mount := get_parent_node_3d()
	if carry > 0.0 and mount != null and _body.hand_attachment != null and _body.hand_attachment.is_inside_tree():
		global_basis = HeldSwordPose.blend_grip(mount.global_basis * _rest_basis, _body.weapon_grip_basis(false), carry)
		_fitted_ready = true
	else:
		_clear_ready()

func _process(delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(_wearer):
		var body := _wearer.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
		if body != _body:
			_bind_body(body)
		_fit_ready()
	if _flare <= 0.0:
		return
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	AshWeaponModel.set_energy(self, 1.0 + _flare)
