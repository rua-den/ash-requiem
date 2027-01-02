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
## An owner's extra bite on top of the Resource's damage.
var damage_scale := 1.0
var state := State.FLYING
## Set once, when the arrow is made. Nothing writes it again.
var direction := Vector3.FORWARD
var travelled_m := 0.0
## Ticks left hanging; INF until someone calls release_after().
var hold_left := 0.0
## "", then "hit", "guard", "perfect_guard", "expired", "wall", "snuffed" or "cleared".
var outcome := ""
## Set when dodge i-frames let it through: it flies on and never hits again.
var slipped := false:
	set(value):
		slipped = value
		if _wake != null:
			_present()
var _body: Node3D
var _body_mesh: MeshInstance3D
var _head: MeshInstance3D
var _nock: MeshInstance3D
var _wake: MeshInstance3D
static var _quiet: Material
static var _warm: Material
static var _ivory: Material
static var _barb: ArrayMesh
static var _fletch: ArrayMesh
static var _streak: ArrayMesh
var _player: Node
var _attacker: Variant
var _attacker_id := 0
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
	# Targetless narrative arrows are a shared prop in Garden III and Morthis V.
	# Preserve their original art, including the round red tip; they have no hit receiver.
	if not is_instance_valid(_player):
		var model := AshArrowVisual.model_node()
		model.scale = Vector3(3.5, 3.5, 1.5)
		add_child(model)
		var head := SphereMesh.new()
		head.radius = 0.11
		head.height = 0.22
		head.radial_segments = 8
		head.rings = 4
		var tip := AshGardenShape.instance(head, AshGardenShape.material(AshGardenShape.LOOK.damage, 3))
		tip.position = Vector3(0.0, 0.0, -0.62)
		add_child(tip)
		return
	# All arrows share immutable geometry/materials. Only local mesh poses change: the rule
	# still owns the origin, release tick, sweep and height. +Z trails the live sweep point.
	if _barb == null:
		_quiet = AshGardenShape.material(Color(0.73, 0.80, 0.9, 0.72), 2)
		_warm = AshGardenShape.material(AshGardenShape.LOOK.damage, 3)
		_ivory = AshGardenShape.material(AshGardenShape.LOOK.rim_bright, 4)
		_barb = _kite(0.24, 0.12, 0.48)
		_streak = _kite(0.14, 0.085, 1.38)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			for vertex: Vector3 in [Vector3(0, 0, -0.13), Vector3(side * 0.32, 0.11, 0.26),
					Vector3(side * 0.1, 0, 0.18), Vector3(0, 0, -0.13),
					Vector3(side * 0.1, 0, 0.18), Vector3(side * 0.22, -0.12, 0.22)]:
				st.add_vertex(vertex)
		_fletch = st.commit()
	_body = AshArrowVisual.model_node()
	_body_mesh = _body.get_node("Arrow")
	add_child(_body)
	_head = _part("Broadhead", _barb, _warm)
	_wake = _part("FlightWake", _streak, _ivory)
	_wake.position.z = 0.30
	_nock = _part("ReleaseNock", _fletch, _ivory)
	_present()

## A solid, four-faceted sliver, not a ground target or a billboard. Its point sits on the
## arrow's logical origin and its long taper lies behind, never ahead of the collision sweep.
static func _kite(width: float, height: float, length: float) -> ArrayMesh:
	var ring: Array[Vector3] = [Vector3(width, 0, length * 0.30), Vector3(0, height, length * 0.30),
		Vector3(-width, 0, length * 0.30), Vector3(0, -height, length * 0.30)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		for vertex: Vector3 in [Vector3.ZERO, ring[i], ring[(i+1)%4], ring[i], Vector3.BACK * length, ring[(i+1)%4]]:
			st.add_vertex(vertex)
	return st.commit()

func _part(label: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var part := AshGardenShape.instance(mesh, mat)
	part.name = label
	add_child(part)
	return part

func _present() -> void:
	if _wake == null:
		return  # narrative prop, unchanged throughout its flight and holds
	var threatening := is_instance_valid(_player) and not slipped
	var live := state == State.FLYING and threatening
	_body_mesh.material_override = null if live else _quiet
	_body.scale = Vector3(3.5, 3.5, 1.5) if live else Vector3(2.8, 2.8, 1.85)
	_body.position.z = 0.58 if live else 0.0
	_head.visible = live
	_wake.visible = live
	_nock.visible = threatening and is_blinking()
	if _nock.visible:
		# The split vanes draw together toward the nock once, then disappear at release.
		var t := clampf(hold_left / maxf(1.0, def.blink_ticks), 0.0, 1.0)
		_nock.scale = Vector3(lerpf(0.62, 1.35, t), 1.0, 1.0)
		_nock.position.z = lerpf(0.32, 0.75, t)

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
	_present()

## Fly on after `ticks` (default: the configured release interval).
func release_after(ticks := -1.0) -> void:
	if state != State.HELD:
		return
	hold_left = def.blink_ticks if ticks < 0.0 else ticks
	_present()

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
			_present()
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
	var result := AshGardenTarget.strike(_player, def.damage * damage_scale, motor.global_position - direction, _attacker, _attacker_id, "garden_arrow", true)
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
