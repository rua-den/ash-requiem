extends Node3D
## A distinct, unarmed soldier and a falling hand, not a second boss. A meaningful
## fresh guard must begin in the supporting footprint and remain until he walks free.
signal escaped
signal braced
signal saved
const S:=preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Field:=preload("res://game/campaign/azrakar/boss/pairs.gd")
const AbyssLook:=preload("res://game/campaign/azrakar/art/abyss_look.gd")
const Floor:=preload("res://game/campaign/azrakar/route/abyss_floor.gd")
const Figures := preload("res://game/campaign/azrakar/art/mercy_figures.gd")
const SOLDIER:=preload("res://game/enemy/models/baked/guard.scn")
const WARNING_TICKS:=236.0
const BRACE_TICKS:=18.0
const SHELTER_TICKS:=44.0
const COVER_RADIUS := 1.09
enum State { IDLE, FALLING, MISSED, SUPPORTING, SAFE }
var state:=State.IDLE
var soldier:Node3D
var guard:Node3D
var weapon:Node3D
var trail:Node3D
var side:=1
var attempts:=0
var misses:=0
var hold:=0.0
var elapsed:=0.0
var _previous:=false
var _fresh:=false
var _seed:=0
var _field:Field
var _player:Node
var _companion:AshCompanionKagari
var _motion:AnimationPlayer

func setup(player:Node,field:Field,her:AshCompanionKagari,seed_value:int)->void:
	_player=player
	_field=field
	_companion=her
	_seed=seed_value
	soldier=SOLDIER.instantiate() as Node3D
	soldier.name="UnarmedSoldier"
	add_child(soldier)
	soldier.scale=Vector3.ONE*0.91
	AbyssLook.dress_soldier(soldier)
	_motion=soldier.find_child("AnimationPlayer",true,false)
	_motion.play("Kneel")
	_motion.seek(0.7,true)
	weapon=Node3D.new()
	weapon.name="DiscardedSoldiersSword"
	add_child(weapon)
	Floor.box(weapon,Vector3(0,0.075,0),Vector3(0.13,0.11,0.92),Color("9b9991"))
	Floor.box(weapon,Vector3(0,0.10,0.43),Vector3(0.36,0.09,0.07),Color("766954"))
	trail=Node3D.new()
	trail.name="OpenEscapeLane"
	add_child(trail)
	for i in 4: Floor.box(trail,Vector3(0,0.038,i*0.45),Vector3(0.36,0.04,0.28),Color("9c937e"))
	guard=Node3D.new()
	guard.name = "PalmBraceFootprint"
	add_child(guard)
	Figures.brace_marks(guard, COVER_RADIUS)
	hide()

func begin()->void:
	show()
	attempts+=1
		# Keep this same man and same suspended moment across every local retry.
	state=State.FALLING
	elapsed=0
	hold=0
	_previous=bool(_player.collector.get_held(&"guard"))
	_fresh=false
	_field.mercy_aim(side)
	soldier.position=S.soldier_point(side)
	soldier.rotation.y=PI
	_motion.play("Kneel")
	_motion.seek(0.74,true)
	weapon.position=soldier.position+Vector3(side*0.72,0,0.57)
	weapon.rotation.y=side*0.7
	guard.position=S.cover_point(side)
	guard.rotation.y=AshGardenShape.yaw_of((S.soldier_point(side)-S.impact_point(side)).normalized())
	trail.position=S.escape_point(side)

func _inside()->bool:
	var foot:Vector3=_player.motor.global_position
	var centre:=S.cover_point(side)
	return Vector2(foot.x-centre.x,foot.z-centre.z).length()<=COVER_RADIUS and _player.motor.is_on_floor() and not _player.is_dodging() and not _player.is_dead()
func advance(delta:float)->void:
	if state in [State.IDLE,State.SAFE]: return
	var ticks:=AshGardenClock.ticks(delta)
	elapsed+=ticks
	var pressed:bool=_player.is_guarding()
	var raw_down:=bool(_player.collector.get_held(&"guard"))
	if state==State.MISSED:
		if elapsed>=55: begin()
		return
	if state==State.SUPPORTING:
		if not pressed or not _inside():
			_motion.pause()
			_miss()
			return
		var p:=clampf(elapsed/SHELTER_TICKS,0,1)
		soldier.position=S.soldier_point(side).lerp(S.soldier_point(side)+Vector3(side*1.25,0,2.75),p)
		_field.mercy_height(side,1.68+0.14*p)
		if p>=1.0:
			state=State.SAFE
			guard.hide()
			saved.emit()
		return
	if raw_down and not _previous: _fresh=_inside()
	_previous=raw_down
	if pressed and _fresh and _inside(): hold+=ticks
	else:
		hold=0
		if not raw_down or not _inside(): _fresh=false
	_field.mercy_height(side,lerpf(4.85,1.55,pow(clampf(elapsed/WARNING_TICKS,0,1),1.65)))
	if elapsed>=WARNING_TICKS:
		if hold>=BRACE_TICKS:
			state=State.SUPPORTING
			elapsed=0
			_motion.play("Walk")
			soldier.rotation.y=atan2(side*1.25,2.75)
			braced.emit()
		else: _miss()
func _miss()->void:
	misses+=1
	state=State.MISSED
	elapsed=0
	_field.mercy_height(side,1.48) # freeze before contact, no injury sequence
	escaped.emit()
