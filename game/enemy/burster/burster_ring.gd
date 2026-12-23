extends Node3D
## The burster's ground warning: an outline at exactly the blast radius and a fill that grows out to it as the fuse
## burns. Presentation only. A child of the burster, which holds still for as long as it shows.

const LIFT := 0.04
const FUSE_COLOR := Color(1.0, 0.35, 0.05)
const CUE_COLOR := Color(1.0, 0.95, 0.5)
const RIM_WIDTH := 0.1

var radius := 0.0
var progress := 0.0
var cue := false
var _rim: StandardMaterial3D
var _fill: StandardMaterial3D
var _disc: MeshInstance3D

func setup(p_radius: float) -> void:
	radius = p_radius
	position.y = LIFT
	var torus := TorusMesh.new()
	torus.outer_radius = radius
	torus.inner_radius = radius - RIM_WIDTH
	torus.rings = 48
	torus.ring_segments = 6
	_rim = _material(0.9)
	_add(torus, _rim).scale.y = 0.05
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 48
	disc.rings = 0
	_fill = _material(0.2)
	_disc = _add(disc, _fill)
	visible = false

func show_fuse(p_progress: float, p_cue: bool) -> void:
	progress = clampf(p_progress, 0.0, 1.0)
	cue = p_cue
	visible = true
	var color := CUE_COLOR if cue else FUSE_COLOR
	_rim.albedo_color = Color(color, 0.9)
	_fill.albedo_color = Color(color, 0.4 if cue else 0.2)
	var k := maxf(progress, 0.05)
	_disc.scale = Vector3(k, 1.0, k)

func clear() -> void:
	progress = 0.0
	cue = false
	visible = false

func _material(alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(FUSE_COLOR, alpha)
	return material

func _add(mesh: Mesh, material: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance
