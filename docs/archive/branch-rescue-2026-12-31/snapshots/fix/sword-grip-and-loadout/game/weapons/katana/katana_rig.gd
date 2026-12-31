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

## Edit on KatanaRig in katana_rig.tscn. Local X/Y/Z, degrees.
## Zero is the stock pose; this rotates the entire sword around the grip.
@export var sword_rotation_degrees := Vector3.ZERO

var model: Node3D
var _flare := 0.0

func _ready() -> void:
	model = AshWeaponModel.build(SPEC)
	var grip: Vector3 = SPEC["offset"]
	var turn := Basis.from_euler(sword_rotation_degrees * (PI / 180.0))
	var around_grip := Transform3D(turn, grip - turn * grip)
	model.transform = around_grip
	add_child(model)
	var model_tip := model.get_node_or_null("Tip") as Marker3D
	if model_tip == null:
		return
	var base := get_node_or_null(trail_base) as Node3D
	var tip := get_node_or_null(trail_tip) as Node3D
	if base != null:
		base.position = around_grip * (model_tip.position * TRAIL_BASE_FRACTION)
	if tip != null:
		tip.position = around_grip * model_tip.position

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
