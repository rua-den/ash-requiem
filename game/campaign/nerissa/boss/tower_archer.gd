extends AshGrunt
## One held arrow, a fixed lane and actual projectile contact. During a recorded
## echo the route holds the next shot, never letting both cut off the escape lane.
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
var hold_next: Callable
const TEMPO := preload("res://game/campaign/nerissa/boss/archer_tempo.tres")
var _wait := 0.0
var _following := false
var _rhythm: AshBossRhythm
var _arrow_rules: AshGardenArrowDef
var shots := 0
var arrow: AshGardenArrow

func _ready() -> void:
	super._ready()
	_arrow_rules = ARROW.duplicate()
	_arrow_rules.damage *= TEMPO.damage_scale
	_reseed()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	shots = 0
	_reseed()

func _reseed() -> void:
	_rhythm = AshBossRhythm.new(52)
	_following = false
	_wait = _rhythm.ticks(TEMPO.first_shot_ticks.x, TEMPO.first_shot_ticks.y)

## How long this draw is held and how long until the next one. A held release hangs longer before it flies;
## sometimes a second arrow follows as soon as the first is gone, never a third.
func _plan_shot() -> Vector2i:
	var held := roundi(_arrow_rules.blink_ticks)
	if _rhythm.chance(TEMPO.hold_chance):
		held += _rhythm.ticks(TEMPO.hold_ticks.x, TEMPO.hold_ticks.y)
	var rest := _rhythm.ticks(TEMPO.rest_ticks.x, TEMPO.rest_ticks.y)
	_following = not _following and _rhythm.chance(TEMPO.follow_chance)
	if _following:
		rest = roundi(TEMPO.follow_beat_seconds * 60.0)
	return Vector2i(held, rest)

func _physics_process(delta: float) -> void:
	if state not in [State.APPROACH, State.CLOSE]:
		super._physics_process(delta)
		return
	var step := _step_prologue(delta)
	if step < 0.0 or state not in [State.APPROACH, State.CLOSE] or not is_instance_valid(_player) or _player.is_dead():
		return
	var at: Vector3 = _player.motor.global_position
	var offset := (at-global_position) * Vector3(1,0,1)
	_face(offset.normalized(),step)
	_wait -= AshGardenClock.ticks(step)
	if _wait <= 0 and offset.length() <= ARROW.range_m and not (hold_next.is_valid() and hold_next.call()) and not is_instance_valid(arrow):
		arrow = AshGardenArrow.spawn(get_parent(),_arrow_rules,global_position+Vector3.UP*ARROW.height_m,offset,_player,self)
		var plan := _plan_shot()
		arrow.hold(AshDifficulty.windup_ticks(plan.x)) # the hang is her telegraph
		shots += 1
		_wait = plan.y
	_apply_visuals()

func _die() -> void:
	if is_instance_valid(arrow):
		arrow.clear()
	super._die()
