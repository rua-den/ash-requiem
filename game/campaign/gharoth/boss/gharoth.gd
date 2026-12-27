extends AshElite
## Gharoth draws on the cart feeders in place; no hidden pool is depleted by them.
## Once the family is out, the same physical body can lunge and be subdued by Kane.
signal yielded(body: Node3D)
const Look := preload("res://game/campaign/gharoth/art/gharoth_look.gd")
var exposed := false
var subdued := false

func _ready() -> void:
	super._ready()
	Look.dress(self)

func shell(open: bool, remaining: Array[StringName]) -> void:
	exposed = open
	receiver.enabled = open
	hurtbox.collision_layer = _hurt_layer if open else 0
	set_physics_process(open)
	if open:
		state = State.RECOVERY
		_timer = 0
	else:
		_end_attack()
		if _director != null: _director.unregister(self)
	Look.feeds(self,remaining)
	Look.set_exposed(self,open)

func flow(phase: float) -> void:
	if not exposed and not subdued: Look.flow(self,phase)

func _recovery_len() -> float:
	return 1.18
func _can_be_launched() -> bool:
	return false
func _die() -> void:
	if not exposed or subdued: return
	subdued = true
	alive = false
	exposed = false
	state = State.DEAD
	_end_attack()
	receiver.enabled = false
	if _director != null: _director.unregister(self)
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	set_physics_process(false)
	yielded.emit(self)
