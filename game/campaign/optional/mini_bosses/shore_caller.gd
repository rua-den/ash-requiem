extends AshCaster
## V's optional mini-boss (R05-05, PROVISIONAL): a caster whose one shot leaves three wide, so the answer is the gap
## between two bolts, the guard or a jump. Hits do not stop a shot it has started (Issen does), and a run of them
## braces it. Health and shot: shore_caller_tuning.tres. The rest: shore_caller.tscn.

const Mini := preload("res://game/campaign/optional/mini_bosses/mini_boss.gd")

## Degrees between the middle bolt and each outer one.
@export var spread_degrees := 22.0
@export var brace_after_hits := 3
@export var brace_seconds := 2.0
## Seconds without a flinch that start the count over.
@export var flinch_reset_seconds := 1.0
@export var size := 1.15

var _flinches := 0
var _flinch_gap := 0.0
var _brace_left := 0.0

func _ready() -> void:
	super._ready()
	Mini.dress(self, _look, model, "SHORE CALLER", size)

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_flinches = 0
	_brace_left = 0.0

func is_braced() -> bool:
	return _brace_left > 0.0

func _physics_process(delta: float) -> void:
	_flinch_gap += delta
	_brace_left = maxf(_brace_left - delta, 0.0)
	super._physics_process(delta)

func _on_hit(event: Dictionary) -> void:
	if Mini.holds(event, state == State.WINDUP or _brace_left > 0.0):
		_on_armored_hit(event)
		if state != State.DEAD and status != null:
			status.on_hit(event)
		return
	super._on_hit(event)
	if state != State.HITSTUN:
		return
	_flinches = _flinches + 1 if _flinch_gap <= flinch_reset_seconds else 1
	_flinch_gap = 0.0
	if _flinches >= brace_after_hits:
		_flinches = 0
		_brace_left = brace_seconds
		_cooldown = 0.0
		if _director != null:
			_director.end_cooldown(self)

## The base fires the middle bolt; the two beside it leave from the same muzzle.
func _fire() -> void:
	super._fire()
	var front := -global_transform.basis.z
	front.y = 0.0
	front = front.normalized()
	for side: float in [-1.0, 1.0]:
		AshCasterBolt.spawn(get_parent(), self, _player, global_position + front * 0.6,
			front.rotated(Vector3.UP, deg_to_rad(spread_degrees * side)), tuning, _arena_radius)
