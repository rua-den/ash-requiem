class_name AshGroundMarker
extends Node3D
## Flat ring left on the ground under an airborne body (enemy or player): shows where it will land and how
## high it is (smaller + fainter with height). Presentation only: it reads a height, it never writes combat state.

const NODE_NAME := "GroundMarker"
const GROUND_LIFT := 0.03
const HEIGHT_FADE_M := 3.0

var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _min_height := 0.3
var _radius := 0.6
var _max_alpha := 0.55

## Returns the marker child of `owner_node`, creating it on first use.
static func attach(owner_node: Node3D, tuning: AshAerialTuning = null) -> AshGroundMarker:
	var existing := owner_node.get_node_or_null(NODE_NAME) as AshGroundMarker
	if existing != null:
		return existing
	var marker := AshGroundMarker.new()
	marker.name = NODE_NAME
	var t := tuning if tuning != null else AshAerialTuning.shared()
	marker._min_height = t.marker_min_height_m
	marker._radius = t.marker_radius_m
	marker._max_alpha = t.marker_max_alpha
	marker.top_level = true
	marker.visible = false
	owner_node.add_child(marker)
	return marker

func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = Color(0.7, 0.85, 1.0, _max_alpha)
	_material.no_depth_test = false
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := TorusMesh.new()
	ring.inner_radius = _radius * 0.78
	ring.outer_radius = _radius
	ring.rings = 24
	ring.ring_segments = 6
	_mesh = MeshInstance3D.new()
	_mesh.mesh = ring
	_mesh.material_override = _material
	_mesh.scale = Vector3(1.0, 0.02, 1.0)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)

## Call every frame the owner is alive. `height` is metres above the ground; below the minimum the marker hides.
func show_at(ground_xz: Vector3, height: float, floor_y: float = 0.0) -> void:
	var show := height >= _min_height
	visible = show
	if not show:
		return
	global_position = Vector3(ground_xz.x, floor_y + GROUND_LIFT, ground_xz.z)
	var k := clampf(height / HEIGHT_FADE_M, 0.0, 1.0)
	if _mesh != null:
		var s := lerpf(1.35, 0.7, k)
		_mesh.scale = Vector3(s, 0.02, s)
	if _material != null:
		_material.albedo_color.a = lerpf(_max_alpha, _max_alpha * 0.45, k)

func hide_marker() -> void:
	visible = false
