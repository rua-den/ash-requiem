class_name AshSoulPickup
extends Node3D
## Soul visual: a flickering ivory ember with a gold halo and, in flight, a tapering trail. Reads rules state,
## writes nothing back. All souls share one mesh and material (AshCinderFxLib); only instance values differ.

const GLOW_SIZE := 1.2
## Share of the flight the trail spans; it closes up over the last quarter so the soul lands clean.
const TRAIL_SPAN := 0.34

var soul_id := 0
var _mesh: MeshInstance3D
var _trail: MeshInstance3D
var _placed := false

func _init() -> void:
	_mesh = AshCinderFxLib.instance(AshCinderFxLib.quad(Vector2(GLOW_SIZE, GLOW_SIZE)), AshCinderFxLib.soul_material())
	_mesh.position.y = 0.6
	add_child(_mesh)

## remaining: 0..1 of lifetime left; absorbing: 0..1 commit progress (0 when idle).
func present(remaining: float, absorbing: float, bob_tick: int) -> void:
	if not _placed:
		# The director places the pickup after adding it; without this the first frame draws it sliding in.
		_placed = true
		reset_physics_interpolation()
	_mesh.position.y = 0.6 + sin(float(bob_tick) * 0.08 + float(soul_id)) * 0.08
	var fade := clampf(remaining * 4.0, 0.25, 1.0)
	_mesh.scale = Vector3.ONE * (fade * (1.0 + absorbing * 0.6))
	_look(absorbing, fade, global_position.y - 0.12)

## In flight: bows along a curve from `origin` to `target` (t 0..1) and leaves a glowing trail. Lands exactly at t = 1.
func fly(origin: Vector3, target: Vector3, t: float, curve: float) -> void:
	var from := origin + Vector3(0, 0.6, 0)
	var to := target + Vector3(0, 1.0, 0)
	var side := (to - from).cross(Vector3.UP).normalized() * (to - from).length() * curve * (1.0 if soul_id % 2 == 0 else -1.0)
	var ctrl := (from + to) * 0.5 + side + Vector3(0, (to - from).length() * 0.25, 0)
	global_position = _point(from, ctrl, to, t)
	_mesh.position.y = 0.0
	_mesh.scale = Vector3.ONE * (1.1 - 0.5 * t)
	_look(0.5 + 0.5 * t, 1.0, -1000.0)
	_draw_trail(from, ctrl, to, t)

func _look(heat: float, fade: float, floor_y: float) -> void:
	_mesh.set_instance_shader_parameter(&"seed", float(soul_id % 64))
	_mesh.set_instance_shader_parameter(&"heat", heat)
	_mesh.set_instance_shader_parameter(&"fade", fade)
	_mesh.set_instance_shader_parameter(&"floor_y", floor_y)

static func _point(from: Vector3, ctrl: Vector3, to: Vector3, t: float) -> Vector3:
	var u := t * t * (3.0 - 2.0 * t)
	return from.lerp(ctrl, u).lerp(ctrl.lerp(to, u), u)

## The trail lies on the flight curve itself (no history, no particles): only instance values change.
func _draw_trail(from: Vector3, ctrl: Vector3, to: Vector3, t: float) -> void:
	var span := minf(t, TRAIL_SPAN * (1.0 - smoothstep(0.75, 1.0, t)))
	if t >= 1.0 or span <= 0.01:
		if _trail != null:
			_trail.visible = false
		return
	if _trail == null:
		_trail = AshCinderFxLib.instance(AshCinderFxLib.soul_trail_mesh(), AshCinderFxLib.soul_trail_material())
		_trail.top_level = true
		_trail.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_trail)
		_trail.global_transform = Transform3D.IDENTITY
	_trail.custom_aabb = AABB(from, Vector3.ZERO).expand(ctrl).expand(to).grow(0.5)
	_trail.set_instance_shader_parameter(&"from_pos", from)
	_trail.set_instance_shader_parameter(&"ctrl_pos", ctrl)
	_trail.set_instance_shader_parameter(&"to_pos", to)
	_trail.set_instance_shader_parameter(&"head_t", t)
	_trail.set_instance_shader_parameter(&"span", span)
	_trail.set_instance_shader_parameter(&"length_m", maxf(_point(from, ctrl, to, t).distance_to(_point(from, ctrl, to, t - span)), 0.1))
	_trail.visible = true
