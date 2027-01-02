class_name AshGardenKagari
extends AshTargetCandidate
## Demon Kagari, the Garden's boss: one body, one attack turn, three phases. Each phase keeps the earlier attacks and
## rolls its next one: P1 the low arc (which may come back from the second one), P2 adds held arrows, P3 the still zone. Health stops
## at each gate (see AshGardenKagariReceiver); there her attack, arrows and zone go, she is immune behind a warning ring
## and then opens the new phase with its signature attack. At zero she is subdued, not killed. Nothing she does holds
## or freezes Kane. Every timer counts delta x 60; hitstop holds her and her sweep. Picking an attack with Kane at
## point blank, she bursts all round herself (tuning.burst_enabled) and hops clear before it: the arc's inner radius and
## the ground ahead of her nocks are safe to step into, not to stand in.
##
## Using her (the route): setup(player, null, stable_id, 0.0, court.point("09_center")), add_child, put her on the
## court floor, add her to the player's targets, connect `subdued`, then begin().

## Once, when her health reaches zero.
signal subdued(boss: AshGardenKagari)
## At a gate, with the phase it opens (2 or 3).
signal phase_changed(phase: int)
signal hit_taken(boss: AshGardenKagari, event: Dictionary)
signal attack_started(attack: StringName)
## Her opening is over and she is free again (her arrows or zone may still be out).
signal attack_finished(attack: StringName)

enum State { IDLE, BURST, HOP, WINDUP, FIRING, RECOVERY, GATE, SUBDUED }

const ATTACKS: Array[StringName] = [&"low_arc", &"held_arrows", &"still_zone"]
## Her attacks per phase. The first of each is the signature she opens it with; after that the dice choose.
const KITS: Array = [[&"low_arc"], [&"held_arrows", &"low_arc"], [&"still_zone", &"low_arc", &"held_arrows"]]
const BODY_HEIGHT := 0.9
const HURT_RADIUS := 0.5
const BAR_HEIGHT := 2.35
const SWING_TICKS := 14.0
## The follow-through of the first sweep shown before she winds back for the return.
const FOLLOW_TICKS := 10.0
const KNEEL_TICKS := 60.0
const FALL_HEIGHT_M := 5.0
const FALL_SPREAD_M := 6.0
const HURT_LAYER := 16
const WORLD_MASK := 1
const CHEST_M := 0.82
## Half the width of the way a hop must find clear, and how many movable bodies a probe may pass through.
const HOP_HALF_WIDTH_M := 0.4
const PROBE_RETRIES := 4
const RHYTHM_SALT := 0x4B47

@export var tuning: AshGardenKagariTuning = preload("res://game/campaign/garden/boss/kagari_tuning.tres")

@onready var body: AshGardenKagariBody = $Body/Model
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var receiver: HitReceiver = $HitReceiver

## The gate ring, her lines and the fall of water and petals (presentation).
var presence: AshGardenKagariPresence
## 1, 2 or 3.
var phase := 1

var state := State.IDLE
## The attack under way, &"" when idle.
var attack := &""
## False: she only does what perform() asks.
var auto_attack := true
var arc: AshGardenLowArc
## The point-blank burst: the same thing as a sweep, as a full disc.
var burst: AshGardenLowArc
## The burst of this turn has gone off; an Issen then cut it, and the attack behind it with it.
var _burst_fired := false
var _burst_cut := false
## The first sweep of a double, fading by itself once the return has started.
var _spent_arc: AshGardenLowArc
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
## The attack she has rolled and is getting into position for, &"" when none.
var _planned := &""
var _rhythm: AshBossRhythm
## Rolled around the tuned gaps, in ticks.
var _gap_roll := 0.0
var _rest_roll := 0.0
var _draw_ticks := 0.0
var _aim := Vector3.FORWARD
var _lanes: Array = []  # [from, direction] of the volley being drawn
var _shots := 0
var _pose := &"idle"
## Low arcs begun this fight; from the second on each comes back.
var _arcs := 0
var _returning := false
var _sweeping_back := false
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _intro_left := 0.0
var _entry_arrow: AshGardenArrow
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
	receiver.max_health = tuning.max_health * AshDifficulty.enemy_hp()
	receiver.reset_health()
	receiver.enable_reactions()
	_gates().floor_health = _floor_of(phase)
	_gates().floor_reached.connect(_on_floor)
	_bar = AshEnemyBar.new()
	_bar.name = "HealthBar"
	add_child(_bar)
	_bar.configure(2.1, 0.26, true, false)
	presence = AshGardenKagariPresence.new()
	presence.name = "Presence"
	add_child(presence)
	presence.build_ring(tuning.gate_ring_radius_m)
	set_demon(true)

func _gates() -> AshGardenKagariReceiver:
	return receiver as AshGardenKagariReceiver

## The health this phase cannot go below.
func _floor_of(p_phase: int) -> float:
	return tuning.gate_health[p_phase - 1] * AshDifficulty.enemy_hp() if p_phase <= tuning.gate_health.size() else 0.0

## Demon form at `size` (default: tuning.demon_scale) or her human form at 1.0. Moves the hurt sphere and the marks.
func set_demon(demon: bool, size := 0.0) -> void:
	body.set_demon(demon, size if size > 0.0 else tuning.demon_scale)
	var s := body.model_scale
	(body.get_parent() as Node3D).position.y = 0.0
	body.position.y = BODY_HEIGHT
	hurtbox.position.y = BODY_HEIGHT * s
	((hurtbox.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius = HURT_RADIUS * s
	if _bar != null:
		_bar.position.y = BAR_HEIGHT * s

## The fight's end, under the name targeting and the player ask by. She is alive: see `subdued`.
func is_dead() -> bool:
	return state == State.SUBDUED

func is_immune() -> bool:
	return _gates().immune

## Idle, with nothing of hers left out there.
func is_free() -> bool:
	_prune()
	return state == State.IDLE and arrows.is_empty() and not is_instance_valid(zone)

func get_state_label() -> String:
	match state:
		State.SUBDUED:
			return "subdued"
		State.GATE:
			return "gate"
		State.IDLE:
			return "idle"
		State.BURST:
			return "burst:%s" % attack
		State.HOP:
			return "hop:%s" % attack
		State.RECOVERY:
			return "recovery"
	return "%s:%s" % ["windup" if state == State.WINDUP else "firing", attack]

# ---- orders ------------------------------------------------------------------

## Starts `name` now if she is idle (after the burst and the hop when Kane is at point blank). One still zone at a time.
func perform(p_name: StringName) -> bool:
	if state != State.IDLE or not ATTACKS.has(p_name) or _player_position() == null:
		return false
	if p_name == &"still_zone" and not get_tree().get_nodes_in_group(AshGardenStillZone.GROUP).is_empty():
		return false
	_note_home()
	attack = p_name
	_walked = 0.0
	var at := _player_position() as Vector3
	var to_kane := Vector2(at.x - global_position.x, at.z - global_position.z)
	_burst_fired = false
	_burst_cut = false
	if to_kane.length() >= tuning.low_arc.inner_radius_m:
		_open_attack()
	elif tuning.burst_enabled and tuning.burst != null:
		_start_burst()
	else:
		_leave_point_blank()
	attack_started.emit(p_name)
	return true

func _start_burst() -> void:
	state = State.BURST
	_ticks = 0.0
	_face_player()
	burst = AshGardenLowArc.spawn(get_parent(), tuning.burst, global_position, _aim, _player, self,
		AshDifficulty.windup_ticks(tuning.burst.warn_ticks))
	burst.auto_step = false
	burst.damage_scale = tuning.damage_multiplier
	burst.struck.connect(_on_burst_struck.bind(burst))

func _burst_windup() -> void:
	_pose = &"burst"
	if not is_instance_valid(burst):
		_end_attack()
		return

	if burst.phase != AshGardenLowArc.Phase.WARN:
		burst.auto_step = true  # it fades by itself while she moves on
		_burst_fired = true
		_leave_point_blank()

## An Issen answering the burst: the attack behind it never comes, she is open as after a sweep, and that attack is
## still her next one. Kane's blade can still be on its way when the burst goes off, so this also covers the hop, which
## she finishes first.
func _cut_burst() -> void:
	if _burst_cut:
		return
	_burst_cut = true
	if auto_attack:
		_planned = attack
	if state == State.BURST:
		if is_instance_valid(burst):
			burst.cancel()
		burst = null
		_enter(State.RECOVERY)

## The hop, unless Kane has already left her that much room or nowhere will do.
func _leave_point_blank() -> void:
	var at: Variant = _player_position()
	if at == null:
		_end_attack()
		return
	var to_kane := Vector2((at as Vector3).x - global_position.x, (at as Vector3).z - global_position.z)
	var spot := _hop_spot(at as Vector3) if to_kane.length() < tuning.hop_distance_m else Vector3.INF
	if not spot.is_finite():
		_open_attack()
		return
	state = State.HOP
	_ticks = 0.0
	_hop_from = global_position
	_hop_to = spot
	if not _burst_fired:  # the spent disc marks the spot; a ring of dust inside it reads as a target
		presence.dust(get_parent(), _hop_from)

## The attack itself, aimed from where she now stands.
func _open_attack() -> void:
	state = State.WINDUP
	_ticks = 0.0
	_shots = 0
	_gap_roll = _dice().ticks(-tuning.gap_jitter_ticks, tuning.gap_jitter_ticks)
	_face_player()
	match attack:
		&"low_arc":
			_arcs += 1
			_returning = _arcs >= 2 and _dice().chance(tuning.return_chance)
			_sweeping_back = false
			_start_sweep(-1.0)
		&"held_arrows":
			_draw_ticks = AshDifficulty.windup_ticks(tuning.volley_draw_ticks + _held_ticks())
			_lanes.clear()
			for degrees in tuning.volley_lane_degrees:
				var dir := _aim.rotated(Vector3.UP, deg_to_rad(-degrees))
				_add_lane(_nock(signf(degrees) * tuning.volley_nock_spread_m), dir)
		&"still_zone":
			_start_zone()

## Where a hop from here would land, INF when nowhere will do: straight back, else turned toward the open side, else
## over Kane.
func _hop_spot(kane: Vector3) -> Vector3:
	var away := global_position - kane
	away.y = 0.0
	if away.length() < 0.05:
		away = _arena_center - kane
		away.y = 0.0
	away = AshGardenShape.flat_dir(away)
	for turn in tuning.hop_turns_degrees:
		var spots: Array[Vector3] = []
		for side: float in [1.0, -1.0]:
			var spot := kane + away.rotated(Vector3.UP, deg_to_rad(turn * side)) * tuning.hop_distance_m
			spot.y = global_position.y
			spots.append(spot)
		if spots[1].distance_squared_to(_arena_center) < spots[0].distance_squared_to(_arena_center):
			spots.reverse()
		for spot in spots:
			if _on_floor_area(spot) and _way_clear(global_position, spot):
				return spot
	return Vector3.INF

func _on_floor_area(spot: Vector3) -> bool:
	var reach := tuning.arena_half_m - tuning.hop_wall_margin_m
	if absf(spot.x - _arena_center.x) > reach or absf(spot.z - _arena_center.z) > reach:
		return false
	return _arena_radius <= 0.0 or (absf(spot.x) <= _arena_radius and absf(spot.z) <= _arena_radius)

## Floor under the landing, and no wall or prop across the way or within the margin past it.
func _way_clear(from: Vector3, to: Vector3) -> bool:
	if _probe(to + Vector3.UP * 0.46, to + Vector3.DOWN * 0.51).is_empty():
		return false
	var dir := AshGardenShape.flat_dir(to - from)
	var side := dir.cross(Vector3.UP)
	for offset: float in [-HOP_HALF_WIDTH_M, 0.0, HOP_HALF_WIDTH_M]:
		var start := from + side * offset + Vector3.UP * CHEST_M
		var end := to + side * offset + dir * tuning.hop_wall_margin_m + Vector3.UP * CHEST_M
		if not _probe(start, end).is_empty():
			return false
	return true

## The first piece of static geometry on the segment, {} if none. Bodies that move (Kane, enemies) are passed.
func _probe(from: Vector3, to: Vector3) -> Dictionary:
	var passed: Array[RID] = []
	for attempt in PROBE_RETRIES:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, passed))
		if hit.is_empty() or hit.collider is StaticBody3D:
			return hit
		passed.append(hit.rid)
	return {}

func _hop(delta: float) -> void:
	var at: Variant = _player_position()
	if at == null:
		_end_attack()
		return
	var share := clampf(_ticks / tuning.hop_ticks, 0.0, 1.0)
	global_position = _hop_from.lerp(_hop_to, smoothstep(0.0, 1.0, share))
	var to := (at as Vector3) - global_position
	to.y = 0.0
	AshEnemyMotion.face(self, AshGardenShape.flat_dir(to), delta, tuning.turn_rate)
	_pose = &"hop"
	if AshGardenClock.reached(_ticks, tuning.hop_ticks):
		global_position = _hop_to
		presence.dust(get_parent(), _hop_to)
		_pose = &"idle"
		if _burst_cut:
			_enter(State.RECOVERY)
		else:
			_open_attack()

## Turn to Kane where Kane stands now. What is aimed from here stays aimed here.
func _face_player() -> void:
	_aim = AshGardenShape.flat_dir((_player_position() as Vector3) - global_position)
	rotation.y = AshGardenShape.yaw_of(_aim)
	reset_physics_interpolation()

func _start_sweep(warn_ticks: float) -> void:
	_ticks = 0.0
	var base := warn_ticks if warn_ticks >= 0.0 else tuning.low_arc.warn_ticks
	arc = AshGardenLowArc.spawn(get_parent(), tuning.low_arc, global_position, _aim, _player, self,
		AshDifficulty.windup_ticks(base + _held_ticks()))
	arc.auto_step = false
	arc.damage_scale = tuning.damage_multiplier
	arc.struck.connect(_on_arc_struck.bind(arc, _sweeping_back))

func _dice() -> AshBossRhythm:
	if _rhythm == null:
		_rhythm = AshBossRhythm.new(RHYTHM_SALT)
	return _rhythm

## The extra a windup hangs for: a small waver, and now and then a held swing.
func _held_ticks() -> float:
	var extra := _dice().ticks(0, tuning.windup_jitter_ticks)
	if _dice().chance(tuning.delay_chance):
		extra += _dice().ticks(tuning.delay_min_ticks, tuning.delay_max_ticks)
	return float(extra)

## The next attack of this phase, kept until she has started it.
func _roll_next() -> StringName:
	if _planned == &"":
		_planned = _dice().pick(KITS[phase - 1])
	return _planned

## Her entry: she speaks, and one arrow flies at Kane, stops short of Kane's face and hangs. She waits with it, then fights.
func begin() -> void:
	_note_home()
	presence.say(tuning.entry_line, tuning.line_ticks)
	if _player_position() == null:
		return
	_intro_left = tuning.entry_ticks
	_face_player()
	_entry_arrow = AshGardenArrow.spawn(get_parent(), tuning.arrow, _nock(0.0), _aim, _player, self)
	_entry_arrow.slipped = true  # a picture of her power: it never harms
	arrows.append(_entry_arrow)

## True while the entry plays out.
func is_entering() -> bool:
	return _intro_left > 0.0

## Back to the start of the fight (a retry, the smokes).
func reset_fight() -> void:
	cancel_attack()
	state = State.IDLE
	alive = true
	phase = 1
	_planned = &""
	_rhythm = null  # a retry of a seeded run rolls the same fight
	_gap_roll = 0.0
	_rest_roll = 0.0
	_arcs = 0
	_rest = 0.0
	_ticks = 0.0
	_intro_left = 0.0
	receiver.reset_health()
	_gates().immune = false
	_gates().floor_health = _floor_of(1)
	hurtbox.enabled = true
	hurtbox.collision_layer = HURT_LAYER
	hurtbox.set_deferred("monitorable", true)
	_bar.reset()
	_bar.set_health(1.0, false)
	presence.clear()

## Stop everything she is doing, arrows and zone included (a gate, a True Issen, death).
func cancel_attack() -> void:
	_clear_hazards()
	_end_attack()

func _clear_hazards() -> void:
	if is_instance_valid(arc):
		arc.cancel()
	arc = null
	if is_instance_valid(burst):
		burst.cancel()
	burst = null
	if is_instance_valid(_spent_arc):
		_spent_arc.cancel()
	_spent_arc = null
	clear_volley()
	if is_instance_valid(zone):
		zone.clear()
	zone = null

## Freed mid-attack (a retreat, a retry): her arc, arrows, zone and lanes are siblings and must not stay behind.
func _exit_tree() -> void:
	_clear_hazards()
	if state != State.SUBDUED and state != State.GATE:
		attack = &""
		state = State.IDLE

## One Deflect wipes the whole volley: what hangs, what flies and what was still to be shot.
func clear_volley() -> void:
	for arrow in arrows:
		if is_instance_valid(arrow):
			arrow.clear()
	arrows.clear()
	_lanes.clear()

## Listeners of attack_finished may order the next attack, so her state is settled before it is emitted. A gate or the
## end takes its state first and this leaves it alone.
func _end_attack() -> void:
	var finished := attack
	attack = &""
	if state != State.SUBDUED and state != State.GATE:
		state = State.IDLE
		_ticks = 0.0
	_rest = 0.0
	_rest_roll = _dice().ticks(-tuning.gap_jitter_ticks, tuning.gap_jitter_ticks)
	_land()
	if finished != &"":
		attack_finished.emit(finished)

# ---- gates and the end -------------------------------------------------------

func _on_floor() -> void:
	if state == State.SUBDUED:
		return
	if receiver.health > 0.0:
		_open_gate()
	else:
		_subdue()

func _open_gate() -> void:
	_gates().immune = true
	phase += 1
	state = State.GATE
	_ticks = 0.0
	_intro_left = 0.0
	_clear_hazards()
	_end_attack()
	presence.show_ring(true)
	if phase - 2 < tuning.phase_lines.size():
		presence.say(tuning.phase_lines[phase - 2], tuning.line_ticks)
	phase_changed.emit(phase)

## Code that takes health without apply_damage (a crit bonus, a break bonus) stops at the gate here.
func _hold_gate() -> void:
	var floor_health := _gates().floor_health
	if state == State.SUBDUED or receiver.health > floor_health:
		return
	if receiver.health < floor_health:
		receiver.health = floor_health
		_bar.set_health(receiver.health / maxf(receiver.max_health, 0.001))
	if not _gates().immune:
		_gates().immune = true
		_on_floor()

func _subdue() -> void:
	if state == State.SUBDUED:
		return
	state = State.SUBDUED  # first: orders are refused while the cleanup reports the attack over
	alive = false
	_ticks = 0.0
	_intro_left = 0.0
	_gates().immune = true
	_clear_hazards()
	_end_attack()
	presence.show_ring(false)
	presence.fall(FALL_HEIGHT_M, FALL_SPREAD_M)
	_bar.set_dead()
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	subdued.emit(self)
	var fx := AshCombatFx.find(self)
	if fx != null:
		fx.subdual(global_position)

# ---- clock -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_note_home()
	if receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	_hold_gate()
	if state == State.SUBDUED:
		_ticks += AshGardenClock.ticks(delta)
		body.present(&"kneel", _ticks / KNEEL_TICKS)
		return
	if receiver.is_feedback_held():
		return
	var step_ticks := AshGardenClock.ticks(delta)
	_ticks += step_ticks
	_prune()
	if is_instance_valid(arc):
		arc.step(delta)
	if is_instance_valid(burst) and not burst.auto_step:
		burst.step(delta)
	if is_entering():
		_entry(step_ticks)
	match state:
		State.BURST:
			_burst_windup()
		State.HOP:
			_hop(delta)
		State.IDLE:
			_idle(delta, step_ticks)
		State.WINDUP:
			_windup()
		State.FIRING:
			_firing()
		State.RECOVERY:
			_recovery()
		State.GATE:
			_gate(delta)
	_present()

func _entry(step_ticks: float) -> void:
	_intro_left -= step_ticks
	var at: Variant = _player_position()
	if is_instance_valid(_entry_arrow) and at != null and not _entry_arrow.is_held():
		var to := (at as Vector3) - _entry_arrow.global_position
		to.y = 0.0
		if to.dot(_entry_arrow.direction) <= tuning.entry_arrow_gap_m:
			_entry_arrow.hold()
	if _intro_left <= 0.0 and is_instance_valid(_entry_arrow):
		_entry_arrow.clear()

## Where she shoots or casts from: `distance` from Kane on the side of the floor's middle, so that what she aims past Kane
## stays over the floor.
func _stance(at: Vector3, distance: float) -> Vector3:
	var inward := _arena_center - at
	inward.y = 0.0
	if inward.length() < 3.0:
		inward = global_position - at
		inward.y = 0.0
	return at + AshGardenShape.flat_dir(inward) * distance

## A walking step toward `move`; false when something is in the way.
func _walk(move: Vector3, delta: float) -> bool:
	var before := global_position
	AshEnemyMotion.move_clamped(self, move * tuning.walk_speed * AshDifficulty.enemy_move_speed() * delta, 0.0, _arena_radius)
	return global_position.distance_to(before) > 0.001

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
	if not auto_attack or is_entering():
		return
	if arrows.is_empty() and not is_instance_valid(zone):
		_rest += step_ticks
	var next := _roll_next()
	var move := Vector3.ZERO
	if next == &"low_arc":
		if distance > tuning.arc_start_range_m:
			move = dir
	else:
		var least := tuning.zone.radius_m + tuning.zone_clearance_m if next == &"still_zone" else tuning.ranged_min_m
		if distance < least or distance > maxf(tuning.ranged_max_m, least):
			var spot := _stance(at as Vector3, maxf(least + 0.2, 6.0))
			var way := spot - global_position
			way.y = 0.0
			if way.length() > 0.15:
				move = way.normalized()
	# A chosen volley need not keep retreating from a follower once it has a readable shot.
	# Keep the original budget outside this range; never shorten a sweep or Still Zone.
	var reposition_limit := tuning.reposition_ticks
	if next == &"held_arrows" and distance >= tuning.arc_start_range_m and distance <= tuning.ranged_max_m:
		reposition_limit = minf(reposition_limit, tuning.held_arrow_ready_reposition_ticks)
	if move != Vector3.ZERO and _walked < reposition_limit:
		_walked += step_ticks
		if _walk(move, delta):
			_pose = &"walk"
			return
		_walked = tuning.reposition_ticks  # against a wall: attack from here
	if AshGardenClock.reached(_rest, tuning.rest_ticks + _rest_roll) and perform(next):
		_planned = &""

## Behind the warning ring: she draws back from Kane, then opens the phase with its signature.
func _gate(delta: float) -> void:
	_pose = &"idle"
	var at: Variant = _player_position()
	if at != null:
		var to := (at as Vector3) - global_position
		to.y = 0.0
		AshEnemyMotion.face(self, AshGardenShape.flat_dir(to), delta, tuning.turn_rate)
		if to.length() < tuning.ranged_min_m:
			var way := _stance(at as Vector3, tuning.ranged_min_m + 3.0) - global_position
			way.y = 0.0
			if way.length() > 0.15 and _walk(way.normalized(), delta):
				_pose = &"walk"
	if not AshGardenClock.reached(_ticks, tuning.gate_ticks):
		return
	_gates().floor_health = _floor_of(phase)
	_gates().immune = false
	presence.show_ring(false)
	state = State.IDLE
	_ticks = 0.0
	_rest = 0.0
	_walked = 0.0
	_planned = &""
	if auto_attack:
		perform((KITS[phase - 1] as Array)[0])

func _windup() -> void:
	match attack:
		&"low_arc":
			_pose = &"arc_windup_back" if _sweeping_back else &"arc_windup"
			if _sweeping_back and _ticks < FOLLOW_TICKS:
				_pose = &"arc_swing"
			if not is_instance_valid(arc):
				_end_attack()
				return
			if arc.phase != AshGardenLowArc.Phase.WARN:
				if _returning and not _sweeping_back and _player_position() != null:
					_sweeping_back = true
					_spent_arc = arc
					_spent_arc.auto_step = true
					_face_player()
					_start_sweep(tuning.return_warn_ticks)
				else:
					_enter(State.RECOVERY)
		&"held_arrows":
			_pose = &"draw"
			if AshGardenClock.reached(_ticks, _draw_ticks):
				var order := _release_order()
				for i in _lanes.size():
					_loose(i).hold(AshDifficulty.windup_ticks(tuning.arrow.hang_ticks) + tuning.volley_release_interval_ticks * order[i])
				_enter(State.RECOVERY)
		&"still_zone":
			_pose = &"cast"
			if not is_instance_valid(zone):
				_end_attack()
			elif zone.catches():
				_enter(State.FIRING)

## Which hung arrow goes first, second, third.
func _release_order() -> Array:
	var order := range(_lanes.size())
	if tuning.shuffle_release:
		for i in range(order.size() - 1, 0, -1):
			var j := _dice().ticks(0, i)
			var held: int = order[i]
			order[i] = order[j]
			order[j] = held
	return order

func _firing() -> void:
	_pose = &"draw"
	if not AshGardenClock.reached(_ticks, tuning.zone_shot_interval_ticks * (_shots + 1)):
		return
	if _shots < _lanes.size():
		_loose(_shots)
		_shots += 1
	if _shots >= _lanes.size():
		_enter(State.RECOVERY)

func _recovery() -> void:
	var length := tuning.return_recovery_ticks if _returning else tuning.arc_recovery_ticks
	if _burst_cut:
		length = tuning.arc_recovery_ticks
		_pose = &"recover"
	elif attack == &"low_arc":
		var swing := &"arc_swing_back" if _sweeping_back else &"arc_swing"
		_pose = swing if _ticks < SWING_TICKS else &"recover"
	else:
		length = tuning.volley_recovery_ticks if attack == &"held_arrows" else tuning.zone_recovery_ticks
		_pose = &"loose" if _ticks < SWING_TICKS else &"recover"
	if AshGardenClock.reached(_ticks, AshDifficulty.recovery(length + _gap_roll)):
		_end_attack()

func _enter(next: State) -> void:
	state = next
	_ticks = 0.0

func _present() -> void:
	var progress := 0.0
	match _pose:
		&"arc_windup", &"arc_windup_back":
			progress = arc.age_ticks / maxf(arc.warn_ticks, 1.0) if is_instance_valid(arc) else 1.0
			if _pose == &"arc_windup_back":
				var warn: float = arc.warn_ticks if is_instance_valid(arc) else tuning.return_warn_ticks
				progress = clampf((_ticks - FOLLOW_TICKS) / maxf(warn - FOLLOW_TICKS, 1.0), 0.0, 1.0)
		&"arc_swing", &"arc_swing_back", &"loose":
			progress = _ticks / (FOLLOW_TICKS if state == State.WINDUP else SWING_TICKS)
		&"draw":
			progress = _ticks / _draw_ticks if state == State.WINDUP else 1.0
		&"cast":
			progress = _ticks / (zone.def if is_instance_valid(zone) else tuning.zone).warn_ticks
		&"hop":
			progress = _ticks / tuning.hop_ticks
		&"burst":
			progress = burst.age_ticks / maxf(burst.warn_ticks, 1.0) if is_instance_valid(burst) else 1.0
	body.present(_pose, progress)
	if state == State.HOP:
		($Body as Node3D).position.y = sin(PI * clampf(progress, 0.0, 1.0)) * tuning.hop_height_m
	else:
		_land()

## The model back on the floor (a hop may be cut short by a gate, the end or a retry).
func _land() -> void:
	($Body as Node3D).position.y = 0.0

# ---- what a landed blow looks like (presentation, after the strike has resolved) --

func _on_arc_struck(_outcome: String, struck: AshGardenLowArc, mirrored: bool) -> void:
	var fx := AshCombatFx.find(self)
	if fx != null:
		AshBossFx.lash(fx.pool, struck.global_position, struck.facing, struck.def.inner_radius_m, struck.def.outer_radius_m, struck.def.angle_degrees, mirrored)

func _on_burst_struck(_outcome: String, struck: AshGardenLowArc) -> void:
	var fx := AshCombatFx.find(self)
	if fx != null:
		AshBossFx.point_blank(fx.pool, struck.global_position, struck.def.outer_radius_m)

# ---- the volleys -------------------------------------------------------------

## The nock ahead of her, `aside` metres to her right of her line of fire.
func _nock(aside: float) -> Vector3:
	return global_position + _aim * tuning.hang_offset_m + _aim.cross(Vector3.UP) * aside + Vector3.UP * tuning.arrow.height_m

## Lock the origin and heading until the arrow launches.
func _add_lane(from: Vector3, dir: Vector3) -> void:
	_lanes.append([from, dir])

func _loose(index: int) -> AshGardenArrow:
	var lane: Array = _lanes[index]
	var arrow := AshGardenArrow.spawn(get_parent(), tuning.arrow, lane[0], lane[1], _player, self)
	arrow.damage_scale = tuning.damage_multiplier
	arrows.append(arrow)
	var fx := AshCombatFx.find(self)
	if fx != null:
		AshBossFx.loose(fx.pool, lane[0], lane[1])
	return arrow

## The circle goes over Kane, pushed out so that she stands outside it; the way out is beside her line of fire, on the
## side of the floor's middle unless only the other side keeps it over the floor. Five lanes cross it.
func _start_zone() -> void:
	var at := _player_position() as Vector3
	var reach := maxf(Vector2(at.x - global_position.x, at.z - global_position.z).length(), tuning.zone.radius_m + maxf(tuning.zone_clearance_m, tuning.hang_offset_m + 0.5))
	var center := global_position + _aim * reach
	var right := _aim.cross(Vector3.UP).normalized()
	var side := 1.0 if right.dot(_arena_center - center) >= 0.0 else -1.0
	var spill := _exit_spill(center, side)
	if spill > 0.0 and _exit_spill(center, -side) < spill:
		side = -side
	var gap := _aim.rotated(Vector3.UP, -deg_to_rad(side * tuning.zone_gap_from_degrees))
	zone = AshGardenStillZone.spawn(get_parent(), _zone_def(), center, gap, side)
	_lanes.clear()
	for offset in tuning.zone_lane_offsets_m:
		var from := _nock(offset * tuning.zone_nock_share)
		var through := center + right * offset + Vector3.UP * tuning.arrow.height_m
		_add_lane(from, AshGardenShape.flat_dir(through - from))

## The zone with this difficulty's warning; the authored Resource itself when nothing changes it.
func _zone_def() -> AshGardenZoneDef:
	var warn := AshDifficulty.windup_ticks(tuning.zone.warn_ticks)
	if warn == tuning.zone.warn_ticks:
		return tuning.zone
	var def := tuning.zone.duplicate() as AshGardenZoneDef
	def.warn_ticks = warn
	return def

## How far past the floor's edge the way out reaches on `side`, over its whole slide.
func _exit_spill(center: Vector3, side: float) -> float:
	var worst := 0.0
	for share: float in [0.0, 0.5, 1.0]:
		var degrees := tuning.zone_gap_from_degrees + tuning.zone.gap_sweep_degrees * share
		var out := center + _aim.rotated(Vector3.UP, -deg_to_rad(side * degrees)) * tuning.zone.radius_m - _arena_center
		worst = maxf(worst, maxf(absf(out.x), absf(out.z)) - (tuning.arena_half_m - 0.3))
	return worst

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
	var coming: AshGardenLowArc = null
	if state == State.BURST:
		coming = burst
	elif state == State.WINDUP and attack == &"low_arc":
		coming = arc
	if is_instance_valid(coming):
		var seconds := coming.seconds_to_strike()
		out["threatening"] = seconds >= 0.0
		out["seconds_to_strike"] = seconds
		out["in_cue"] = seconds >= 0.0 and seconds <= tuning.cue_seconds
	return out

## Either Issen cuts a sweep short (return included) or the burst; a Deflect clears the whole volley. A gate or the end
## that the blow itself brings keeps its own state.
func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if state == State.SUBDUED or receiver.apply_damage({"damage": float(payload.get("damage", 0.0)), "style_event": "issen_" + kind}).is_empty():
		return {"killed": false, "posture_broken": false}
	receiver.drain_reactions(_on_hit)
	if state != State.SUBDUED and state != State.GATE:
		if state == State.BURST or (state == State.HOP and _burst_fired and kind != "deflect"):
			_cut_burst()
			if kind == "deflect":
				clear_volley()
		elif attack == &"low_arc" and state == State.WINDUP:
			if is_instance_valid(arc):
				arc.cancel()
			_enter(State.RECOVERY)
		elif kind == "deflect":
			clear_volley()
			if state == State.WINDUP or state == State.FIRING:
				_enter(State.RECOVERY)
			elif state == State.IDLE:
				_rest = 0.0
	return {"killed": receiver.health <= 0.0, "posture_broken": false}

## She flinches visually only: hits never interrupt, launch, pull or push her, and she has no posture to break.
func _on_hit(event: Dictionary) -> void:
	_hold_gate()
	var issen := String(event.get("style_event", "")).begins_with("issen")
	var at := global_position + Vector3(0.0, 1.1 * body.model_scale, 0.0)
	AshHitSpark.spawn(get_parent(), at, Vector3.UP, Color.WHITE if issen else Color(1.0, 0.9, 0.4), 36 if issen else 20, 7.0)
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0.0, 2.2 * body.model_scale, 0.0), float(event.get("damage", 0.0)), issen,
		Color(1, 1, 1, 1) if issen else Color(0, 0, 0, 0), issen)
	_bar.set_health(receiver.health / maxf(receiver.max_health, 0.001))
	hit_taken.emit(self, event)
	if receiver.reaction_is_fatal():
		_subdue()
