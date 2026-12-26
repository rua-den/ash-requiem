extends AshGrunt
## One held arrow, a fixed lane and actual projectile contact. During a recorded
## echo the route holds the next shot, never letting both cut off the escape lane.
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
var hold_next: Callable
var _wait := 65.0
var shots := 0
var arrow: AshGardenArrow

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
		arrow = AshGardenArrow.spawn(get_parent(),ARROW,global_position+Vector3.UP*ARROW.height_m,offset,_player,self)
		arrow.hold(ARROW.blink_ticks)
		shots += 1
		_wait = 115.0
	_apply_visuals()

func _die() -> void:
	if is_instance_valid(arrow):
		arrow.clear()
	super._die()
