extends Node3D
## One ring at a time. Read only the real motor position and committed action ID.
## Failures reset this attempt, not the chapter, HP, soul counter or boss receiver.
signal failed(reason: String)
signal hand_caught
signal rescued
signal window_closed
const RULES := preload("res://game/campaign/nerissa/logic/tide_rules.tres")
const Imprint := preload("res://game/campaign/nerissa/route/imprint_actor.gd")
enum Phase { WAITING, RING, RESETTING, HAND, EXPOSED, FINISHED }
var phase := Phase.WAITING
var side := 1
var attempts := 0
var passes := 0
var failures := 0
var elapsed := 0.0
var reach_ticks := 0.0
var start_distance := 0.0
var _origin := Vector3.ZERO
var _seed := 0
var _player: Node
var _companion: Node3D
var _rings: Dictionary[int,Node3D] = {}
var _double: Node3D
var _threshold: Node3D
var _action_serial := 0
var _prior := Vector2.ZERO

func setup(player: Node, companion: Node3D, origin: Vector3, seed_value: int) -> void:
	_player = player
	_companion = companion
	_origin = origin
	_seed = seed_value
	global_position = origin
	var antique := AshGardenShape.material(Color("#e5d6a8"),3)
	var dark := AshGardenShape.material(Color("#443a38"),2)
	for sign_x: int in [-1,1]:
		var ring := Node3D.new()
		add_child(ring)
		_rings[sign_x] = ring
		var gap_angle := 90.0 * sign_x
		var half := rad_to_deg(asin(RULES.gap_half_width / RULES.ring_radius))
		var from := gap_angle + half
		var to := gap_angle + 360 - half
		ring.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(RULES.ring_radius-0.18,RULES.ring_radius+0.21,from,to),dark,0.065))
		ring.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(RULES.ring_radius-0.075,RULES.ring_radius+0.065,from,to),antique,0.08))
		# Raised broken ends and taut cord are shapes, not an emissive-color choice.
		for angle: float in [from,to]:
			_beam(ring,AshGardenShape.point_on(RULES.ring_radius,angle)+Vector3.UP*0.28,Vector3(0.18,0.54,0.18),antique)
		_beam(ring,Vector3(sign_x*3.5,0.65,0),Vector3(2.7,0.075,0.075),antique)
		_beam(ring,Vector3(sign_x*2.18,0.64,0),Vector3(0.16,0.21,0.25),antique)
		ring.hide()
	_double = Imprint.new()
	_double.name = "TheSoldierWhoStayed"
	add_child(_double)
	(_double as Imprint).make(false)
	_double.position = Vector3(0,0,-0.8)
	_double.rotation.y = PI
	# A dry inlay and the standing soldier mark the approach before any loop is
	# active. A person can find the start without guessing an invisible trigger.
	_threshold = Node3D.new()
	_threshold.name = "DryFootprints"
	add_child(_threshold)
	for i in 7:
		var at := Vector3(0.16 if i % 2 == 0 else -0.16,0.035,6.0-i*0.95)
		_beam(_threshold,at,Vector3(0.22,0.055,0.49),antique)
	_threshold.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(0.63,0.76,0.0,360.0),antique,0.045))
	_double.show()

func _beam(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var view := AshGardenShape.instance(mesh,mat)
	parent.add_child(view)
	view.position = at

func begin() -> void:
	attempts += 1
	_threshold.hide()
	phase = Phase.RING
	elapsed = 0
	side = -1 if posmod(_seed + attempts - 1,2) == 0 else 1
	for s: int in _rings:
		_rings[s].visible = s == side
	_double.show()
	var p: Vector3 = _player.motor.global_position
	start_distance = Vector2(p.x-grip().x,p.z-grip().z).length()
	_prior = Vector2(p.x-_origin.x,p.z-_origin.z)
	_action_serial = _player.action_runner.instance_id
	_companion.offer_hand(_origin+Vector3(side*4.7,0,0),grip())

func grip() -> Vector3:
	return _origin + Vector3(side*RULES.ring_radius,0,0)

func mask_spot() -> Vector3:
	return _origin + Vector3(side*5.1,0,0.3)

func advance(delta: float) -> void:
	if phase in [Phase.WAITING,Phase.FINISHED]:
		return
	elapsed += AshGardenClock.ticks(delta)
	if phase == Phase.RESETTING:
		if elapsed >= RULES.wrong_reset_ticks:
			_rewind_feet()
			begin()
		return
	if phase == Phase.HAND:
		# A short collision-safe draw only AFTER a genuine crossing, never on U or
		# expiry. It does not change HP, lock input, settle the chapter or teleport.
		var motor: CharacterBody3D = _player.motor
		motor.move_and_collide(Vector3(side,0,0)*minf(delta*3.4,0.08))
		if elapsed >= 13.0:
			_companion.walk_again()
			phase = Phase.EXPOSED
			elapsed = 0
			rescued.emit()
		return
	if phase == Phase.EXPOSED:
		if elapsed >= RULES.punish_ticks:
			window_closed.emit()
			if phase == Phase.FINISHED:
				return
			_rewind_feet()
			begin()
		return
	var feet: Node3D = _player.motor
	var offset := feet.global_position-_origin
	var flat := Vector2(offset.x,offset.z)
	var runner: ActionRunner = _player.action_runner
	if runner.current_action != null and runner.instance_id != _action_serial:
		_action_serial = runner.instance_id
		if not runner.current_action.hit_windows.is_empty() and flat.distance_to(Vector2(0,-0.8)) < 1.85:
			_miss("reflection")
			return
	if flat.length() >= RULES.ring_radius:
		# Sweep the segment across the actual boundary. A dash along the sealed edge
		# cannot win by finishing nearer the far grip on the other side of the ring.
		var hit := _crossing(_prior,flat)
		if hit.x * side > 0 and absf(hit.y) <= RULES.gap_half_width and offset.y < 1.7:
			reach_ticks = elapsed
			passes += 1
			phase = Phase.HAND
			elapsed = 0
			_clear_look()
			_companion.catch_hand(feet)
			hand_caught.emit()
		else:
			_miss("closed_edge")
		return
	_prior = flat
	if elapsed >= RULES.mirror_ticks:
		_miss("waited")

func _crossing(previous: Vector2, here: Vector2) -> Vector2:
	var d := here - previous
	var a := d.length_squared()
	if a < 0.00001:
		return here
	var b := 2.0*previous.dot(d)
	var c := previous.length_squared()-RULES.ring_radius*RULES.ring_radius
	var t := (-b + sqrt(maxf(0,b*b-4*a*c))) / (2*a)
	return previous + d * clampf(t,0,1)

func _miss(reason: String) -> void:
	failures += 1
	phase = Phase.RESETTING
	elapsed = 0
	_clear_look()
	failed.emit(reason)

func _rewind_feet() -> void:
	var motor: CharacterBody3D = _player.motor
	motor.global_position = _origin+Vector3.UP*(AshPlayerAerial.STAND_HEIGHT+0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	# Don't reset combat, HP, style, actor ID or the persistent region state here.

func _clear_look() -> void:
	for s: int in _rings:
		_rings[s].hide()
	_double.hide()

func stop() -> void:
	phase = Phase.FINISHED
	_clear_look()
	_companion.walk_again()
