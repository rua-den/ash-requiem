extends "res://game/campaign/bragor/boss/tempo_elite.gd"
## One body for this entire fight. During the memory the Hurtbox and receiver are off;
## the reflection is scenery. A true step offers a short physical window, not free damage.
signal yielded(body: Node3D)
const Look := preload("res://game/campaign/nerissa/art/nerissa_look.gd")
const TEMPO := preload("res://game/campaign/nerissa/boss/nerissa_tempo.tres")
var exposed := false
var subdued := false

func _ready() -> void:
	tempo = TEMPO
	rhythm_salt = 51
	super._ready()
	Look.dress(self)

func shelter() -> void:
	# A valid strike on the last open tick must resolve before masking the body;
	# never manufacture a second rescue to settle an already fatal contact.
	if receiver.has_pending_reactions():
		receiver.drain_reactions(_on_hit)
	if subdued:
		return
	_end_attack()
	exposed = false
	receiver.enabled = false
	hurtbox.collision_layer = 0
	state = State.APPROACH
	if status != null:
		status.clear()
	set_physics_process(false)
	hide()
	Look.set_exposed(self,false)

func reveal(at: Vector3) -> void:
	if subdued:
		return
	global_position = at
	if is_instance_valid(_player):
		var toward: Vector3 = (_player.motor.global_position-at)*Vector3(1,0,1)
		if not toward.is_zero_approx(): rotation.y = atan2(-toward.x,-toward.z)
	set_meta(&"veyr_ground", at.y)
	reset_physics_interpolation()
	receiver.enabled = true
	hurtbox.collision_layer = _hurt_layer
	alive = true
	exposed = true
	state = State.RECOVERY
	_timer = 0.0
	show()
	set_physics_process(true)
	Look.set_exposed(self,true)

func _can_be_launched() -> bool:
	return false

func _die() -> void:
	if subdued or not exposed:
		return
	subdued = true
	exposed = false
	alive = false
	state = State.DEAD
	_end_attack()
	receiver.enabled = false
	if _director != null:
		_director.unregister(self)
	AshEnemyLifecycle.disable_hurtbox_for_death(hurtbox)
	set_physics_process(false)
	yielded.emit(self)
