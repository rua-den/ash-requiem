extends AshAssassin
## VII's optional mini-boss (R05-05, PROVISIONAL): a knife that does not just leave after its lunge. It turns and throws
## an ash bolt after Kane, so the recovery worth punishing comes only after the bolt. Hits do not stop a wind-up (Issen
## and a perfect guard do), and a run of them braces it. Health and brace: watch_knife_tuning.tres. Bolt:
## watch_knife_bolt.tres.

const Mini := preload("res://game/campaign/optional/mini_bosses/mini_boss.gd")

@export var bolt: AshCasterTuning
@export var size := 1.15

var _casting := false

func _ready() -> void:
	super._ready()
	Mini.dress(self, _look, model, "WATCH KNIFE", size)

func is_casting() -> bool:
	return _casting

func _end_attack() -> void:
	super._end_attack()
	_casting = false

func _physics_process(delta: float) -> void:
	var before := state
	super._physics_process(delta)
	if before == State.ACTIVE and state == State.RECOVERY and not _casting and _player_position() != null:
		_begin_cast()

func _begin_cast() -> void:
	_begin_windup()
	_casting = true
	_windup_len = AshDifficulty.windup(bolt.windup_seconds)
	last_windup_seconds = _windup_len

## The bolt leaves where the blade would have.
func _begin_lunge() -> void:
	if not _casting:
		super._begin_lunge()
		return
	state = State.ACTIVE
	_timer = 0.0
	_lunge_hit_done = true
	_lunge_left = 0.0
	var front := -global_transform.basis.z
	front.y = 0.0
	front = front.normalized()
	AshCasterBolt.spawn(get_parent(), self, _player, global_position + front * 0.6, front, bolt, _arena_radius)
	last_attack_result = "fired"

func _attack_tag() -> String:
	return "strike_1" if _casting else super._attack_tag()

## As a caster's: only the windup threatens, and the bolt is its own once loosed.
func get_threat() -> Dictionary:
	if not _casting:
		return super.get_threat()
	var out := {"threatening": false, "seconds_to_strike": -1.0, "in_cue": false, "unblockable": false, "ranged": true,
		"position": global_position}
	if state == State.WINDUP:
		var secs := maxf(_windup_len - _timer, 0.0)
		out["threatening"] = true
		out["seconds_to_strike"] = secs
		out["in_cue"] = secs <= tuning.cue_seconds
	return out

func committed_blows() -> Array[float]:
	if not _casting:
		return super.committed_blows()
	var out: Array[float] = []
	if state == State.WINDUP:
		out.append(_windup_len - _timer)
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
