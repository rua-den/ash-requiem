extends AshElite
signal stone(body:Node3D)
signal submitted_crown(body:Node3D)
const S:=preload("res://game/campaign/throne/logic/throne_plan.gd")
const Guarded:=preload("res://game/campaign/throne/boss/crown_receiver.gd")
const Look:=preload("res://game/campaign/throne/art/malachar_look.gd")
const BossContact := preload("res://game/campaign/feedback/boss_contact.gd")
var winged:=false
var open:=false
var submitted:=false
var transferring:=false
func _ready()->void:
	super._ready()
	get_node("/root/AudioDirector").bind_hit_source(self)
	Look.dress(self)
	_phase(0)
func _phase(kind:int)->void:
	Look.phase(self,kind)
func bind_city(city:Node3D)->void: Look.bind_city(self,city)
func _physics_process(delta:float)->void:
	if submitted or transferring: return
	if not winged:
		super._physics_process(delta)
		if receiver.health<=Guarded.stone_health() and not transferring:
			transferring=true
			_end_attack()
			if _director!=null: _director.unregister(self)
			stone.emit(self)
		return
	if receiver.has_pending_reactions(): receiver.drain_reactions(_wing_contact)
	if submitted: return
	var goal:=S.THRONE_CENTER
	global_position=global_position.move_toward(goal,delta*7.6)
	var towards:Vector3=(_player.motor.global_position-global_position)*Vector3(1,0,1)
	if not towards.is_zero_approx(): _face(towards.normalized(),delta)
	_apply_visuals()
func _on_hit(event:Dictionary)->void:
	# The stock elite's broken-posture bonus is applied after receiver acceptance.
	# Keep that human phase's multiplier but never let it consume the stone phase
	# or report a premature death (including the immediate Issen return path).
	super._on_hit(event)
	if not winged and receiver.health<Guarded.stone_health():
		receiver.health=Guarded.stone_health()
		_update_hp_bar()
func set_wings()->void:
	_end_attack()
	state=State.RECOVERY
	transferring=false
	winged=true
	open=false
	receiver.health=Guarded.stone_health()
	# A cold wings checkpoint also uses this transition: read the authoritative HP.
	_update_hp_bar()
	# The stone phase has only the local ward opening. Do not present the
	# human duel's static posture row as an attainable break during wings.
	if _look.bar!=null and _look.bar._rows.size()>1:
		_look.bar._rows[1].hide()
	if _director!=null: _director.unregister(self)
	_phase(1)
func set_window(value:bool)->void:
	# Prior real contact wins on the closing edge; a valid last strike does not evaporate.
	if receiver.has_pending_reactions() and winged: receiver.drain_reactions(_wing_contact)
	if submitted: return
	open=value
	state=State.RECOVERY
func _wing_contact(hit: Dictionary) -> void:
	# Only accepted queued damage reaches this hook; refused hits cannot move the readout.
	if submitted:
		return
	_update_hp_bar()
	BossContact.present(self, global_position + Vector3.UP * 1.4, receiver, hit)
	if winged and receiver.reaction_is_fatal():
		_die()
func _die()->void:
	if not winged or not open or submitted: return
	give_crown()
	submitted_crown.emit(self)
func give_crown()->void:
	submitted=true
	transferring=false
	open=false
	alive=false
	_end_attack()
	if _director!=null: _director.unregister(self)
	receiver.enabled=false
	hurtbox.collision_layer=0
	set_physics_process(false)
	# A surrendered king remains in the world, not in combat. The native shared
	# bar otherwise updates its visibility in _process even on a stopped actor.
	if _look.bar!=null:
		_look.bar.set_dead()
		_look.bar.set_process(false)
		_look.bar.hide()
	if _look.stagger_label!=null: _look.stagger_label.hide()
	if _look.armor_label!=null: _look.armor_label.hide()
	_phase(2)
