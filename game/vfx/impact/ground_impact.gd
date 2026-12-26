extends Node3D
## Ground feedback for player-confirmed Heavy and Slam attacks. Each slot is a
## prebuilt mesh reused in round-robin order, so dense hits have a fixed budget.

const POOL_CAPACITY: int = 6
const HEAVY_PARTICLES: Array[int] = [4, 6, 8]
const SLAM_PARTICLES: Array[int] = [6, 9, 12]
const SLAM_CRACKS: Array[int] = [3, 4, 5]
const DURATION: float = 0.29
const CRACK_DURATION: float = 0.19
const DUST: Color = Color(0.61, 0.53, 0.46)
const STONE: Color = Color(0.42, 0.35, 0.31)
const CRACK: Color = Color(0.18, 0.12, 0.10)
const GROUND_MASK: int = 1

class Burst:
	var display: MeshInstance3D
	var geometry: ImmediateMesh
	var age: float
	var direction: Vector3
	var particle_count: int
	var crack_count: int

var _player: Node3D
var _motor: AshPlayerMotor
var _pool: Array[Burst] = []
var _next: int
var _material: StandardMaterial3D = StandardMaterial3D.new()

func _ready() -> void:
	_player = get_parent() as Node3D
	_motor = _player.get_node("Motor") as AshPlayerMotor
	top_level = true
	global_transform = Transform3D.IDENTITY
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.vertex_color_use_as_albedo = true
	for i: int in POOL_CAPACITY:
		var burst: Burst = Burst.new()
		burst.geometry = ImmediateMesh.new()
		burst.display = MeshInstance3D.new()
		burst.display.mesh = burst.geometry
		burst.display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		burst.display.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		burst.display.custom_aabb = AABB(Vector3(-3.0, -0.1, -3.0), Vector3(6.0, 1.0, 6.0))
		burst.display.hide()
		add_child(burst.display)
		_pool.append(burst)
	_player.connect("melee_hits_confirmed", _on_melee_hits)
	_player.connect("aerial_event", _on_aerial_event)
	_player.connect("died", _clear)
	set_process(false)

func _on_melee_hits(action: CombatAction, events: Array[Dictionary]) -> void:
	if action == null or events.is_empty() or action.tags.has(&"slam") or action.dive_pitch_degrees > 0.0:
		return
	# Earlier movesets identify Heavy via style while newer weapon actions carry a tag.
	var event: Dictionary = events[0]
	var style: String = String(event.get("style_event", ""))
	if not action.tags.has(&"heavy") and not style.contains("heavy"):
		return
	var strike: Vector3 = event.get("latched_direction", _motor.facing)
	strike.y = 0.0
	strike = strike.normalized() if not strike.is_zero_approx() else Vector3.FORWARD
	for contact: Dictionary in events:
		var target: Node3D = _player.call(&"_find_candidate", int(contact.get("receiver_id", 0))) as Node3D
		var position_at_hit: Vector3 = target.global_position if is_instance_valid(target) else _motor.global_position + strike
		var floor_hit: Vector3 = _floor_at(position_at_hit)
		if floor_hit.is_finite():
			_begin_burst(floor_hit, strike, false)
			return

func _on_aerial_event(event: StringName, details: Dictionary) -> void:
	if event != &"slam_land" or int(details.get("hits", 0)) <= 0:
		return
	var landing: Vector3 = details.get("position", Vector3.INF)
	var floor_hit: Vector3 = _floor_at(landing)
	if floor_hit.is_finite():
		_begin_burst(floor_hit, Vector3.FORWARD, true)

func _floor_at(point: Vector3) -> Vector3:
	if not point.is_finite():
		return Vector3.INF
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * 0.22, point - Vector3.UP * 1.45, GROUND_MASK, [_motor.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.85:
		return Vector3.INF
	return (hit["position"] as Vector3) + Vector3.UP * 0.026

func _begin_burst(at: Vector3, direction: Vector3, slam: bool) -> void:
	var burst: Burst = _pool[_next]
	_next = (_next + 1) % POOL_CAPACITY
	var quality: int = GameSettings.effects_level()
	burst.direction = direction
	burst.particle_count = SLAM_PARTICLES[quality] if slam else HEAVY_PARTICLES[quality]
	burst.crack_count = SLAM_CRACKS[quality] if slam else 0
	burst.geometry.clear_surfaces()
	burst.display.global_position = at
	# Start full-sized on the next render frame even if impact occurs inside hitstop.
	burst.age = -1.0
	burst.display.show()
	set_process(true)

func _clear() -> void:
	for burst: Burst in _pool:
		burst.display.hide()
		burst.geometry.clear_surfaces()
	set_process(false)

func _process(delta: float) -> void:
	if get_tree().paused:
		_clear()
		return
	var active: bool = false
	for burst: Burst in _pool:
		if not burst.display.visible:
			continue
		burst.age = 0.0 if burst.age < 0.0 else burst.age + delta / maxf(Engine.time_scale, 0.001)
		burst.geometry.clear_surfaces()
		if burst.age >= DURATION:
			burst.display.hide()
			continue
		active = true
		_draw(burst)
	if not active:
		set_process(false)

func _draw(burst: Burst) -> void:
	var radial: bool = burst.crack_count > 0
	var t: float = burst.age / DURATION
	var travel: float = 1.0 - pow(1.0 - t, 2.0)
	var fade: float = 1.0 - smoothstep(0.08, 1.0, t)
	var geo: ImmediateMesh = burst.geometry
	geo.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material)
	for i: int in burst.particle_count:
		var fraction: float = float(i) / float(burst.particle_count)
		var angle: float = fraction * TAU if radial else lerpf(-0.78, 0.78, float(i) / float(burst.particle_count - 1))
		var axis: Vector3 = burst.direction.rotated(Vector3.UP, angle)
		var side: Vector3 = axis.cross(Vector3.UP)
		var spread: float = (0.40 + 1.32 * travel) if radial else (0.22 + 1.13 * travel)
		var offset: Vector3 = axis * spread * (0.78 + 0.11 * float(i % 3))
		var stone: bool = i % 3 == 0
		if stone:
			var hop: float = sin(t * PI) * (0.16 if radial else 0.24)
			var tip: Vector3 = offset + Vector3.UP * (0.038 + hop)
			_triangle(geo, tip + axis * 0.13, tip + side * 0.075, tip - axis * 0.085 - side * 0.06, Color(STONE, fade))
		else:
			var puff: Vector3 = offset + Vector3.UP * (0.06 + travel * 0.07)
			var width: float = 0.15 + travel * 0.23
			_dust(geo, puff, axis, side, width, fade)
	if radial and burst.age < CRACK_DURATION:
		var ink: Color = Color(CRACK, 0.86 * (1.0 - smoothstep(0.035, CRACK_DURATION, burst.age)))
		for i: int in burst.crack_count:
			var axis: Vector3 = burst.direction.rotated(Vector3.UP, float(i) * TAU / float(burst.crack_count) + 0.24)
			var side: Vector3 = axis.cross(Vector3.UP)
			var root_point: Vector3 = axis * 0.13
			var bend: Vector3 = axis * 0.63 + side * (0.12 if i % 2 == 0 else -0.12)
			var end: Vector3 = axis * (0.92 + 0.16 * float(i % 3))
			_triangle(geo, root_point - side * 0.018, root_point + side * 0.018, bend, ink)
			_triangle(geo, bend + side * 0.024, bend - side * 0.024, end, ink)
	geo.surface_end()

func _dust(geo: ImmediateMesh, at: Vector3, axis: Vector3, side: Vector3, width: float, fade: float) -> void:
	var ink: Color = Color(DUST, fade * 0.42)
	var rim: Color = Color(DUST, 0.0)
	var crown: Vector3 = at + Vector3.UP * width * 0.30
	var front: Vector3 = at + axis * width
	var back: Vector3 = at - axis * width * 0.68
	var left: Vector3 = at + side * width * 0.76 + Vector3.UP * width * 0.18
	var right: Vector3 = at - side * width * 0.85
	_dust_wedge(geo, crown, front, left, ink, rim)
	_dust_wedge(geo, crown, left, back, ink, rim)
	_dust_wedge(geo, crown, back, right, ink, rim)
	_dust_wedge(geo, crown, right, front, ink, rim)

func _dust_wedge(geo: ImmediateMesh, crown: Vector3, a: Vector3, b: Vector3, ink: Color, rim: Color) -> void:
	_vertex(geo, crown, ink)
	_vertex(geo, a, rim)
	_vertex(geo, b, rim)

func _triangle(geo: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	_vertex(geo, a, ink)
	_vertex(geo, b, ink)
	_vertex(geo, c, ink)

func _vertex(geo: ImmediateMesh, at: Vector3, ink: Color) -> void:
	geo.surface_set_color(ink)
	geo.surface_add_vertex(at)
