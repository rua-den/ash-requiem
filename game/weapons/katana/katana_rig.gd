class_name KatanaRig
extends WeaponRig
## Requiem blade visual: the CC0 Quaternius claymore, dark steel with an ember rim and a heat glow toward
## the tip. Presentation only; the trail markers follow the visual blade (reach comes from the actions).

const SPEC := {
	"mesh": "res://game/weapons/third_party/quaternius_medieval_weapons/Claymore.obj",
	# Mesh-Y of the middle of the wrapped handle (DarkBrown/Black bands span 0.26..1.44), so the palm and the
	# wrist-rotation pivot sit mid-grip instead of a hand-width toward the pommel.
	"grip_y": 0.85,
	"tip_y": 6.27,
	# grip-to-tip 0.95 m (about 1.15 m with the handle) so the blade stays in proportion with a ~1.7 m body.
	"length": 0.95,
	"roll": 90.0,
	"girth": 1.3,
	"kind_map": {"Red": &"steel", "LightRed": &"gem"},
	"gem_heat": 1.1,
	"offset": Vector3(0.08, 0.0, 0.0),
	"steel": Color(0.22, 0.24, 0.3),
	"rim": Color(1.0, 0.45, 0.12),
	"heat": Color(1.0, 0.3, 0.05),
	"heat_amount": 0.3,
	"rim_strength": 0.5,
	"accent": Color(0.34, 0.17, 0.07),
	"wood": Color(0.09, 0.05, 0.045),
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

func _ready() -> void:
	model = AshWeaponModel.build(SPEC)
	add_child(model)
	var model_tip := model.get_node_or_null("Tip") as Node3D
	if model_tip == null:
		return
	var base := get_node_or_null(trail_base) as Node3D
	var tip := get_node_or_null(trail_tip) as Node3D
	var grip: Vector3 = SPEC["offset"]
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
				mat.set_shader_parameter("albedo", tint["steel"])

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
