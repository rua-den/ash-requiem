class_name AshAttackTelegraph
extends Node3D
## Ground sector (matching the real hit area) + big "!" billboard. Built in code.
## Faces -Z in local space; parent it to the attacker.

const LOW_COLOR := Color(1.0, 0.1, 0.05)
const CUE_COLOR := Color(1.0, 0.95, 0.5)
const ARMOR_COLOR := Color(0.85, 0.92, 1.0) # armored window: light hits will not interrupt

var _base: MeshInstance3D
var _fill: MeshInstance3D
var _base_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D
var _mark: Label3D
var radius := 1.8
var half_angle_deg := 70.0

func _ready() -> void:
	_build()
	visible = false

func _make_mat(a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(LOW_COLOR.r, LOW_COLOR.g, LOW_COLOR.b, a)
	return m

func _sector_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	verts.append(Vector3.ZERO)
	var steps := 24
	for i in steps + 1:
		var ang := deg_to_rad(lerpf(-half_angle_deg, half_angle_deg, float(i) / steps))
		verts.append(Vector3(sin(ang), 0.0, -cos(ang)))
	for i in steps:
		idx.append_array([0, i + 1, i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build() -> void:
	if _base != null:
		return
	var mesh := _sector_mesh()
	_base_mat = _make_mat(0.28)
	_base = MeshInstance3D.new()
	_base.mesh = mesh
	_base.material_override = _base_mat
	_base.scale = Vector3(radius, 1.0, radius)
	_base.position.y = 0.04
	add_child(_base)
	_fill_mat = _make_mat(0.5)
	_fill = MeshInstance3D.new()
	_fill.mesh = mesh
	_fill.material_override = _fill_mat
	_fill.position.y = 0.06
	add_child(_fill)
	_mark = Label3D.new()
	_mark.text = "!"
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.shaded = false
	_mark.double_sided = true
	_mark.font_size = 160
	_mark.pixel_size = 0.012
	_mark.outline_size = 32
	_mark.position = Vector3(0, 2.7, 0)
	_mark.render_priority = 11
	_mark.outline_render_priority = 10
	add_child(_mark)

## progress 0..1 across the windup. cue = final "about to hit" phase.
func set_progress(progress: float, cue: bool, armor := false) -> void:
	_build()
	var p := clampf(progress, 0.0, 1.0)
	var r := radius * maxf(p, 0.05)
	_fill.scale = Vector3(r, 1.0, r)
	var col := CUE_COLOR if cue else (ARMOR_COLOR if armor else LOW_COLOR)
	_fill_mat.albedo_color = Color(col.r, col.g, col.b, 0.45 + 0.5 * p)
	_base_mat.albedo_color = Color(col.r, col.g, col.b, 0.28 + (0.25 if (cue or armor) else 0.0))
	_mark.modulate = col
	_mark.outline_modulate = Color(0.5, 0.2, 0, 1) if cue else (Color(0.15, 0.2, 0.35, 1) if armor else Color(0.25, 0, 0, 1))
	var pulse := 1.0 + (0.25 * sin(Time.get_ticks_msec() * 0.04) if cue else 0.0)
	_mark.scale = Vector3.ONE * (1.0 + 0.3 * p) * pulse

## Bright full-area flash at the strike frame.
func set_strike() -> void:
	_build()
	_fill.scale = Vector3(radius, 1.0, radius)
	_fill_mat.albedo_color = Color(1, 1, 1, 0.95)
	_base_mat.albedo_color = Color(1, 1, 1, 0.6)
	_mark.modulate = Color(1, 1, 1)
