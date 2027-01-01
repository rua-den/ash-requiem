extends AshElite
## The elite kit with rolled choice and timing, shared by the campaign bosses of IV, V and VI.
## Without a tempo (set before _ready) this is a plain elite.
const Tempo := preload("res://game/campaign/bragor/boss/tempo.gd")

var tempo: Tempo
var rhythm_salt := 0
var _rhythm: AshBossRhythm
var _rest := 0.0
var _gap := 0.0
var _hold := 0.0
## The combo swing the hold lands on; a sweep or lunge is always swing 1.
var _held_swing := 1
var _follow := ""
var _following := false

func _ready() -> void:
	super._ready()
	attack_telegraphed.connect(_hold_swing)
	_reseed()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_reseed()

## A reused body rolls from the start again, so a seeded retry repeats.
func _reseed() -> void:
	_rhythm = AshBossRhythm.new(rhythm_salt) if tempo != null else null
	_rest = 0.0
	_hold = 0.0
	_held_swing = 1
	_follow = ""
	_following = false
	if tempo != null:
		_gap = _roll_rest()

func _roll_rest() -> float:
	return _rhythm.ticks(tempo.rest_ticks.x, tempo.rest_ticks.y) / 60.0

## Close-range attacks this boss chooses between; a repeat entry weighs it heavier.
func _close_attacks() -> Array:
	return ["combo", "combo", "sweep"]

## Attack kind -> the attack that sometimes follows it.
func _follow_ups() -> Dictionary:
	return {}

func _approach(delta: float, dir: Vector3, dist: float) -> Vector3:
	if tempo == null:
		return super._approach(delta, dir, dist)
	var move := Vector3.ZERO
	if dist > COMBO_START_RANGE:
		move = dir * WALK_SPEED
	elif dist < 1.4:
		move = -dir * 0.8
	_rest += delta
	var near := dist <= 3.2
	var due := _rest >= _gap and (near or dist > LUNGE_MIN_DIST)
	if due or (near and _rest >= _gap * 0.6 and _player_in_recovery()):
		# The rolled rest replaces the director's fixed per-body cooldown; its other turn rules still hold.
		if _director != null:
			_director.end_cooldown(self)
		if _director == null or _director.request_token(self):
			_has_token = _director != null
			_close_time = 0.0
			state = State.CLOSE
			_pick_kind(dist)
	return move

func _pick_kind(dist: float) -> void:
	if tempo == null:
		super._pick_kind(dist)
		return
	_kind = "lunge" if dist > LUNGE_MIN_DIST else String(_rhythm.pick(_close_attacks()))

func _begin_windup(kind: String) -> void:
	if tempo != null:
		_hold = 0.0
		_held_swing = 1
		if _rhythm.chance(tempo.hold_chance):
			_hold = _rhythm.ticks(tempo.hold_ticks.x, tempo.hold_ticks.y) / 60.0
			_held_swing = COMBO_HITS if kind == "combo" else 1
		_follow = String(_follow_ups().get(kind, "")) if not _following and _rhythm.chance(tempo.follow_chance) else ""
		_gap = _roll_rest()
	super._begin_windup(kind)

## Every windup, the combo's later swings included, announces itself here.
func _hold_swing(_body: Node, _seconds: float) -> void:
	if _hold > 0.0 and _combo_idx == _held_swing:
		_windup_len += _hold
		last_windup_seconds = _windup_len

func _end_attack() -> void:
	super._end_attack()
	_follow = ""
	_rest = 0.0

func _recovery_len() -> float:
	return tempo.recovery_seconds if tempo != null else super._recovery_len()

func _strike_at(target: Variant, dist: float, dmg: float, reach: float, cone_dot: float, unblockable: bool) -> void:
	super._strike_at(target, dist, dmg * (tempo.damage_scale if tempo != null else 1.0), reach, cone_dot, unblockable)

func _physics_process(delta: float) -> void:
	if not _follow.is_empty() and state == State.RECOVERY and _timer + delta >= tempo.follow_beat_seconds \
			and not receiver.has_pending_reactions() and not receiver.is_feedback_held():
		_start_follow()
	super._physics_process(delta)

## Out of reach means no second attack: the recovery runs its full length instead.
func _start_follow() -> void:
	var kind := _follow
	_follow = ""
	var target: Variant = _player_position()
	if target == null or _player.is_dead():
		return
	var offset: Vector3 = (target as Vector3) - global_position
	offset.y = 0.0
	if offset.length() > tempo.follow_reach:
		return
	if not offset.is_zero_approx():
		rotation.y = atan2(-offset.x, -offset.z)
	_following = true
	_begin_windup(kind)
	_following = false
