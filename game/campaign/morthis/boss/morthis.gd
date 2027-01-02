class_name AshMorthis
extends AshTargetCandidate
## Morthis, keeper of the dead: protected while anything he raised still stands or lies strung, open on his knees when
## the last string is cut. Phase one raises two (more if the two at the well were left), the gate at half health opens
## phase two with three, one of them plate 0730, whose string cannot be cut from below. At no health one knot holds
## (last_knot, then knot_cut), and the closing blow subdues him. He is never killed.
##
## He raises nothing himself: `wants_string` asks, whoever hears it spawns a strung body and answers `string_raised`.
## One attack at a time: finger lines, the toll, and from phase two the tug, in no set order. Lines and toll are now
## and then followed straight away by the other. Every wait has a bound.
##
## Using him: setup(player, director, id, delay, center), add_child, put him on the floor, set string_spots and
## extra_strings, add him to the player's targets, connect the signals, then begin().

signal wants_string(at: Vector3, kind: String, tag: String)
signal phase_changed(phase: int)
signal last_knot(at: Vector3)
signal subdued(body: AshMorthis)
signal hit_taken(body: AshMorthis, event: Dictionary)
signal attack_started(attack: StringName)
## He is on his knees and can be hurt.
signal opened

enum State { WAITING, IDLE, TELL, RECOVERY, KNEEL, GATE, LAST_KNOT, CLOSING, SUBDUED }

const Sound := preload("res://game/campaign/morthis/sound.gd")
const Body := preload("res://game/campaign/morthis/boss/morthis_body.gd")
const Tells := preload("res://game/campaign/morthis/boss/morthis_tells.gd")
const FingerLash := preload("res://game/campaign/morthis/boss/morthis_finger_lash.gd")
const FIXED_TAG := "0730"
const RHYTHM_SALT := 0x4D52
const FINGER := &"finger_lines"
const TOLL := &"toll"
const TUG := &"tug"
## The ear can tell the blows apart before the eye has read the floor.
const TELL_PITCH := {FINGER: 1.0, TOLL: 0.7, TUG: 1.4}
const KITS: Array = [[FINGER, TOLL], [FINGER, TUG, TOLL]]
const HURT_LAYER := 1 << 4

@export var tuning: AshMorthisTuning = preload("res://game/campaign/morthis/boss/morthis_tuning.tres")

## Two more in his first strings when the two at the well were left.
var extra_strings := 0
var string_spots: Array[Vector3] = []
## Set by the campaign. The standalone boss room intentionally keeps its rectangular floor.
var court_rim := PackedVector2Array()
## False: he only does what perform() asks.
var auto_attack := true
var state := State.WAITING
var phase := 1
var alive_for_fight := true
var attack := &""
var receiver: HitReceiver
var hurtbox: Hurtbox
var body: Body
var tells: Tells
## {body, id, tag, age}; body is null until string_raised answers.
var strings: Array = []

var _player: Node
var _director: AshGruntDirector
var _center := Vector3.ZERO
var _delay := 1.0
var _ticks := 0.0
var _rest := 0.0
var _waited := 0.0
var _reserved := false
## The attack rolled and waiting for its turn, &"" when none.
var _planned := &""
## The follow-up blow waiting out its short gap.
var _chain := &""
## The tell under way is a follow-up, so nothing follows it.
var _chained := false
## Length of the tell under way and the waver on the gaps after it, in ticks.
var _length := 0.0
var _gap_roll := 0.0
var _rhythm: AshBossRhythm
var _raises := 0
var _aim := Vector3.FORWARD
var _tugged: Node3D
var _bar: AshEnemyBar
var _refused_instance := -1

func setup(player: Node, director: AshGruntDirector, p_id: int, delay := 1.0, center := Vector3.ZERO) -> void:
	_player = player
	_director = director
	_delay = delay
	_center = center
	stable_id = p_id
	if receiver != null:
		receiver.receiver_id = p_id

func _ready() -> void:
	receiver = $HitReceiver as HitReceiver
	hurtbox = $Hurtbox as Hurtbox
	receiver.receiver_id = stable_id
	receiver.team_id = 2
	receiver.max_health = tuning.max_health * AshDifficulty.enemy_hp()
	receiver.reset_health()
	receiver.enable_reactions()
	_gates().floor_health = tuning.gate_health * AshDifficulty.enemy_hp()
	_gates().floor_reached.connect(_on_floor)
	_gates().strung = is_protected
	_gates().connect(&"refused", _on_refused)
	body = Body.new()
	body.name = "Body"
	add_child(body)
	tells = Tells.new()
	_bar = AshEnemyBar.new()
	_bar.name = "HealthBar"
	_bar.position.y = 5.0
	add_child(_bar)
	_bar.configure(2.2, 0.26, true, false)

func _gates() -> AshGardenKagariReceiver:
	return receiver as AshGardenKagariReceiver

## Starts the fight: after `delay` seconds the first strings go up.
func begin() -> void:
	if state != State.WAITING:
		return
	_enter(State.IDLE)
	_rest = -_delay * 60.0
	_raise()

# ---- contracts ---------------------------------------------------------------

func is_dead() -> bool:
	return state == State.SUBDUED

## True while anything he raised still holds him up. Plate 0730 does not count: it cannot be cut.
func is_protected() -> bool:
	for entry: Dictionary in strings:
		if entry.tag != FIXED_TAG:
			return true
	return false

func is_immune() -> bool:
	return is_protected() or _gates().immune

## The strung bodies that exist now.
func strung_bodies() -> Array:
	var out: Array = []
	for entry: Dictionary in strings:
		if entry.body != null:
			out.append(entry.body)
	return out

func get_state_label() -> String:
	if state == State.TELL:
		return "tell:%s" % attack
	return String(State.keys()[state]).to_lower()

func get_threat() -> Dictionary:
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	if state != State.TELL or attack == TUG:
		return out
	var foot: Variant = _player_position()
	if foot == null or not tells.contains(foot):
		return out
	var left := maxf(_tell_length() - _ticks, 0.0)
	out.threatening = true
	out.seconds_to_strike = left / 60.0
	out.in_cue = left <= tuning.cue_ticks
	return out

## An Issen cuts the tell short; it hurts only while he is open.
func receive_issen(kind: String, payload: Dictionary) -> Dictionary:
	if receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if state == State.SUBDUED:
		return {"killed": false, "posture_broken": false}
	if state == State.TELL and attack != TUG:
		_end_attack()
		_enter(State.RECOVERY)
	receiver.apply_damage({"damage": float(payload.get("damage", 0.0)), "style_event": "issen_" + kind})
	receiver.drain_reactions(_on_hit)
	return {"killed": false, "posture_broken": false}

## Kagari's zone and every other hold pass him by.
func stagger(_seconds: float) -> void:
	pass

func grapple_response(_puller: Node3D, _event: Dictionary) -> StringName:
	return &"none"

# ---- strings -----------------------------------------------------------------

func _raise() -> void:
	_raises += 1
	var wanted: Array = []
	if phase == 1:
		for i in 2 + (extra_strings if _raises == 1 else 0):
			wanted.append(["grunt", ""])
	else:
		wanted = [["grunt", ""], ["lancer", ""]]
		if _fixed() == null:
			wanted.append(["grunt", FIXED_TAG])
	for i in wanted.size():
		_ask(i, wanted[i][0], wanted[i][1])

func _ask(spot: int, kind: String, tag: String) -> void:
	var at := _center + Vector3(sin(spot * TAU / 4.0 + 0.7), 0.0, cos(spot * TAU / 4.0 + 0.7)) * 4.0
	if not string_spots.is_empty():
		at = string_spots[spot % string_spots.size()]
	strings.append({"body": null, "id": 0, "tag": tag, "age": 0.0, "slot": spot})
	wants_string.emit(at, kind, tag)

## The answer to wants_string, in the order asked.
func string_raised(raised: Node) -> void:
	for entry: Dictionary in strings:
		if entry.body != null:
			continue
		entry.body = raised
		entry.id = int(raised.get("stable_id"))
		entry.age = 0.0
		raised.set_meta(&"morthis_summon", true)
		if entry.tag == FIXED_TAG:
			raised.set("uncuttable", true)
			raised.set("thread_anchor", func() -> Vector3: return knot_point())
		else:
			var slot: int = entry.slot
			raised.set("thread_anchor", func() -> Vector3: return body.finger_point(slot) if is_instance_valid(body) else Vector3.INF)
		return

func _fixed() -> Node3D:
	for entry: Dictionary in strings:
		if entry.tag == FIXED_TAG and entry.body != null:
			return entry.body
	return null

## The knot nothing on the ground reaches, over plate 0730.
func knot_point() -> Vector3:
	var held := _fixed()
	var at := held.global_position if held != null else global_position
	return Vector3(at.x, _center.y + tuning.knot_height_m, at.z)

## Forget the dead and the gone; let go of anything that has stood too long or left the floor.
func _tend_strings(step: float) -> void:
	var half := tuning.arena_half_m + 3.0
	for entry: Dictionary in strings.duplicate():
		entry.age += step
		if entry.body == null:
			if entry.age > tuning.pending_timeout_ticks:
				strings.erase(entry)
			continue
		var held: Variant = entry.body
		if not is_instance_valid(held) or int(held.stable_id) != entry.id or held.is_dead():
			strings.erase(entry)
			continue
		var at: Vector3 = (held as Node3D).global_position
		var outside: bool = absf(at.x - _center.x) > half or absf(at.z - _center.z) > half
		if outside and not court_rim.is_empty():
			var flat := Vector2(at.x, at.z)
			outside = not Geometry2D.is_point_in_polygon(flat, court_rim)
			for i: int in court_rim.size():
				if not outside:
					break
				var nearest := Geometry2D.get_closest_point_to_segment(flat, court_rim[i], court_rim[(i + 1) % court_rim.size()])
				outside = nearest.distance_squared_to(flat) > 9.0
		var lost: bool = at.y < _center.y - 3.0 or outside
		if entry.tag == FIXED_TAG:
			if lost:
				held.global_position = _center
		elif lost or entry.age > tuning.string_timeout_ticks:
			strings.erase(entry)
			held.let_go()

func _release_strings(keep_fixed: bool) -> void:
	for entry: Dictionary in strings.duplicate():
		if keep_fixed and entry.tag == FIXED_TAG:
			continue
		strings.erase(entry)
		if entry.body != null and is_instance_valid(entry.body) and not entry.body.is_dead():
			entry.body.let_go()

# ---- the knot and the end ----------------------------------------------------

func _open_knot() -> void:
	_cancel_attack()
	_release_strings(true)
	_enter(State.LAST_KNOT)
	enabled = false
	if _fixed() == null:
		strings.clear()
		_ask(0, "grunt", FIXED_TAG)
	var held := _fixed()
	if held != null:
		held.practice_dummy = true
		held.rise_now()
	last_knot.emit(knot_point())

## The arrow has landed: the last string parts and he waits for the closing blow. Ignored at any other time.
func knot_cut() -> void:
	if state != State.LAST_KNOT:
		return
	Sound.play("thread_cut", {"pitch": 0.8})
	# The cut string recoils through the puppet's existing death presentation.
	_release_strings(false)
	enabled = true
	_gates().immune = false
	_gates().floor_health = 0.0
	receiver.health = 1.0
	_enter(State.CLOSING)

func _subdue() -> void:
	if state == State.SUBDUED:
		return
	_enter(State.SUBDUED)
	alive = false
	_gates().immune = true
	_cancel_attack()
	_release_strings(false)
	_bar.set_dead()
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	subdued.emit(self)
	var fx := AshCombatFx.find(self)
	if fx != null:
		fx.subdual(Vector3(global_position.x, _center.y, global_position.z))
	Sound.play("morthis_toll", {"pitch": 0.75})

func _on_floor() -> void:
	if state == State.CLOSING:
		_subdue()
	elif phase == 1:
		_cancel_attack()
		phase = 2
		_planned = &""
		_enter(State.GATE)
		phase_changed.emit(phase)
	else:
		_open_knot()

## Freed mid-fight (a retreat, a retry): what he drew goes with him.
func _exit_tree() -> void:
	_release_turn()

# ---- clock -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	var step := delta * 60.0
	if state == State.SUBDUED:
		_ticks += step
		_present()
		return
	if state == State.WAITING or receiver.is_feedback_held():
		return
	_ticks += step
	_tend_strings(step)
	match state:
		State.IDLE:
			_idle(delta, step)
		State.TELL:
			_hold_turn()
			_tell()
		State.RECOVERY:
			if _chain != &"":
				_hold_turn()
				if _ticks >= AshDifficulty.recovery(tuning.followup_gap_ticks):
					_enter(State.IDLE)
					_follow_up()
			elif _ticks >= AshDifficulty.recovery(tuning.recovery_ticks + _gap_roll):
				_enter(State.IDLE)
		State.KNEEL:
			if _ticks >= tuning.kneel_ticks:
				_stand()
		State.GATE:
			if _ticks >= tuning.gate_ticks:
				_gates().immune = false
				_gates().floor_health = 0.0
				_enter(State.IDLE)
				_rest = 0.0
				_raise()
		State.LAST_KNOT:
			if _ticks >= tuning.knot_timeout_ticks:
				knot_cut()
		State.CLOSING:
			if _ticks >= tuning.closing_timeout_ticks:
				_subdue()
	if (state == State.IDLE or state == State.TELL or state == State.RECOVERY) and not is_protected() and _ticks >= 1.0:
		_kneel()
	_present()

func _kneel() -> void:
	_cancel_attack()
	_enter(State.KNEEL)
	var held := _fixed()
	if held != null:
		held.drop(tuning.kneel_ticks)
	opened.emit()
	Sound.play("posture_break")

func _stand() -> void:
	_enter(State.IDLE)
	_rest = -tuning.raise_ticks
	var held := _fixed()
	if held != null:
		held.rise_now()
	_raise()

func _enter(next: State) -> void:
	state = next
	_ticks = 0.0

func _player_position() -> Variant:
	if _player == null or not is_instance_valid(_player) or (_player.has_method("is_dead") and _player.is_dead()):
		return null
	var motor: Variant = _player.get("motor")
	return (motor as Node3D).global_position if motor is Node3D else null

func _idle(delta: float, step: float) -> void:
	var foot: Variant = _player_position()
	if foot == null:
		return
	var to := (foot as Vector3) - global_position
	to.y = 0.0
	AshEnemyMotion.face(self, to.normalized(), delta, 4.0)
	_walk(to, delta)
	_rest += step
	if not auto_attack or _rest < (tuning.rest_ticks if phase == 1 else tuning.rest_ticks_phase_two) + _gap_roll:
		return
	var next := _choose(foot)
	if not _my_turn(step):
		return
	_planned = &""  # a blow that cannot start is passed over, never waited on
	if not perform(next):
		_release_turn()

func _walk(to_player: Vector3, delta: float) -> void:
	var distance := to_player.length()
	var move := Vector3.ZERO
	if distance > tuning.keep_max_m:
		move = to_player / distance
	elif distance < tuning.keep_min_m and distance > 2.6:
		move = -to_player / distance
	if move == Vector3.ZERO:
		body.walking = false
		return
	var at := global_position + move * tuning.walk_speed * AshDifficulty.enemy_move_speed() * delta
	var half := tuning.arena_half_m - 1.5
	at.x = clampf(at.x, _center.x - half, _center.x + half)
	at.z = clampf(at.z, _center.z - half, _center.z + half)
	body.walking = at.distance_to(global_position) > 0.001
	global_position = at

func _dice() -> AshBossRhythm:
	if _rhythm == null:
		_rhythm = AshBossRhythm.new(RHYTHM_SALT)
	return _rhythm

func _choose(foot: Vector3) -> StringName:
	if _planned == &"":
		_planned = _dice().pick(KITS[phase - 1])
	if _planned == TUG and _tug_body(foot) == null:
		return FINGER
	if _planned == TOLL and not _toll_worth(foot):
		return FINGER
	return _planned

## The toll is for someone near him or for raising the fallen.
func _toll_worth(foot: Vector3) -> bool:
	var fallen := strung_bodies().any(func(b: Node) -> bool: return b.is_slack() and not b.uncuttable)
	return fallen or Vector2(foot.x - global_position.x, foot.z - global_position.z).length() <= tuning.toll_radius_m + 1.0

## The second knock: the turn is still his, and the tell is shorter but whole.
func _follow_up() -> void:
	var next := _chain
	_chain = &""
	if not perform(next, true):
		_release_turn()

## The standing string body farthest from Kane: its lane is the longest to read.
func _tug_body(foot: Vector3) -> Node3D:
	var best: Node3D = null
	var far := 2.0
	for held: Node3D in strung_bodies():
		if held.is_slack() or held.is_flung() or held.is_airborne():
			continue
		var distance := held.global_position.distance_to(foot)
		if distance > far:
			far = distance
			best = held
	return best

## One blow at a time: reserve the attack turn (no new swing starts) and wait out the ones already under way,
## but never for ever.
func _my_turn(step: float) -> bool:
	_waited += step
	_hold_turn()
	var swinging := false
	for held: Node in strung_bodies():
		swinging = swinging or held.state in [AshGrunt.State.CLOSE, AshGrunt.State.WINDUP, AshGrunt.State.ACTIVE, AshGrunt.State.LINK]
	if swinging and _waited < tuning.turn_wait_ticks:
		return false
	_waited = 0.0
	return true

## Kept up every tick: a route that counts its own hazards writes the same number.
func _hold_turn() -> void:
	if _director == null:
		return
	if not _reserved:
		_reserved = true
		_director.reserved_threats += 1
	else:
		_director.reserved_threats = maxi(_director.reserved_threats, 1)

## True from the moment he wants to strike until the blow has landed or is called off.
func holds_turn() -> bool:
	return _reserved

## Starts `name` now if he is idle; `quick` is the follow-up's shorter tell.
func perform(p_name: StringName, quick := false) -> bool:
	var foot: Variant = _player_position()
	if state != State.IDLE or foot == null:
		return false
	var to := (foot as Vector3) - global_position
	to.y = 0.0
	_aim = AshGardenShape.flat_dir(to)
	var floor_at := Vector3(global_position.x, _center.y, global_position.z)
	var base: float = tuning.followup_tell_ticks if quick else {FINGER: tuning.finger_tell_ticks,
		TOLL: tuning.toll_tell_ticks, TUG: tuning.tug_tell_ticks}[p_name]
	_length = base + _dice().ticks(0, tuning.tell_jitter_ticks)
	if not quick and _dice().chance(tuning.delay_chance):
		_length += _dice().ticks(tuning.delay_min_ticks, tuning.delay_max_ticks)
	_length = AshDifficulty.windup_ticks(_length)
	_gap_roll = _dice().ticks(-tuning.gap_jitter_ticks, tuning.gap_jitter_ticks)
	_chained = quick
	if p_name == TUG:
		_tugged = _tug_body(foot)
		if _tugged == null or not _tugged.fling(foot, _length, tuning.tug_damage):
			return false
	rotation.y = AshGardenShape.yaw_of(_aim)
	attack = p_name
	_enter(State.TELL)
	if p_name == FINGER:
		tells.lock_lanes(floor_at, _aim, tuning.finger_spacing_m, tuning.finger_half_width_m, tuning.finger_length_m,
			Rect2(Vector2(_center.x, _center.z), Vector2.ZERO).grow(tuning.arena_half_m + 1.0), court_rim)
	elif p_name == TOLL:
		tells.lock_ring(floor_at, tuning.toll_radius_m)
	attack_started.emit(p_name)
	Sound.play("morthis_tell", {"pitch": TELL_PITCH[p_name]})
	return true

func _tell_length() -> float:
	return _length

func _tell() -> void:
	if attack == TUG:
		if not is_instance_valid(_tugged) or _tugged.is_dead() or not _tugged.is_flung():
			_end_attack()
			_enter(State.RECOVERY)
		return
	var length := _tell_length()
	if _ticks < length:
		return
	_strike()
	var other := TOLL if attack == FINGER else FINGER
	var foot: Variant = _player_position()
	if auto_attack and not _chained and foot != null and _dice().chance(tuning.followup_chance) \
			and (other == FINGER or _toll_worth(foot)):
		_chain = other
	attack = &""
	if _chain == &"":
		_release_turn()
	_enter(State.RECOVERY)

func _strike() -> void:
	var toll := attack == TOLL
	Sound.play("morthis_toll" if toll else "swing_finish")
	if toll:
		for held: Node in strung_bodies():
			if held.is_slack() and not held.uncuttable:
				held.rise_now()
		var fx := AshCombatFx.find(self)
		if fx != null:
			fx.toll(Vector3(global_position.x, _center.y, global_position.z), tuning.toll_radius_m, global_position + Vector3.UP * 3.0)
	elif attack == FINGER:
		FingerLash.spawn(self, tells.lane_endpoints(), body.finger_point(4), body.finger_point(5))
	var foot: Variant = _player_position()
	if foot == null or not _player.has_method("receive_enemy_attack"):
		return
	if tells.contains(foot):
		_player.receive_enemy_attack({"damage": tuning.toll_damage if toll else tuning.finger_damage,
			"attacker_position": global_position, "attacker_id": stable_id, "attack": "morthis_%s" % attack})

func _release_turn() -> void:
	if _reserved and is_instance_valid(_director):
		_director.reserved_threats = maxi(_director.reserved_threats - 1, 0)
	_reserved = false

func _end_attack() -> void:
	attack = &""
	_chain = &""
	_rest = 0.0
	_waited = 0.0
	tells.clear()
	_release_turn()

func _cancel_attack() -> void:
	_end_attack()

# ---- being fought ------------------------------------------------------------

func _on_hit(event: Dictionary) -> void:
	var issen := String(event.get("style_event", "")).begins_with("issen")
	body.flinch()
	AshHitSpark.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), Vector3.UP, Color.WHITE if issen else Color(1.0, 0.9, 0.4), 36 if issen else 20, 7.0)
	AshDamageNumber.spawn(get_parent(), global_position + Vector3(0, 3.6, 0), float(event.get("damage", 0.0)), issen,
		Color(1, 1, 1, 1) if issen else Color(0, 0, 0, 0), issen)
	_bar.set_health(receiver.health / maxf(receiver.max_health, 0.001))
	hit_taken.emit(self, event)

## Once per swing: the blow meets the strings.
func _on_refused(payload: Dictionary) -> void:
	var instance := int(payload.get("attack_instance", -2))
	if instance == _refused_instance or state == State.SUBDUED:
		return
	_refused_instance = instance
	body.refuse(get_parent(), global_position)

func _present() -> void:
	body.present(self, _ticks)
