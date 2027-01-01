extends AshLancer
## VIII's optional mini-boss (R05-05, PROVISIONAL): a spear that brings the haft round low after the thrust. A sidestep
## answers the point and walks into the haft: back out of it, jump it, dodge or guard. Crowded, where an ordinary spear
## can only back away, it brings the haft round at once. Hits do not stop a wind-up (Issen
## and a perfect guard do), and a run of them braces it. Health and brace: post_captain_tuning.tres. Haft:
## post_captain_haft.tres.

const Mini := preload("res://game/campaign/optional/mini_bosses/mini_boss.gd")

@export var haft: AshGardenLowArcDef
@export var size := 1.15

var _sweeping := false

func _ready() -> void:
	super._ready()
	Mini.dress(self, _look, model, "POST CAPTAIN", size)

func is_sweeping() -> bool:
	return _sweeping

func _end_attack() -> void:
	super._end_attack()
	_sweeping = false

func _physics_process(delta: float) -> void:
	var before := state
	super._physics_process(delta)
	if before == State.ACTIVE and state == State.RECOVERY and not _sweeping and _player_position() != null:
		_begin_haft()

func _locomotion(delta: float, dir: Vector3, dist: float) -> Vector3:
	if dist < _t().crowd_range and _slot_free([_haft_seconds()]) and (_has_token or _director == null or _director.request_token(self)):
		_has_token = _director != null
		if dir.length_squared() > 0.0001:
			rotation.y = atan2(-dir.x, -dir.z)
		_retreat_left = 0.0
		_begin_haft()
		return Vector3.ZERO
	return super._locomotion(delta, dir, dist)

func _haft_seconds() -> float:
	return AshDifficulty.windup_ticks(haft.warn_ticks) / AshGardenClock.PER_SECOND

func _begin_haft() -> void:
	state = State.WINDUP
	_timer = 0.0
	_locked = false
	_sweeping = true
	_windup_len = _haft_seconds()
	last_windup_seconds = _windup_len
	attacks_started += 1
	attack_telegraphed.emit(self, _windup_len)

## The haft strikes on the tick its windup ends, from where the body stands and along its locked heading.
func _begin_thrust(target: Variant) -> void:
	if not _sweeping:
		super._begin_thrust(target)
		return
	state = State.ACTIVE
	_timer = 0.0
	_hit_done = true
	var arc := AshGardenLowArc.spawn(get_parent(), haft, global_position, -global_transform.basis.z, _player, self, 0.0)
	arc.auto_step = false
	arc.step(0.0)
	last_attack_result = arc.outcome
	arc.cancel()
	if last_attack_result == "hit":
		attacks_landed += 1
	elif last_attack_result == "perfect_guard":
		stagger(tuning.perfect_guard_stagger)

func _attack_tag() -> String:
	return "sweep" if _sweeping else super._attack_tag()

func strike_contains(target_position: Vector3) -> bool:
	if not _sweeping:
		return super.strike_contains(target_position)
	return AshGardenShape.sector_contains(target_position, global_position, -global_transform.basis.z,
		haft.inner_radius_m, haft.outer_radius_m, haft.angle_degrees * 0.5)

func get_threat() -> Dictionary:
	if not _sweeping:
		return super.get_threat()
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "position": global_position}
	var target: Variant = _player_position()
	if state != State.WINDUP or target == null or not strike_contains(target as Vector3):
		return out
	var secs := maxf(_windup_len - _timer, 0.0)
	out["threatening"] = true
	out["seconds_to_strike"] = secs
	out["in_cue"] = secs <= tuning.cue_seconds
	return out

func _on_hit(event: Dictionary) -> void:
	if not Mini.holds(event, state == State.WINDUP or _brace_left > 0.0):
		super._on_hit(event)
		return
	_on_armored_hit(event)
	if state != State.DEAD and status != null:
		status.on_hit(event)

func _can_brace() -> bool:
	return tuning.brace_after_hits > 0 and not practice_dummy
