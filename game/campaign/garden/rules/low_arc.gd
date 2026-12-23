class_name AshGardenLowArc
extends Node3D
## One sweep. The node sits on the floor at the attacker, its -Z along the swing's middle; origin and facing are fixed
## when it appears, so the drawn fan is the fan that hits. Strikes once, on the tick the warning runs out.
## Steps itself; an owner with hitstop or a slow sets `auto_step = false` and calls step() with its own delta.

signal struck(outcome: String)

enum Phase { WARN, SPENT, DONE }

## Feet this far under the sweep's floor are on another level and are not reached.
const DROP_M := 1.0
## The sweep is stopped by static geometry that crosses this height between its centre and Kane.
const SIGHT_HEIGHT_M := 0.6
const WORLD_MASK := 1
const SIGHT_RETRIES := 4

var def: AshGardenLowArcDef
var auto_step := true
var phase := Phase.WARN
var age_ticks := 0.0
var warn_ticks := 0.0
var facing := Vector3.FORWARD
## "", then "hit", "guard", "perfect_guard", "dodge", "invulnerable", "ignored", "jump" or "miss".
var outcome := ""
var _player: Node
var _attacker: Variant
var _attacker_id := 0
var _fill: MeshInstance3D
var _outline: MeshInstance3D

## `warn_override` >= 0 replaces the Resource's warning (the returning sweep warns 30 ticks).
static func spawn(parent: Node, p_def: AshGardenLowArcDef, ground: Vector3, dir: Vector3, player: Node,
		attacker: Node = null, warn_override := -1.0) -> AshGardenLowArc:
	var arc := AshGardenLowArc.new()
	arc.name = "LowArc"
	arc.def = p_def
	arc.facing = AshGardenShape.flat_dir(dir)
	arc.warn_ticks = warn_override if warn_override >= 0.0 else p_def.warn_ticks
	arc._player = player
	arc._attacker = attacker
	arc._attacker_id = int(attacker.get("stable_id")) if attacker != null and attacker.get("stable_id") != null else 0
	parent.add_child(arc)
	arc.global_position = ground
	arc.rotation.y = AshGardenShape.yaw_of(arc.facing)
	arc.reset_physics_interpolation()
	return arc

func _ready() -> void:
	var look := AshGardenShape.LOOK
	var half := def.angle_degrees * 0.5
	_fill = AshGardenShape.instance(AshGardenShape.band_mesh(def.inner_radius_m, def.outer_radius_m, -half, half),
		AshGardenShape.material(Color(look.damage, look.warn_fill_alpha_from), 1), 0.03)
	_fill.name = "Fill"
	add_child(_fill)
	_outline = AshGardenShape.instance(AshGardenShape.sector_outline_mesh(def.inner_radius_m, def.outer_radius_m, half, look.outline_width_m),
		AshGardenShape.material(look.damage, 2), 0.035)
	_outline.name = "Outline"
	add_child(_outline)
	var rim := AshGardenShape.instance(AshGardenShape.sector_outline_mesh(def.inner_radius_m, def.outer_radius_m, half, look.hazard_rim_width_m),
		AshGardenShape.material(look.hazard_rim, 5), 0.04)
	rim.name = "Rim"
	add_child(rim)

func contains(point: Vector3) -> bool:
	return AshGardenShape.sector_contains(point, global_position, facing, def.inner_radius_m, def.outer_radius_m, def.angle_degrees * 0.5)

func seconds_to_strike() -> float:
	return maxf(warn_ticks - age_ticks, 0.0) / AshGardenClock.PER_SECOND if phase == Phase.WARN else -1.0

## Interrupted before or after the strike: nothing more can hit.
func cancel() -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	hide()
	queue_free()

func _physics_process(delta: float) -> void:
	if auto_step:
		step(delta)

func step(delta: float) -> void:
	if phase == Phase.DONE:
		return
	age_ticks += AshGardenClock.ticks(delta)
	if phase == Phase.WARN:
		if AshGardenClock.reached(age_ticks, warn_ticks):
			_strike()
		else:
			var look := AshGardenShape.LOOK
			_set_fill(lerpf(look.warn_fill_alpha_from, look.warn_fill_alpha_to, age_ticks / maxf(warn_ticks, 1.0)))
	elif AshGardenClock.reached(age_ticks, warn_ticks + def.linger_ticks):
		cancel()
	else:
		var fade := 1.0 - (age_ticks - warn_ticks) / maxf(def.linger_ticks, 1.0)
		_set_fill(AshGardenShape.LOOK.strike_fill_alpha * clampf(fade, 0.0, 1.0))

func _set_fill(alpha: float) -> void:
	var mat := _fill.material_override as StandardMaterial3D
	mat.albedo_color.a = alpha

func _strike() -> void:
	phase = Phase.SPENT
	_set_fill(AshGardenShape.LOOK.strike_fill_alpha)
	outcome = "miss"
	var motor := AshGardenTarget.motor_of(_player)
	if motor != null and contains(motor.global_position) and _reaches(motor):
		if AshGardenTarget.feet_height(motor, global_position.y) >= def.clear_height_m:
			outcome = "jump"
		else:
			outcome = AshGardenTarget.strike(_player, def.damage, global_position, _attacker, _attacker_id, def.attack_tag)
	struck.emit(outcome)

## Not a level below, and not behind a wall or a prop. Bodies that move (Kane, enemies) block nothing.
func _reaches(motor: Node3D) -> bool:
	if AshGardenTarget.feet_height(motor, global_position.y) <= -DROP_M:
		return false
	var from := global_position + Vector3.UP * SIGHT_HEIGHT_M
	var to := Vector3(motor.global_position.x, from.y, motor.global_position.z)
	var passed: Array[RID] = []
	for attempt in SIGHT_RETRIES:
		var ray := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, passed)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			break
		if hit.collider is StaticBody3D:
			return false
		passed.append(hit.rid)
	return true
