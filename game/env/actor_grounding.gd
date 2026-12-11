class_name AshActorGrounding
extends Node3D
## Presentation only. Grounds fighters in the arena: a soft contact shadow under the player
## and every live enemy, plus a small warm "carried ember" light that lifts the floor around the
## player so a dark silhouette never sits on dark stone. It only reads positions from the arena.

const MAX_SHADOWS := 20
const LIGHT_HEIGHT := 2.6
const SHADOW_Y := 0.018

var _arena: Node
var _quads: Array[MeshInstance3D] = []
var _light: OmniLight3D

func _ready() -> void:
	_arena = get_parent()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.62)
	mat.albedo_texture = AshArenaEnvironment.soft_dot()
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	qm.orientation = PlaneMesh.FACE_Y
	qm.material = mat
	for i in MAX_SHADOWS:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_quads.append(mi)
	_light = OmniLight3D.new()
	_light.name = "EmberCarry"
	_light.light_color = Color(1.0, 0.64, 0.38)
	_light.light_energy = 1.1
	_light.omni_range = 6.5
	_light.omni_attenuation = 1.4
	_light.light_specular = 0.0
	_light.shadow_enabled = false
	_light.light_volumetric_fog_energy = 0.0
	add_child(_light)

func _process(_delta: float) -> void:
	var used := 0
	var player: Variant = _arena.get("player")
	if player is Node3D:
		var motor := (player as Node3D).get_node_or_null("Motor") as Node3D
		var at: Node3D = motor if motor != null else player as Node3D
		used = _place(used, at.global_position, 0.62)
		_light.global_position = Vector3(at.global_position.x, LIGHT_HEIGHT, at.global_position.z)
	var foes: Variant = _arena.get("grunts")
	if foes is Array:
		for g in foes:
			if used >= MAX_SHADOWS:
				break
			if g is Node3D and is_instance_valid(g) and (g as Node3D).is_inside_tree() and (g as Node3D).visible:
				used = _place(used, (g as Node3D).global_position, 0.7)
	for i in range(used, _quads.size()):
		_quads[i].visible = false

## Shadow shrinks and fades with height above the floor (jumps, launches).
func _place(slot: int, pos: Vector3, radius: float) -> int:
	var h := maxf(pos.y, 0.0)
	var k := 1.0 / (1.0 + h * 0.9)
	var q := _quads[slot]
	q.visible = true
	q.global_position = Vector3(pos.x, SHADOW_Y, pos.z)
	var d := radius * 2.0 * k
	q.scale = Vector3(d * 1.25, 1.0, d)
	return slot + 1
