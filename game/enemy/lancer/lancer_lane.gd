extends Node3D
## Ground warning for the thrust, a child of the lancer (local -Z is its heading). The outline is the exact hit area
## (near..far, half width) from the first windup tick; the fill sweeping outwards is the timing. Dim while the heading
## still follows the player, bright once it is locked, white on the thrust. WARN is the last moment for a player too far
## off to True Issen it: a solid, wide-rimmed red instead of the shared cream flash. Presentation only.

enum Mode { TRACKING, LOCKED, STRIKE, WARN }

const LIFT := 0.04
const EDGE := 0.07
const WARN_EDGE := 0.16
## Drawn after other ground warnings on the same plane: a burster's lit disc must not wash the lane out.
const DRAW_PRIORITY := 1
const EDGE_COLORS: Array[Color] = [Color(1.0, 0.55, 0.1, 0.55), Color(1.0, 0.16, 0.05, 1.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 0.05, 0.1, 1.0)]
const FILL_COLORS: Array[Color] = [Color(1.0, 0.45, 0.1, 0.14), Color(1.0, 0.14, 0.05, 0.38), Color(1.0, 0.95, 0.8, 0.6), Color(1.0, 0.0, 0.08, 0.75)]

var near := 0.0
var far := 0.0
var half_width := 0.0
var mode := Mode.TRACKING

var _edge_material := _material()
var _fill_material := _material()
var _left := _strip(_edge_material)
var _right := _strip(_edge_material)
var _start := _strip(_edge_material)
var _end := _strip(_edge_material)
var _fill := _strip(_fill_material)

func _init() -> void:
	visible = false

## Draws the lane from `p_near` to `p_far` metres ahead; `progress` 0..1 is how far the timing fill has swept.
func show_lane(p_near: float, p_far: float, p_half_width: float, progress: float, p_mode: Mode) -> void:
	near = p_near
	far = p_far
	half_width = p_half_width
	mode = p_mode
	visible = far > near
	if not visible:
		return
	var length := far - near
	var swept := length * clampf(progress, 0.0, 1.0)
	var edge := WARN_EDGE if mode == Mode.WARN else EDGE
	_place(_left, -half_width + edge * 0.5, near, far, edge)
	_place(_right, half_width - edge * 0.5, near, far, edge)
	_place(_start, 0.0, near, near + edge, half_width * 2.0)
	_place(_end, 0.0, far - edge, far, half_width * 2.0)
	_place(_fill, 0.0, near, near + swept, half_width * 2.0)
	_edge_material.albedo_color = EDGE_COLORS[mode]
	_fill_material.albedo_color = FILL_COLORS[mode]

func _place(strip: MeshInstance3D, x: float, from: float, to: float, width: float) -> void:
	(strip.mesh as PlaneMesh).size = Vector2(width, maxf(to - from, 0.001))
	strip.position = Vector3(x, LIFT, -(from + to) * 0.5)

func _strip(material: StandardMaterial3D) -> MeshInstance3D:
	var strip := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.material = material
	strip.mesh = mesh
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	return strip

func _material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = DRAW_PRIORITY
	return material
