class_name AshGardenKagari
extends AshTargetCandidate
## Demon Kagari, driven by AI: she walks, sweeps the low arc, looses arrows that hang, and stills a circle and shoots
## into it. Prototype scope: no phases, health gates or story (lane G7 drives those through perform(), cancel_attack()
## and `auto_attack`). Every timer counts delta x 60; hitstop holds her and her sweep.

signal died(boss: AshGardenKagari)
signal hit_taken(boss: AshGardenKagari, event: Dictionary)
signal attack_started(attack: StringName)
## Her opening is over and she is free again (her arrows or zone may still be out).
signal attack_finished(attack: StringName)

enum State { IDLE, WINDUP, FIRING, RECOVERY, DEAD }

const ATTACKS: Array[StringName] = [&"low_arc", &"held_arrows", &"still_zone"]
const BODY_HEIGHT := 0.9
const HURT_RADIUS := 0.5
const MARK_HEIGHT := 3.15
const BAR_HEIGHT := 2.35
const SWING_TICKS := 14.0
const DEATH_TICKS := 90.0
## The lanes of a volley still being drawn.
const PREVIEW_GROUP := &"garden_lane_previews"

@export var tuning: AshGardenKagariTuning = preload("res://game/campaign/garden/boss/kagari_tuning.tres")

@onready var body: AshGardenKagariBody = $Body/Model
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var receiver: HitReceiver = $HitReceiver
@onready var telegraph: AshAttackTelegraph = $Telegraph

var state := State.IDLE
## The attack under way, &"" when idle.
var attack := &""
## False: she only does what perform() asks.
var auto_attack := true
var arc: AshGardenLowArc
var zone: AshGardenStillZone
## Her arrows still in the air (held ones included).
var arrows: Array[AshGardenArrow] = []
var _player: Node
var _arena_radius := 0.0
## The middle of the floor she fights on; unset, where she was when she first acted.
var _arena_center := Vector3.INF
var _ticks := 0.0
var _rest := 0.0
var _walked := 0.0
var _next := 0
var _aim := Vector3.FORWARD
var _lanes: Array = []  # [from, direction] of the volley being drawn
var _previews: Array[Node3D] = []
var _shots := 0
var _pose := &"idle"
var _bar: AshEnemyBar

## `arena_center` is the middle of her floor (the court's "09_center"): the still zone opens its way out toward it.
func setup(player: Node, _director: Variant, p_stable_id: int, arena_radius := 0.0, arena_center := Vector3.INF) -> void:
	_player = player
	_arena_radius = arena_radius
	_arena_center = arena_center
	stable_id = p_stable_id
	if receiver != null:
		receiver.receiver_id = p_stable_id

func _ready() -> void:
	receiver.receiver_id = stable_id
	receiver.max_health = tuning.max_health
	receiver.reset_health()
	receiver.enable_reactions()
	_bar = AshEnemyBar.new()
	_bar.name = "HealthBar"
	add_child(_bar)
	_bar.configure(2.1, 0.26, true, false)
	set_demon(true)

## Demon form at `size` (default: tuning.demon_scale) or her human form at 1.0. Moves the hurt sphere and the marks.
func set_demon(demon: bool, size := 0.0) -> void:
	body.set_demon(demon, size if size > 0.0 else tuning.demon_scale)
	var s := body.model_scale
	(body.get_parent() as Node3D).position.y = 0.0
	body.position.y = BODY_HEIGHT
	hurtbox.position.y = BODY_HEIGHT * s
	((hurtbox.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius = HURT_RADIUS * s
	telegraph.mark_height = MARK_HEIGHT * s
	if _bar != null:
		_bar.position.y = BAR_HEIGHT * s

func is_dead() -> bool:
	return state == State.DEAD

## Idle, with nothing of hers left out there.
func is_free() -> bool:
	_prune()
	return state == State.IDLE and arrows.is_empty() and not is_instance_valid(zone)

func get_state_label() -> String:
	match state:
		State.DEAD:
			return "dead"
		State.IDLE:
			return "idle"
		State.RECOVERY:
			return "recovery"
	return "%s:%s" % ["windup" if state == State.WINDUP else "firing", attack]

# ---- orders ------------------------------------------------------------------

## Starts `name` now if she is idle. `warn_override` >= 0 changes the low arc's warning (the return sweep).
func perform(p_name: StringName, warn_override := -1.0) -> bool:
	if state != State.IDLE or not ATTACKS.has(p_name) or _player_position() == null:
		return false
	_note_home()
	attack = p_name
	state = State.WINDUP
	_ticks = 0.0
	_walked = 0.0
	_shots = 0
	_aim = AshGardenShape.flat_dir((_player_position() as Vector3) - global_position)
	rotation.y = AshGardenShape.yaw_of(_aim)
	reset_physics_interpolation()
	match p_name:
		&"low_arc":
			arc = AshGardenLowArc.spawn(get_parent(), tuning.low_arc, global_position, _aim, _player, self, warn_override)
			arc.auto_step = false
		&"held_arrows":
			_lanes.clear()
			for degrees in tuning.volley_lane_degrees:
				var dir := _aim.rotated(Vector3.UP, deg_to_rad(-degrees))
				_add_lane(_nock(dir), dir)
		&"still_zone":
			_start_zone()
	attack_started.emit(p_name)
	return true

## Stop everything she is doing, arrows and zone included (a gate, a True Issen, death).
func cancel_attack() -> void:
	_clear_hazards()
	_end_attack()

func _clear_hazards() -> void:
	if is_instance_valid(arc):
		arc.cancel()
	arc = null
	clear_volley()
	if is_instance_valid(zone):
		zone.clear()
	zone = null

## Freed mid-attack (a retreat, a retry): her arc, arrows, zone and lanes are siblings and must not stay behind.
func _exit_tree() -> void:
	_clear_hazards()
	if state != State.DEAD:
		attack = &""
		state = State.IDLE

## One Deflect wipes the whole volley: what hangs, what flies and what was still to be shot.
func clear_volley() -> void:
	for arrow in arrows:
		if is_instance_valid(arrow):
			arrow.clear()
	arrows.clear()
	_clear_previews()
	_lanes.clear()

## Listeners of attack_finished may order the next attack, so her state is settled before it is emitted: a caller that
## must not be interrupted (death) takes its state first and this leaves it alone.
func _end_attack() -> void:
	var finished := attack
	attack = &""
	if state != State.DEAD:
		state = State.IDLE
		_ticks = 0.0
	_rest = 0.0
	_clear_previews()
	telegraph.visible = false
	if finished != &"":
		attack_finished.emit(finished)

# ---- clock -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if state == State.DEAD:
		_ticks += AshGardenClock.ticks(delta)
		body.present(&"dead", _ticks / DEATH_TICKS)
		return
	if receiver.is_feedback_held():
		return
	var step_ticks := AshGardenClock.ticks(delta)
	_ticks += step_ticks
	_prune()
	if is_instance_valid(arc):
		arc.step(delta)
	match state:
		State.IDLE:
			_idle(delta, step_ticks)
		State.WINDUP:
			_windup()
		State.FIRING:
			_firing()
		State.RECOVERY:
			_recovery()
	_present()

func _idle(delta: float, step_ticks: float) -> void:
	_pose = &"idle"
	var at: Variant = _player_position()
	if at == null or (_player.has_method("is_dead") and _player.is_dead()):
		return
	var to := (at as Vector3) - global_position
	to.y = 0.0
	var distance := to.length()
	var dir := AshGardenShape.flat_dir(to)
	AshEnemyMotion.face(self, dir, delta, tuning.turn_rate)
	if not auto_attack:
		return
	if arrows.is_empty() and not is_instance_valid(zone):
		_rest += step_ticks
	var next := ATTACKS[_next % ATTACKS.size()]
	var move := Vector3.ZERO
	if next == &"low_arc":
		if distance > tuning.arc_start_range_m:
			move = dir
	elif distance < tuning.ranged_min_m:
		move = -dir
	elif distance > tuning.ranged_max_m:
		move = dir
	if move != Vector3.ZERO and _walked < tuning.reposition_ticks:
		_walked += step_ticks
		var before := global_position
		AshEnemyMotion.move_clamped(self, move * tuning.walk_speed * delta, 0.0, _arena_radius)
		if global_position.distance_to(before) > 0.001:
			_pose = &"walk"
			return
		_walked = tuning.reposition_ticks  # against a wall: attack from here
	if AshGardenClock.reached(_rest, tuning.rest_ticks) and perform(next):
		_next += 1

func _windup() -> void:
	match attack:
		&"low_arc":
			_pose = &"arc_windup"
			if not is_instance_valid(arc):
				_end_attack()
				return
			var cue := arc.seconds_to_strike() <= tuning.cue_seconds
			telegraph.visible = true
			telegraph.set_progress(arc.age_ticks / maxf(arc.warn_ticks, 1.0), cue)
			if arc.phase != AshGardenLowArc.Phase.WARN:
				telegraph.set_strike()
				_enter(State.RECOVERY)
		&"held_arrows":
			_pose = &"draw"
			telegraph.visible = true
			telegraph.set_progress(_ticks / tuning.volley_draw_ticks, false)
			if AshGardenClock.reached(_ticks, tuning.volley_draw_ticks):
				for i in _lanes.size():
					_loose(i).hold(tuning.arrow.hang_ticks + tuning.volley_release_interval_ticks * i)
				_clear_previews()
				_enter(State.RECOVERY)
		&"still_zone":
			_pose = &"cast"
			if not is_instance_valid(zone):
				_end_attack()
			elif zone.catches():
				_enter(State.FIRING)

func _firing() -> void:
	_pose = &"draw"
	if not AshGardenClock.reached(_ticks, tuning.zone_shot_interval_ticks * (_shots + 1)):
		return
	if _shots < _lanes.size():
		_loose(_shots)
		_shots += 1
	if _shots >= _lanes.size():
		_clear_previews()
		_enter(State.RECOVERY)

func _recovery() -> void:
	var length := tuning.arc_recovery_ticks
	if attack == &"low_arc":
		_pose = &"arc_swing" if _ticks < SWING_TICKS else &"recover"
	else:
		length = tuning.volley_recovery_ticks if attack == &"held_arrows" else tuning.zone_recovery_ticks
		_pose = &"loose" if _ticks < SWING_TICKS else &"recover"
	if _ticks >= SWING_TICKS:
		telegraph.visible = false
	if AshGardenClock.reached(_ticks, length):
		_end_attack()

func _enter(next: State) -> void:
	state = next
	_ticks = 0.0

func _present() -> void:
	var progress := 0.0
	match _pose:
		&"arc_windup":
			progress = arc.age_ticks / maxf(arc.warn_ticks, 1.0) if is_instance_valid(arc) else 1.0
		&"arc_swing", &"loose":
			progress = _ticks / SWING_TICKS
		&"draw":
			progress = _ticks / tuning.volley_draw_ticks if state == State.WINDUP else 1.0
		&"cast":
			progress = _ticks / tuning.zone.warn_ticks
	body.present(_pose, progress)

# ---- the volleys -------------------------------------------------------------

func _nock(dir: Vector3) -> Vector3:
	return global_position + dir * tuning.hang_offset_m + Vector3.UP * tuning.arrow.height_m

## Draws the lane now and shoots along exactly it later.
func _add_lane(from: Vector3, dir: Vector3) -> void:
	_lanes.append([from, dir])
	var look := AshGardenShape.LOOK
	var preview := AshGardenShape.lane(tuning.arrow.range_m, tuning.arrow.hit_radius_m,
		AshGardenShape.material(Color(look.damage, look.lane_alpha * 0.6), 1))
	preview.name = "LanePreview"
	preview.add_to_group(PREVIEW_GROUP)
	get_parent().add_child(preview)
	preview.global_position = Vector3(from.x, global_position.y + 0.025, from.z)
	preview.rotation.y = AshGardenShape.yaw_of(dir)
	_previews.append(preview)

func _clear_previews() -> void:
	for preview in _previews:
		if is_instance_valid(preview):
			preview.queue_free()
	_previews.clear()

func _loose(index: int) -> AshGardenArrow:
	var lane: Array = _lanes[index]
	var arrow := AshGardenArrow.spawn(get_parent(), tuning.arrow, lane[0], lane[1], _player, self)
	arrows.append(arrow)
	return arrow

## The circle goes over Kane, pushed out so that she stands outside it; the way out is beside her line of fire, on the
## side nearer the arena's middle. Five lanes cross it.
func _start_zone() -> void:
	var at := _player_position() as Vector3
	var reach := maxf(Vector2(at.x - global_position.x, at.z - global_position.z).length(), tuning.zone.radius_m + maxf(tuning.zone_clearance_m, tuning.hang_offset_m + 0.5))
	var center := global_position + _aim * reach
	var side := _aim.cross(Vector3.UP).normalized()
	var gap := side if side.dot(_arena_center - center) >= 0.0 else -side
	zone = AshGardenStillZone.spawn(get_parent(), tuning.zone, center, gap)
	_lanes.clear()
	for offset in tuning.zone_lane_offsets_m:
		var dir := AshGardenShape.flat_dir(center + side * offset - global_position)
		_add_lane(_nock(dir), dir)

func _prune() -> void:
	arrows = arrows.filter(func(a: Variant) -> bool: return is_instance_valid(a) and (a as AshGardenArrow).state != AshGardenArrow.State.GONE)

func _note_home() -> void:
	if not _arena_center.is_finite():
		_arena_center = global_position

func _player_position() -> Variant:
	var motor := AshGardenTarget.motor_of(_player)
	return motor.global_position if motor != null else null

# ---- being fought ------------------------------------------------------------

func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	if state == State.WINDUP and attack == &"low_arc" and is_instance_valid(arc):
		var seconds := arc.seconds_to_strike()
		out["threatening"] = seconds >= 0.0
		out["seconds_to_strike"] = seconds
		out["in_cue"] = seconds >= 0.0 and seconds <= tuning.cue_seconds
	return out

## True Issen cuts the sweep short; a Deflect clears the volley.
func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if state == State.DEAD or receiver.apply_damage({"damage": float(payload.get("damage", 0.0)), "style_event": "issen_" + kind}).is_empty():
		return {"killed": false, "posture_broken": false}
	receiver.drain_reactions(_on_hit)
	if state != State.DEAD:
		if kind == "deflect":
			clear_volley()
			if state != State.RECOVERY and attack != &"low_arc":
				_enter(State.RECOVERY)
		elif attack == &"low_arc" and state == State.WINDUP:
			if is_instance_valid(arc):
				arc.cancel()
			telegraph.visible = false
			_enter(State.RECOVERY)
	return {"killed": receiver.health <= 0.0, "posture_broken": false}

## Prototype: she flinches visually only; hits never interrupt, launch or push her.
func _on_hit(event: Dictionary) -> void:
	var issen := String(event.get("style_event", "")).begins_with("issen")
	var at := global_position + Vector3(0.0, 1.1 * body.model_scale, 0.0)
	AshHitSpark.spawn(get_parent(), at, Vector3.UP, Color.WHITE if issen else Color(1.0, 0.9, 0.4), 36 if issen else 20, 7.0)
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0.0, 2.2 * body.model_scale, 0.0), float(event.get("damage", 0.0)), issen,
		Color(1, 1, 1, 1) if issen else Color(0, 0, 0, 0), issen)
	_bar.set_health(receiver.health / maxf(receiver.max_health, 0.001))
	hit_taken.emit(self, event)
	if receiver.reaction_is_fatal():
		_die()

func _die() -> void:
	state = State.DEAD  # first: orders are refused while the cleanup reports the attack over
	alive = false
	_ticks = 0.0
	cancel_attack()
	_bar.set_dead()
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	died.emit(self)
