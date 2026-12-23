class_name AshWhipArc
extends Node3D
## Low sweep: an annular sector on the ground. Stepping inside the inner radius, leaving the sector or jumping is safe;
## the drawing and the hit test read the same radii, half angle and heading (as veyr/logic/slam_arc.gd does).
## Meshes and materials are built once in `setup`; arming only moves and recolours them.

const RULES := preload("res://game/campaign/garden/rules/garden_rules.gd")

var inner := 1.4
var outer := 4.8
var half_angle := deg_to_rad(75.0)
var _fill: StandardMaterial3D
var _edge: StandardMaterial3D
var _lead: MeshInstance3D
var _lead_material: StandardMaterial3D
var _built := false

func _init() -> void:
	top_level = true
	visible = false
	add_to_group(RULES.GROUP)

func setup(p_inner: float, p_outer: float, p_angle_degrees: float) -> void:
	assert(not _built, "an arc is shaped once")
	_built = true
	inner = p_inner
	outer = p_outer
	half_angle = deg_to_rad(p_angle_degrees * 0.5)
	var t := RULES.TUNING
	_fill = RULES.flat_material(Color(t.danger_color, 0.3))
	_edge = RULES.flat_material(t.danger_color, 1)
	add_child(RULES.flat_mesh(RULES.sector_mesh(inner, outer, -half_angle, half_angle), _fill))
	add_child(RULES.flat_mesh(RULES.sector_mesh(outer - 0.1, outer, -half_angle, half_angle), _edge, 0.01))
	add_child(RULES.flat_mesh(RULES.sector_mesh(inner, inner + 0.1, -half_angle, half_angle), _edge, 0.01))
	for side: float in [-half_angle, half_angle]:
		var ray := RULES.sector_mesh(inner, outer, side - 0.012, side + 0.012, 1)
		add_child(RULES.flat_mesh(ray, _edge, 0.012))
	_lead_material = RULES.flat_material(Color(t.strike_color, 0.0), 2)
	_lead = RULES.flat_mesh(RULES.sector_mesh(inner, outer, -0.11, 0.11, 6), _lead_material, 0.02)
	add_child(_lead)

## `ground` is the floor under the attacker, `aim` the flat direction the arc is centred on.
func arm(ground: Vector3, aim: Vector3) -> void:
	global_position = ground + Vector3.UP * RULES.GROUND_LIFT
	rotation = Vector3(0.0, atan2(-aim.x, -aim.z), 0.0)
	reset_physics_interpolation()
	_lead_material.albedo_color.a = 0.0
	set_progress(0.0, false)
	visible = true

## 0..1 through the windup; `cue` is the last moment before the strike.
func set_progress(progress: float, cue: bool) -> void:
	var t := RULES.TUNING
	_fill.albedo_color = Color(t.danger_color, 0.75 if cue else lerpf(0.22, 0.5, clampf(progress, 0.0, 1.0)))
	_edge.albedo_color = t.strike_color if cue else t.danger_color

## The sweep itself, 0..1, from the +half_angle side to the other (`mirrored` sweeps back).
func strike(progress: float, mirrored: bool) -> void:
	var t := RULES.TUNING
	var p := clampf(progress, 0.0, 1.0)
	_fill.albedo_color = Color(t.danger_color, 0.62 * (1.0 - p * 0.6))
	_edge.albedo_color = t.strike_color
	var side := -1.0 if mirrored else 1.0
	_lead.rotation.y = lerpf(half_angle - 0.11, -half_angle + 0.11, p) * side
	_lead_material.albedo_color.a = 0.95 * (1.0 - p * 0.5)

func clear() -> void:
	visible = false

## `feet` is the target's position on the floor it stands on.
func contains(feet: Vector3) -> bool:
	if not visible:
		return false
	var offset := feet - global_position
	var height := offset.y + RULES.GROUND_LIFT
	if height > RULES.TUNING.arc_jump_height or height < -1.0:
		return false
	offset.y = 0.0
	var d := offset.length()
	if d < inner or d > outer:
		return false
	return absf(offset.rotated(Vector3.UP, -rotation.y).signed_angle_to(Vector3.FORWARD, Vector3.UP)) <= half_angle

## `contains` with cover: a wall between the attacker and the target stops the sweep.
func can_strike(feet: Vector3) -> bool:
	if not contains(feet):
		return false
	var start := global_position + Vector3.UP
	var end := Vector3(feet.x, start.y, feet.z)
	var ray := PhysicsRayQueryParameters3D.create(start, end, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
