extends AshChainbearer
## VI's optional mini-boss (R05-05, PROVISIONAL): a chainbearer whose sweep comes round twice. The second is aimed again
## and has no hole in its middle, and it sweeps even when crowded: step in under the first, then jump, dodge or guard. Hits do not stop a wind-up (Issen and a perfect
## guard do), and a run of them braces it. It cannot be driven off `leash`: the bypass has no walls, and a body this
## tough would otherwise be beaten out of the place and stand down, or lead Kane on into the grove's own fight.
## Health and brace: bypass_chainer_tuning.tres. The rest: bypass_chainer.tscn.

const Mini := preload("res://game/campaign/optional/mini_bosses/mini_boss.gd")

## The second sweep: bypass_chainer_return.tres. The first is the tuning's.
@export var return_sweep: AshGardenLowArcDef
@export var size := 1.15
## Floor (x, z) it stays on. Empty: anywhere.
@export var leash := Rect2()

var _returning := false

func _ready() -> void:
	super._ready()
	Mini.dress(self, _look, model, "BYPASS CHAINER", size)

func is_returning() -> bool:
	return _returning

func _end_attack() -> void:
	super._end_attack()
	_returning = false

func _physics_process(delta: float) -> void:
	var before := state
	super._physics_process(delta)
	if before == State.ACTIVE and state == State.RECOVERY and not _returning:
		var target: Variant = _player_position()
		if target != null:
			_returning = true
			_cancel_arc()
			_begin_sweep(_flat_strike_offset(target as Vector3).normalized())

func _warn_ticks() -> float:
	return AshDifficulty.windup_ticks(return_sweep.warn_ticks) if _returning else super._warn_ticks()

func _begin_sweep(dir: Vector3) -> void:
	super._begin_sweep(dir)
	if _returning:
		_arc.def = return_sweep

## The ordinary one stands winded when crowded, which would leave this one to be beaten from inside its own chain.
func _forced() -> bool:
	return true

func _on_hit(event: Dictionary) -> void:
	if not Mini.holds(event, state == State.WINDUP or _brace_left > 0.0):
		super._on_hit(event)
		return
	_on_armored_hit(event)
	if state != State.DEAD and status != null:
		status.on_hit(event)

func _move_clamped(step: Vector3) -> void:
	super._move_clamped(step)
	if leash.has_area():
		global_position.x = clampf(global_position.x, leash.position.x, leash.end.x)
		global_position.z = clampf(global_position.z, leash.position.y, leash.end.y)

func _can_brace() -> bool:
	return tuning.brace_after_hits > 0 and not practice_dummy
