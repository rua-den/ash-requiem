class_name AshAttackTelegraph
extends Node3D
## Ground sector (matching the real hit area) + billboard mark. Built in code.
## Faces -Z in local space; parent it to the attacker.
## Floor language: this is the ONLY saturated red on the floor. A bright edge marks the exact reach,
## the fill ramps from faint to solid toward the strike. `unblockable` adds a crimson+white pulsing
## double ring and a white "!!" so it cannot be mistaken for a normal (blockable) telegraph.

const LOW_COLOR := Color(1.0, 0.08, 0.04)
const EDGE_COLOR := Color(1.0, 0.42, 0.3)
const MARK_HEIGHT := 3.4 # above the enemy bar (2.2) and well clear of the ground lock brackets
const MARK_COLOR := Color(1.0, 0.62, 0.12)
const CUE_COLOR := Color(1.0, 0.95, 0.5)
const ARMOR_COLOR := Color(0.85, 0.92, 1.0) # armored window: light hits will not interrupt
# An outlined area stays readable over tiles. The inset bright band appears exactly in the cue window.
const FILL_MIN: float = 0.06
const FILL_RANGE: float = 0.19
const BASE_ALPHA: float = 0.07
const BASE_ALPHA_CUE_BONUS: float = 0.06
const STRIKE_FILL_ALPHA: float = 0.25
const STRIKE_BASE_ALPHA: float = 0.10
const ARMOR_MARK_LIFT: float = 1.1 # clear the grunt's ARMOR label
const EDGE_SHADOW: Color = Color(0.06, 0.015, 0.025)
const UNBLOCK_COLOR := Color(0.9, 0.0, 0.12)

var _base: MeshInstance3D
var _fill: MeshInstance3D
var _edge: MeshInstance3D
var _cue_band: MeshInstance3D
var _ring_a: MeshInstance3D
var _ring_b: MeshInstance3D
var _base_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D
var _edge_mat: StandardMaterial3D
var _ring_a_mat: StandardMaterial3D
var _ring_b_mat: StandardMaterial3D
var _mark: Label3D
var radius := 1.8
var half_angle_deg := 70.0
var unblockable := false
## Height of the "!" above the attacker's origin; set before the node enters the tree.
var mark_height := MARK_HEIGHT

func _ready() -> void:
	_build()
	visible = false

func _make_mat(a: float, col := LOW_COLOR) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, a)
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
	return _mesh_from(verts, idx)

func _mesh_from(verts: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## Unit-radius arc band between r0 and r1 over the sector's angle span.
func _arc_band(r0: float, r1: float, side_width: float = 0.0) -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var steps := 48
	for i in steps + 1:
		var ang := deg_to_rad(lerpf(-half_angle_deg, half_angle_deg, float(i) / steps))
		verts.append(Vector3(sin(ang) * r0, 0.0, -cos(ang) * r0))
		verts.append(Vector3(sin(ang) * r1, 0.0, -cos(ang) * r1))
	for i in steps:
		var a := i * 2
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	if side_width > 0.0 and half_angle_deg < 175.0:
		for sgn: float in [-1.0, 1.0]:
			var ang := deg_to_rad(half_angle_deg) * sgn
			var dir := Vector3(sin(ang), 0.0, -cos(ang))
			var side := Vector3(cos(ang), 0.0, sin(ang)) * side_width
			var b := verts.size()
			verts.append_array([side, -side, dir + side, dir - side])
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	return _mesh_from(verts, idx)

func _add_layer(mesh: Mesh, mat: Material, y: float, scaled := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = y
	if scaled:
		mi.scale = Vector3(radius, 1.0, radius)
	add_child(mi)
	return mi

func _build() -> void:
	if _base != null:
		return
	var mesh := _sector_mesh()
	_base_mat = _make_mat(0.2)
	_base = _add_layer(mesh, _base_mat, 0.04)
	_fill_mat = _make_mat(0.3)
	_fill = _add_layer(mesh, _fill_mat, 0.06, false)
	var shadow: StandardMaterial3D = _make_mat(0.94, EDGE_SHADOW)
	shadow.render_priority = 1
	_add_layer(_arc_band(0.87, 1.025, 0.065), shadow, 0.075)
	_edge_mat = _make_mat(1.0, EDGE_COLOR)
	_edge_mat.render_priority = 2
	_edge = _add_layer(_arc_band(0.925, 1.0, 0.035), _edge_mat, 0.08)
	if unblockable:
		_ring_a_mat = _make_mat(0.9, UNBLOCK_COLOR)
		_ring_a = _add_layer(_arc_band(0.8, 0.86), _ring_a_mat, 0.09)
		_ring_b_mat = _make_mat(0.9, Color.WHITE)
		_ring_b = _add_layer(_arc_band(0.58, 0.65), _ring_b_mat, 0.1)
	else:
		var cue_mat: StandardMaterial3D = _make_mat(1.0, CUE_COLOR)
		cue_mat.render_priority = 2
		_cue_band = _add_layer(_arc_band(0.76, 0.83), cue_mat, 0.09)
		_cue_band.visible = false
	_mark = Label3D.new()
	_mark.text = "!!" if unblockable else "!"
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.shaded = false
	_mark.double_sided = true
	_mark.font_size = 160
	_mark.pixel_size = 0.008
	_mark.outline_size = 32
	_mark.position = Vector3(0, mark_height, 0)
	_mark.render_priority = 11
	_mark.outline_render_priority = 10
	add_child(_mark)

## World position of the "!" (test hook). Floats above the head, never at the feet.
func mark_anchor() -> Vector3:
	_build()
	return _mark.global_position

## progress 0..1 across the windup. cue = final "about to hit" phase.
func set_progress(progress: float, cue: bool, armor := false) -> void:
	_build()
	var p := clampf(progress, 0.0, 1.0)
	var r := radius * maxf(p, 0.05)
	_fill.scale = Vector3(r, 1.0, r)
	var t := Time.get_ticks_msec() * 0.001
	if unblockable:
		var beat := 0.5 + 0.5 * sin(t * (10.0 + 14.0 * p))
		_fill_mat.albedo_color = Color(UNBLOCK_COLOR.r, UNBLOCK_COLOR.g, UNBLOCK_COLOR.b, 0.3 + 0.5 * p)
		_base_mat.albedo_color = Color(UNBLOCK_COLOR.r, UNBLOCK_COLOR.g, UNBLOCK_COLOR.b, 0.25)
		_edge_mat.albedo_color = Color(1.0, 0.85, 0.85, 0.9).lerp(Color(1, 1, 1, 1), beat)
		_ring_a_mat.albedo_color = UNBLOCK_COLOR.lerp(Color(1.0, 0.1, 0.2), beat)
		_ring_b_mat.albedo_color = Color.WHITE if cue else Color(1, 1, 1, 0.32 + 0.24 * (1.0 - beat))
		_mark.modulate = Color.WHITE if cue else Color(1.0, 0.78, 0.8)
		_mark.outline_modulate = Color(0.7, 0.0, 0.1, 1)
		_mark.scale = Vector3.ONE * (1.0 + 0.3 * p) * (1.0 + 0.2 * beat)
		return
	_cue_band.visible = cue
	var col := CUE_COLOR if cue else (ARMOR_COLOR if armor else LOW_COLOR)
	var ramp := p * p
	_fill_mat.albedo_color = Color(col.r, col.g, col.b, FILL_MIN + FILL_RANGE * ramp)
	_base_mat.albedo_color = Color(col.r, col.g, col.b, BASE_ALPHA + (BASE_ALPHA_CUE_BONUS if (cue or armor) else 0.0))
	_mark.position.y = mark_height + (ARMOR_MARK_LIFT if armor or _owner_shows_armor_label() else 0.0)
	var edge_col := col if (cue or armor) else EDGE_COLOR
	_edge_mat.albedo_color = Color(edge_col.r, edge_col.g, edge_col.b, 0.75 + 0.25 * p)
	_mark.modulate = col if (cue or armor) else MARK_COLOR
	_mark.outline_modulate = Color(0.5, 0.2, 0, 1) if cue else (Color(0.15, 0.2, 0.35, 1) if armor else Color(0.3, 0.1, 0, 1))
	var pulse := 1.0 + (0.25 * sin(Time.get_ticks_msec() * 0.04) if cue else 0.0)
	_mark.scale = Vector3.ONE * (1.0 + 0.3 * p) * pulse

## True while the attacker's own "ARMOR" label is up (the grunt); other attackers have none.
func _owner_shows_armor_label() -> bool:
	var parent := get_parent()
	var label: Variant = parent.get("_armor_label") if parent != null else null
	return label is Label3D and (label as Label3D).visible

## Bright full-area flash at the strike frame.
func set_strike() -> void:
	_build()
	_fill.scale = Vector3(radius, 1.0, radius)
	var fill_alpha: float = 0.4 if unblockable else STRIKE_FILL_ALPHA
	_fill_mat.albedo_color = Color(1, 1, 1, fill_alpha)
	_base_mat.albedo_color = Color(1, 1, 1, STRIKE_BASE_ALPHA)
	_edge_mat.albedo_color = Color(1, 1, 1, 1)
	if unblockable:
		_ring_a_mat.albedo_color = Color(1, 1, 1, 1)
		_ring_b_mat.albedo_color = Color(1, 1, 1, 1)
	else:
		_cue_band.visible = true
	_mark.modulate = Color(1, 1, 1)
