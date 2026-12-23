class_name AshStillField
extends Node3D
## A 5 m circle of stopped time: warning rim, active, cracking. Shots that cross the rim while it is active hang on it
## (AshHungShot and the Ash Caster's bolt); ordinary enemies inside move at half speed through EnemyStatus. It never
## touches the player: only nodes that carry an EnemyStatus are slowed, and only enemy projectiles are held.
## One field, one rule: map 4 and the boss use this file.

const RULES := preload("res://game/campaign/garden/rules/garden_rules.gd")
const FIELD_GROUP := &"garden_still_field"
const SLOW_SOURCE := &"garden_still_field"
## Nodes with this meta (bosses) are never slowed.
const EXEMPT_META := &"garden_boss"
const HELD_META := &"garden_held"

signal ended

enum State { OFF, WARN, ACTIVE, CRACK }

var state: State = State.OFF
var radius := 5.0
## Combat ticks since `arm`.
var age := 0.0
## Where enemies and their bolts live. Defaults to the parent.
var actors_root: Node
var _gap_dir := Vector3.BACK
var _shots: Array[AshHungShot] = []
var _bolts: Array[AshCasterBolt] = []
var _slowed: Array[EnemyStatus] = []
var _rim: Node3D
var _cracks: Node3D
var _outline: StandardMaterial3D
var _inner: StandardMaterial3D
var _wash: StandardMaterial3D
var _gold: StandardMaterial3D

func _init() -> void:
	top_level = true
	visible = false
	process_physics_priority = -10 # caster bolts are stopped before they move
	add_to_group(RULES.GROUP)
	add_to_group(FIELD_GROUP)

func _ready() -> void:
	var t := RULES.TUNING
	radius = t.field_radius
	var gap := deg_to_rad(t.gap_half_degrees)
	_outline = RULES.flat_material(t.rim_color, 2)
	_inner = RULES.flat_material(t.rim_inner_color, 3)
	_wash = RULES.flat_material(Color(t.rim_inner_color, 0.07))
	_gold = RULES.flat_material(t.gap_color, 4)
	_rim = Node3D.new()
	add_child(_rim)
	_rim.add_child(RULES.flat_mesh(RULES.sector_mesh(0.0, radius - 0.16, -PI, PI, 72), _wash))
	_rim.add_child(RULES.flat_mesh(RULES.sector_mesh(radius, radius + 0.09, gap, TAU - gap, 90), _outline, 0.012))
	_rim.add_child(RULES.flat_mesh(RULES.sector_mesh(radius - 0.16, radius, gap, TAU - gap, 90), _inner, 0.01))
	# The exit: a gold threshold across the break, with its two posts.
	_rim.add_child(RULES.flat_mesh(RULES.sector_mesh(radius - 0.3, radius + 0.3, -gap, gap, 12), _gold, 0.02))
	_cracks = Node3D.new()
	add_child(_cracks)
	for i: int in 14:
		var a := gap + (TAU - gap * 2.0) * (float(i) + 0.5) / 14.0
		var shard := RULES.flat_mesh(RULES.sector_mesh(radius - 0.55 - 0.25 * float(i % 3), radius + 0.45, a - 0.012, a + 0.012, 1), _inner, 0.02)
		shard.rotation.y = 0.05 if i % 2 == 0 else -0.05
		_cracks.add_child(shard)
	set_physics_process(false)

## `ground` is the centre on the floor; `gap_toward` the direction of the gold exit.
func arm(ground: Vector3, gap_toward: Vector3) -> void:
	clear()
	_gap_dir = Vector3(gap_toward.x, 0.0, gap_toward.z).normalized()
	global_position = ground + Vector3.UP * RULES.GROUND_LIFT
	rotation = Vector3(0.0, atan2(-_gap_dir.x, -_gap_dir.z), 0.0)
	reset_physics_interpolation()
	if actors_root == null:
		actors_root = get_parent()
	age = 0.0
	state = State.WARN
	visible = true
	_cracks.visible = false
	set_physics_process(true)
	_paint()

func clear() -> void:
	for shot: AshHungShot in _shots:
		if is_instance_valid(shot) and shot.state == AshHungShot.State.HUNG:
			shot.clear()
	for bolt in _bolts:
		if is_instance_valid(bolt):
			bolt.queue_free()
	_shots.clear()
	_bolts.clear()
	_release_slowed()
	state = State.OFF
	age = 0.0
	visible = false
	set_physics_process(false)

## Is `point` in the gold exit sector?
func in_gap(point: Vector3) -> bool:
	var offset := point - global_position
	offset.y = 0.0
	return state != State.OFF and offset.length_squared() > 0.000001 and offset.angle_to(_gap_dir) <= deg_to_rad(RULES.TUNING.gap_half_degrees)

func contains(point: Vector3) -> bool:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length() <= radius

## Fraction 0..1 along `from`->`to` where the segment first meets the rim, or -1. Only an active field stops anything.
func rim_crossing(from: Vector3, to: Vector3) -> float:
	if state != State.ACTIVE:
		return -1.0
	var p := Vector2(from.x - global_position.x, from.z - global_position.z)
	var d := Vector2(to.x - from.x, to.z - from.z)
	var a := d.length_squared()
	if a < 0.000001:
		return -1.0
	var b := p.dot(d)
	var disc := b * b - a * (p.length_squared() - radius * radius)
	if disc < 0.0:
		return -1.0
	var root := sqrt(disc)
	for t: float in [(-b - root) / a, (-b + root) / a]:
		if t >= 0.0 and t <= 1.0:
			return t
	return -1.0

## A shot that stopped on this rim; it is released when the field cracks.
func adopt(shot: AshHungShot) -> void:
	_shots.append(shot)

func held_count() -> int:
	return _shots.size() + _bolts.size()

func _physics_process(delta: float) -> void:
	var t := RULES.TUNING
	age += RULES.ticks(delta)
	var crack_at := t.warn_ticks + t.active_ticks
	var was := state
	if age >= crack_at + t.crack_ticks - 0.0001:
		_finish()
		return
	if age >= crack_at - 0.0001:
		state = State.CRACK
		if was != State.CRACK:
			for shot: AshHungShot in _shots:
				if is_instance_valid(shot):
					shot.release(t.crack_ticks)
	elif age >= t.warn_ticks - 0.0001:
		state = State.ACTIVE
		_hold_bolts(delta)
	if state != State.WARN:
		_slow_enemies()
	_paint()

func _paint() -> void:
	var t := RULES.TUNING
	match state:
		State.WARN:
			var p := clampf(age / t.warn_ticks, 0.0, 1.0)
			_outline.albedo_color = Color(t.rim_color, 0.35 + 0.65 * p)
			_inner.albedo_color = Color(t.rim_inner_color, 0.45 * p)
			_wash.albedo_color.a = 0.0
			_gold.albedo_color = Color(t.gap_color, p)
		State.ACTIVE:
			_outline.albedo_color = t.rim_color
			_inner.albedo_color = t.rim_inner_color
			_wash.albedo_color.a = 0.07
			_gold.albedo_color = t.gap_color
		State.CRACK:
			var on := fmod(age, t.blink_ticks * 2.0) < t.blink_ticks
			_cracks.visible = true
			_inner.albedo_color = Color(t.rim_inner_color, 1.0 if on else 0.3)
			_outline.albedo_color = Color(t.rim_color, 1.0 if on else 0.5)
			_wash.albedo_color.a = 0.03
			for bolt in _bolts:
				if is_instance_valid(bolt):
					bolt.visible = on

func _hold_bolts(delta: float) -> void:
	if actors_root == null:
		return
	for child: Node in actors_root.get_children():
		var bolt := child as AshCasterBolt
		if bolt == null or bolt.has_meta(HELD_META) or bolt.is_queued_for_deletion():
			continue
		var at := rim_crossing(bolt.global_position, bolt.global_position + bolt.velocity * delta)
		if at < 0.0:
			continue
		bolt.global_position += bolt.velocity * delta * at
		bolt.reset_physics_interpolation()
		bolt.set_meta(HELD_META, true)
		bolt.process_mode = Node.PROCESS_MODE_DISABLED # no movement, no life, no hit test
		_bolts.append(bolt)

func _slow_enemies() -> void:
	if actors_root == null:
		return
	for child: Node in actors_root.get_children():
		if not child is Node3D or child.has_meta(EXEMPT_META) or not "status" in child:
			continue
		var status := child.get("status") as EnemyStatus
		if status == null:
			continue
		if contains((child as Node3D).global_position):
			status.set_external_slow(SLOW_SOURCE, RULES.TUNING.enemy_speed_scale)
			if not _slowed.has(status):
				_slowed.append(status)
		elif _slowed.has(status):
			status.clear_external_slow(SLOW_SOURCE)
			_slowed.erase(status)

func _release_slowed() -> void:
	for status in _slowed:
		if is_instance_valid(status):
			status.clear_external_slow(SLOW_SOURCE)
	_slowed.clear()

func _finish() -> void:
	for bolt in _bolts:
		if is_instance_valid(bolt):
			bolt.visible = true
			bolt.process_mode = Node.PROCESS_MODE_INHERIT
	for shot: AshHungShot in _shots:
		if is_instance_valid(shot):
			shot.release(0.0)
	_bolts.clear()
	_shots.clear() # released above, so clear() leaves them flying
	clear()
	ended.emit()
