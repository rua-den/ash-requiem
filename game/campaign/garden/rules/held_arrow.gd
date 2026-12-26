class_name AshGardenArrow
extends Node3D
## One arrow in flight or hanging. The node sits at arrow height with -Z along its heading. The hit test sweeps the
## whole step, and a step that reaches a still zone's rim is cut there, so no speed skips the rim.

signal resolved(outcome: String)

enum State { FLYING, HELD, GONE }

const GROUP := &"garden_arrows"
const WORLD_MASK := 1
const PLAYER_HEIGHT := 1.8

var def: AshGardenArrowDef
var auto_step := true
var state := State.FLYING
## Set once, when the arrow is made. Nothing writes it again.
var direction := Vector3.FORWARD
var travelled_m := 0.0
## Ticks left hanging; INF until someone calls release_after().
var hold_left := 0.0
## "", then "hit", "guard", "perfect_guard", "expired", "wall", "snuffed" or "cleared".
var outcome := ""
## Set when dodge i-frames let it through: it flies on and never hits again.
var slipped := false
var _player: Node
var _attacker: Variant
var _attacker_id := 0
var _lane: Node3D
var _lane_mat: StandardMaterial3D
var _tip_mat: StandardMaterial3D
var _steady_release_tell: bool = false

## `from` is the world position of the nock, at arrow height above the floor it flies over.
static func spawn(parent: Node, p_def: AshGardenArrowDef, from: Vector3, dir: Vector3, player: Node, attacker: Node = null) -> AshGardenArrow:
	var arrow := AshGardenArrow.new()
	arrow.name = "GardenArrow"
	arrow.def = p_def
	arrow.direction = AshGardenShape.flat_dir(dir)
	arrow._player = player
	arrow._attacker = attacker
	arrow._attacker_id = int(attacker.get("stable_id")) if attacker != null and attacker.get("stable_id") != null else 0
	parent.add_child(arrow)
	arrow.global_position = from
	arrow.rotation.y = AshGardenShape.yaw_of(arrow.direction)
	arrow.reset_physics_interpolation()
	return arrow

func _ready() -> void:
	add_to_group(GROUP)
	var look := AshGardenShape.LOOK
	_lane_mat = AshGardenShape.material(Color(look.damage, look.lane_alpha_live), 1)
	_lane = AshGardenShape.lane(def.range_m, def.hit_radius_m, _lane_mat)
	_lane.name = "Lane"
	_lane.position.y = 0.04 - def.height_m
	# The same red border and bright hairline as a sweep: the lane reads without colour, hanging or flying.
	AshGardenShape.add_lane_border(_lane, def.hit_radius_m, look.outline_width_m, AshGardenShape.material(look.damage, 2), "Edge", 0.003)
	AshGardenShape.add_lane_border(_lane, def.hit_radius_m, look.hazard_rim_width_m, AshGardenShape.material(look.hazard_rim, 5), "Rim", 0.006)
	add_child(_lane)
	# The stock arrow is hair-thin at the combat camera: thicken it and give it a red head.
	var model := AshArrowVisual.model_node()
	model.scale = Vector3(3.5, 3.5, 1.5)
	add_child(model)
	var head := SphereMesh.new()
	head.radius = 0.11
	head.height = 0.22
	head.radial_segments = 8
	head.rings = 4
	_tip_mat = AshGardenShape.material(look.damage, 3)
	var tip := AshGardenShape.instance(head, _tip_mat)
	tip.position = Vector3(0.0, 0.0, -0.62)
	add_child(tip)
	_refresh_look()

func is_held() -> bool:
	return state == State.HELD

func is_blinking() -> bool:
	return state == State.HELD and hold_left <= def.blink_ticks + AshGardenClock.EPSILON

func remaining_m() -> float:
	return maxf(def.range_m - travelled_m, 0.0)

## Hang where it is. `ticks` < 0 hangs until release_after().
func hold(ticks := -1.0) -> void:
	if state == State.GONE:
		return
	state = State.HELD
	hold_left = INF if ticks < 0.0 else ticks
	_steady_release_tell = false
	_refresh_look()

## Fly on after `ticks` (default: the full blink warning).
func release_after(ticks := -1.0, steady_tell: bool = false) -> void:
	if state != State.HELD:
		return
	hold_left = def.blink_ticks if ticks < 0.0 else ticks
	_steady_release_tell = steady_tell
	_refresh_look()

## Removed without harm (a Deflect, a gate, a reset).
func clear(reason := "cleared") -> void:
	_resolve(reason)

func _physics_process(delta: float) -> void:
	if auto_step:
		step(delta)

func step(delta: float) -> void:
	match state:
		State.HELD:
			hold_left -= AshGardenClock.ticks(delta)
			if hold_left <= AshGardenClock.EPSILON:
				state = State.FLYING
				hold_left = 0.0
			_refresh_look()
		State.FLYING:
			_fly(delta)

func _fly(delta: float) -> void:
	var from := global_position
	var distance := minf(def.speed_mps * delta, remaining_m())
	var to := from + direction * distance
	var wall := false
	var ray := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
	var blocked := get_world_3d().direct_space_state.intersect_ray(ray)
	if not blocked.is_empty():
		to = blocked.position
		wall = true
	var caught := false
	for zone: AshGardenStillZone in get_tree().get_nodes_in_group(AshGardenStillZone.GROUP):
		var t := zone.catch_projectile(self, from, to)
		if t >= 0.0:
			to = from.lerp(to, t)
			caught = true
			wall = false
			break
	travelled_m += from.distance_to(to)
	global_position = to
	if _hit_test(from, to) or state == State.GONE:
		return
	if caught:
		hold()
	elif wall:
		_resolve("wall")
	elif remaining_m() <= 0.0001:
		_resolve("expired")
	else:
		_refresh_look()

## True when the arrow ended on Kane.
func _hit_test(from: Vector3, to: Vector3) -> bool:
	var motor := AshGardenTarget.motor_of(_player)
	if slipped or motor == null:
		return false
	var dy := global_position.y - motor.global_position.y
	if dy < -0.2 or dy > PLAYER_HEIGHT:
		return false
	var feet := AshGardenShape.flat(motor.global_position)
	if AshGardenShape.distance_to_segment(feet, AshGardenShape.flat(from), AshGardenShape.flat(to)) > def.hit_radius_m:
		return false
	# Guard faces the side the arrow comes from, wherever the nock is by now.
	var result := AshGardenTarget.strike(_player, def.damage, motor.global_position - direction, _attacker, _attacker_id, "garden_arrow", true)
	if result == "dodge" or result == "invulnerable" or result == "ignored":
		slipped = true
		return false
	_resolve(result)
	return true

func _resolve(reason: String) -> void:
	if state == State.GONE:
		return
	state = State.GONE
	outcome = reason
	remove_from_group(GROUP)
	hide()
	resolved.emit(reason)
	queue_free()

## The quiet zone signals release on the arrowhead so its red lane stays readable.
func _refresh_look() -> void:
	if _lane == null:
		return
	var look := AshGardenShape.LOOK
	AshGardenShape.set_lane_length(_lane, remaining_m())
	var flash := not _steady_release_tell and is_blinking() and fmod(hold_left, def.blink_period_ticks) >= def.blink_period_ticks * 0.5
	var color := look.rim_bright if flash else look.damage
	_lane_mat.albedo_color = Color(color, look.lane_alpha if state == State.HELD else look.lane_alpha_live)
	var steady_warning: bool = _steady_release_tell and state == State.HELD
	_tip_mat.albedo_color = look.rim_bright if steady_warning else color
