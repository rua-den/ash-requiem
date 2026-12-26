extends AshElite
## Azrakar stands above the paired palms. They own the strikes. The existing receiver
## is his sole vitality authority; reaching zero releases his weapon, never the seal.
signal surrendered(body: Node3D)
const Look := preload("res://game/campaign/azrakar/art/azrakar_look.gd")
var yielded := false

func _ready() -> void:
	super._ready()
	Look.dress(self)
func _physics_process(_delta: float) -> void:
	if yielded: return
	if receiver.has_pending_reactions(): receiver.drain_reactions(_received)
	if not yielded: _apply_visuals()
func arm_root(pair:int,side:int)->Vector3:
	return Look.arm_origin(self,pair,side)

func bind_stave(palm:Node3D)->void: Look.bind_stave(self,palm)

func _received(_event: Dictionary) -> void:
	_update_hp_bar() # Read the existing receiver; ignored contacts have no reaction to draw.
	if receiver.health <= 0 and not yielded: _die()
func _die() -> void:
	if yielded: return
	drop_weapon()
	surrendered.emit(self)
func drop_weapon() -> void:
	yielded = true
	alive = false
	_end_attack()
	if _director != null: _director.unregister(self)
	receiver.enabled = false
	hurtbox.collision_layer = 0
	state = State.RECOVERY
	set_physics_process(false)
	Look.set_yielded(self,true)
