class_name AshHungShot
extends Node3D
## A projectile that can hang in stopped time. Hanging, it is harmless and keeps its direction and remaining life; it
## blinks for `flash_ticks` and flies on, never re-aimed. In flight it follows ash_bolt.gd's hit contract (guard, Perfect
## Guard and the Deflect arm, dodge and Issen i-frames), with a swept test so a fast shot cannot step over the player.
## Pooled: build once through AshHungShotPool, then `fire`.

signal resolved(shot: AshHungShot, result: String)

const RULES := preload("res://game/campaign/garden/rules/garden_rules.gd")
const HEIGHT := 1.1
const PLAYER_HEIGHT := 1.8

enum State { IDLE, FLYING, HUNG, FLASH }

var state: State = State.IDLE
var velocity := Vector3.ZERO
## Ticks of flight left; does not run down while hung.
var life := 0.0
var damage := 12.0
var volley := 0
var last_result := ""
var _timer := 0.0
var _timed := false
var _spent := false
var _player: Node
var _owner: Node3D
var _owner_id := 0
var _passed: Array[int] = []
var _visual: Node3D
var _lane: MeshInstance3D
var _lane_material: StandardMaterial3D
var _shadow_material: StandardMaterial3D
var _glow: MeshInstance3D
var _glow_material: StandardMaterial3D

func _init() -> void:
	top_level = true

func _ready() -> void:
	var t := RULES.TUNING
	_visual = Node3D.new()
	add_child(_visual)
	var arrow := AshArrowVisual.model_node()
	arrow.scale = Vector3.ONE * (1.25 / AshArrowVisual.SHAFT_LENGTH) # readable from the game camera
	_visual.add_child(arrow)
	_glow_material = RULES.flat_material(t.strike_color, 3)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.09, 0.09, 1.3)
	_glow = RULES.flat_mesh(bar, _glow_material)
	_visual.add_child(_glow)
	# The line on the floor is where it will fly: the arrow itself hangs a metre above it.
	_lane_material = RULES.flat_material(Color(t.danger_color, 0.4))
	_lane = RULES.flat_mesh(RULES.sector_mesh(0.0, 1.0, -0.0001, 0.0001, 1), _lane_material)
	var strip := QuadMesh.new()
	strip.size = Vector2(0.14, 1.0)
	strip.orientation = PlaneMesh.FACE_Y
	_lane.mesh = strip
	add_child(_lane)
	_shadow_material = RULES.flat_material(Color(0.02, 0.02, 0.03, 0.55), -1)
	var dot := CylinderMesh.new()
	dot.top_radius = 0.18
	dot.bottom_radius = 0.18
	dot.height = 0.005
	add_child(RULES.flat_mesh(dot, _shadow_material, -HEIGHT + 0.02))
	_retire()

## `from` is the muzzle on the floor plane (its y is the floor). `life_seconds` is the flight time left.
func fire(from: Vector3, dir: Vector3, speed: float, p_damage: float, life_seconds: float, p_volley: int, caster: Node3D, player: Node) -> void:
	dir.y = 0.0
	velocity = dir.normalized() * speed
	damage = p_damage
	life = life_seconds * 60.0
	volley = p_volley
	_owner = caster
	_owner_id = int(caster.get("stable_id")) if is_instance_valid(caster) else 0
	_player = player
	_spent = false
	_timed = false
	_passed.clear()
	last_result = ""
	state = State.FLYING
	visible = true
	set_physics_process(true)
	global_position = from + Vector3.UP * HEIGHT
	_visual.basis = Basis.looking_at(velocity.normalized(), Vector3.UP)
	reset_physics_interpolation()
	_show_hung(false)

func is_active() -> bool:
	return state != State.IDLE

func is_hung() -> bool:
	return state == State.HUNG or state == State.FLASH

## Freeze where it is until `release`.
func hold() -> void:
	if state == State.IDLE:
		return
	state = State.HUNG
	_timed = false
	_show_hung(true)

## Freeze for `ticks` in total; the last `flash_ticks` of them blink.
func hang(ticks: float) -> void:
	hold()
	_timed = true
	_timer = maxf(ticks - RULES.TUNING.flash_ticks, 0.0)

## Start the warning blink, then fly on.
func release(flash := -1.0) -> void:
	if state != State.HUNG:
		return
	state = State.FLASH
	_timer = RULES.TUNING.flash_ticks if flash < 0.0 else flash

func clear() -> void:
	_retire()

func _retire() -> void:
	state = State.IDLE
	velocity = Vector3.ZERO
	visible = false
	_owner = null
	_player = null
	set_physics_process(false)

func _show_hung(hung: bool) -> void:
	_glow.visible = hung
	_lane.visible = hung
	if not hung:
		return
	_glow_material.albedo_color = Color(RULES.TUNING.strike_color, 0.45)
	_lane_material.albedo_color = Color(RULES.TUNING.danger_color, 0.4)
	var dir := velocity.normalized()
	var length := minf(RULES.TUNING.lane_length, velocity.length() * life / 60.0)
	_lane.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(1.0, 1.0, length)), \
		global_position + dir * length * 0.5 + Vector3.DOWN * (HEIGHT - RULES.GROUND_LIFT))
	_lane.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	var tick := RULES.ticks(delta)
	match state:
		State.HUNG:
			if _timed:
				_timer -= tick
				if _timer <= 0.0001:
					release(RULES.TUNING.flash_ticks + _timer)
		State.FLASH:
			_timer -= tick
			var on := fmod(_timer, RULES.TUNING.blink_ticks * 2.0) < RULES.TUNING.blink_ticks
			_glow_material.albedo_color = Color(RULES.TUNING.danger_color if on else RULES.TUNING.strike_color, 0.9)
			_lane_material.albedo_color.a = 0.85 if on else 0.4
			if _timer <= 0.0001:
				state = State.FLYING
				_show_hung(false)
		State.FLYING:
			_fly(delta)

func _fly(delta: float) -> void:
	var from := global_position
	var to := from + velocity * delta
	var cover := PhysicsRayQueryParameters3D.create(from, to, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(cover)
	if not wall.is_empty():
		to = wall["position"]
	# A field rim in the way stops the shot exactly on it, however far this step would have carried it.
	var stopper: Node = null
	var best := INF
	for field: Node in get_tree().get_nodes_in_group(AshStillField.FIELD_GROUP):
		if _passed.has(field.get_instance_id()):
			continue
		var at: float = (field as AshStillField).rim_crossing(from, to)
		if at >= 0.0 and at < best:
			best = at
			stopper = field
	if stopper != null:
		to = from.lerp(to, best)
	global_position = to
	life -= RULES.ticks(delta) * (best if stopper != null else 1.0)
	if _hit_player(from, to):
		return
	if stopper != null:
		_passed.append(stopper.get_instance_id())
		hold()
		(stopper as AshStillField).adopt(self)
	elif not wall.is_empty():
		last_result = "cover"
		_retire()
	elif life <= 0.0001:
		_retire()

func _live_owner() -> AshTargetCandidate:
	if not is_instance_valid(_player) or not is_instance_valid(_owner) or not _owner is AshTargetCandidate:
		return null
	var caster := _owner as AshTargetCandidate
	if caster.stable_id != _owner_id or caster.is_queued_for_deletion() or not caster.is_targetable():
		return null
	var receiver := caster.get_node_or_null("HitReceiver") as HitReceiver
	if receiver == null or receiver.receiver_id != _owner_id or not receiver.is_alive():
		return null
	if _player.has_method("is_current_deflect_owner") and not _player.call("is_current_deflect_owner", caster, _owner_id):
		return null
	return caster

## True when the shot is gone.
func _hit_player(from: Vector3, to: Vector3) -> bool:
	if _spent or not is_instance_valid(_player) or not _player.has_method("receive_enemy_attack"):
		return false
	var motor := _player.get("motor") as Node3D
	if motor == null:
		return false
	var at := motor.global_position
	var near := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), Vector2(from.x, from.z), Vector2(to.x, to.z))
	var dy := from.y - at.y
	if near.distance_to(Vector2(at.x, at.z)) > RULES.TUNING.hit_radius or dy < -0.2 or dy > PLAYER_HEIGHT:
		return false
	# Explicit null means the owner is gone; the shot can still hit or be guarded normally.
	var attack := {"damage": damage, "attacker_position": Vector3(near.x, from.y, near.y) - velocity.normalized() * 0.5,
		"attacker_id": _owner_id, "attacker": _live_owner(), "attack": "hung_shot", "projectile": true}
	last_result = String(_player.receive_enemy_attack(attack))
	if last_result == "dodge" or last_result == "invulnerable" or last_result == "ignored":
		_spent = true # slips through i-frames
		resolved.emit(self, last_result)
		return false
	var caster := _live_owner()
	if last_result == "perfect_guard" and caster != null and caster.has_method("stagger"):
		caster.call("stagger", float(caster.get("tuning").perfect_guard_stagger))
	var result := last_result
	_retire()
	resolved.emit(self, result)
	return true
