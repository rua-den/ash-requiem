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

func _build_model() -> Node3D:
	return AshKatanaMesh.build(SPEC)

func _ready() -> void:
	model = _build_model()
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

func mounts_at_palm_center() -> bool:
	return true

func on_equipped(_player: Node) -> void:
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
	if _flare <= 0.0:
		return
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	AshWeaponModel.set_energy(self, 1.0 + _flare)
