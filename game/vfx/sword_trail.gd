class_name SwordTrail
extends MeshInstance3D

## Additive ribbon between the blade base and tip, sampled each render frame.
## On while the player's current attack action is in its startup tail or active window,
## then fades out over FADE_OUT_SECONDS. While the animation is frozen (hitstop) no new
## samples are pushed, so the trail simply holds its shape.

const MAX_SAMPLES := 14
const SUBDIVISIONS := 3
const FADE_OUT_SECONDS := 0.08
const LEAD_IN_SECONDS := 0.02
const MIN_SAMPLE_DELTA := 0.002
const RIBBON_INNER := 0.45
const COLOR_LIGHT := Color(0.72, 0.9, 1.0)
const COLOR_HEAVY := Color(1.0, 0.52, 0.12)
const COLOR_DASH := Color(0.15, 0.95, 1.0)

@export var base_path: NodePath = ^"Motor/ArmRig/Forearm/Sword/BladeBase"
@export var tip_path: NodePath = ^"Motor/ArmRig/Forearm/Sword/BladeTip"

var _player: Node
var _base: Node3D
var _tip: Node3D
var _mesh := ImmediateMesh.new()
var _bases: Array[Vector3] = []
var _tips: Array[Vector3] = []
var _emitting := false
var _fade := 0.0
var _instance := -1
var _color := COLOR_LIGHT

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material_override = material
	_player = get_parent()
	_base = _player.get_node_or_null(base_path) as Node3D
	_tip = _player.get_node_or_null(tip_path) as Node3D
	visible = false

func is_trail_visible() -> bool:
	return visible and _fade > 0.0 and _bases.size() >= 2

func _process(delta: float) -> void:
	if _base == null or _tip == null or _player == null:
		return
	var state := _read_state()
	var emitting: bool = state.emitting
	if emitting:
		if not _emitting or state.instance != _instance:
			_bases.clear()
			_tips.clear()
		_instance = state.instance
		_color = state.color
		_fade = 1.0
		_push_sample()
	else:
		_fade = maxf(_fade - delta / FADE_OUT_SECONDS, 0.0)
	_emitting = emitting
	if _fade <= 0.0 or _bases.size() < 2:
		if _fade <= 0.0 and not _bases.is_empty():
			_bases.clear()
			_tips.clear()
		visible = false
		return
	visible = true
	_rebuild()

func _read_state() -> Dictionary:
	var result := {"emitting": false, "instance": -1, "color": _color}
	var runner: Variant = _player.get("action_runner")
	if runner == null or runner.current_action == null:
		return result
	var action: CombatAction = runner.current_action
	var elapsed := float(runner.elapsed_ticks) / 60.0
	var active_start: float = action.startup_seconds
	var active_end: float = active_start + action.active_seconds
	result.emitting = elapsed >= active_start - LEAD_IN_SECONDS and elapsed < active_end
	result.instance = runner.instance_id
	var id := String(runner.current_action_id)
	result.color = COLOR_DASH if id.begins_with("dash") else COLOR_HEAVY if id.begins_with("heavy") else COLOR_LIGHT
	return result

func _push_sample() -> void:
	var tip_pos := _tip.global_position
	# Ribbon covers only the outer blade so the arc reads as a slash, not a solid fan.
	var base_pos := _base.global_position.lerp(tip_pos, RIBBON_INNER)
	if not _bases.is_empty() and _bases[0].distance_to(base_pos) < MIN_SAMPLE_DELTA and _tips[0].distance_to(tip_pos) < MIN_SAMPLE_DELTA:
		return
	_bases.push_front(base_pos)
	_tips.push_front(tip_pos)
	if _bases.size() > MAX_SAMPLES:
		_bases.pop_back()
		_tips.pop_back()

static func _spline(points: Array[Vector3], index: int, t: float) -> Vector3:
	var p1 := points[index]
	var p2 := points[index + 1]
	var p0 := points[maxi(index - 1, 0)]
	var p3 := points[mini(index + 2, points.size() - 1)]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)

func _rebuild() -> void:
	_mesh.clear_surfaces()
	var count := _bases.size()
	var steps := (count - 1) * SUBDIVISIONS
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step in steps + 1:
		var index := mini(step / SUBDIVISIONS, count - 2)
		var t := float(step - index * SUBDIVISIONS) / float(SUBDIVISIONS)
		var u := float(step) / float(steps)
		var alpha := pow(1.0 - u, 2.2) * 0.75 * _fade
		_mesh.surface_set_color(Color(_color.r, _color.g, _color.b, alpha * 0.3))
		_mesh.surface_add_vertex(_spline(_bases, index, t))
		_mesh.surface_set_color(Color(_color.r, _color.g, _color.b, alpha))
		_mesh.surface_add_vertex(_spline(_tips, index, t))
	_mesh.surface_end()
