extends Node3D
## Six palm models, arranged as three pairs. During pressure exactly one pair
## comes down, the others stay in their rests. Every dangerous footprint is fixed
## before descent and tested against the physical palms.
const Palm := preload("res://game/campaign/azrakar/boss/palm.gd")
const Floor := preload("res://game/campaign/azrakar/route/abyss_floor.gd")
const Plan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Form:=preload("res://game/campaign/azrakar/art/stone_hands.gd")
enum Kind { REST, PILLARS, SLAB, FIGHT, MERCY }
const Tuning:=preload("res://game/campaign/azrakar/boss/keeper_tuning.gd")
const PRINT_HALF := 0.90
## The authored beat of the pillar crossing; the fight rolls its own rest, hang, return and second blow.
const WAIT := 25.0
const LIFT := 47.0
const FALL := 25.0
const HELD := 19.0
const RETURN := 34.0
var kind := Kind.REST
var hands: Array[Palm]=[]
var links: Array[MeshInstance3D]=[]
var pair := 0
var cycle := 0
var strikes := 0
var time := 0.0
var center := Vector3.ZERO
var warning := false
var slab_open := false
var _player:Node
var _keeper:Node3D
var _did_hit := false
var _seed := 0
var _rhythm: AshBossRhythm
var _wait := WAIT
var _lift := LIFT
var _hover := 0.0
var _fall := FALL
var _held := HELD
var _return := RETURN
var _follow := false
var _from: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
func build(player:Node,seed_value:int)->void:
	_player=player
	_seed=seed_value
	for i in 6:
		var h:=Palm.new()
		add_child(h)
		h.build(-1 if i%2==0 else 1)
		hands.append(h)
		for piece in 2:
			var segment:=Form.arm_piece(piece)
			add_child(segment)
			links.append(segment)
	zone(Kind.REST,Vector3.ZERO)
func zone(next:Kind,origin:Vector3,keeper:Node3D=null)->void:
	kind=next
	_keeper=keeper
	center=origin
	cycle=0
	time=0
	pair=posmod(_seed,3)
	warning=false
	slab_open=false
	visible=kind!=Kind.REST
	if kind==Kind.FIGHT:
		_rhythm=AshBossRhythm.new(Tuning.SALT)
		pair=_rhythm.pick([0,1,2])
	_roll()
	for i in 6:
		hands[i].rise(_rest(i))
		hands[i].model.visible=true
	_link_all()
func _side(i:int)->float: return -1.0 if i%2==0 else 1.0
## [heel, tip] of palm `k` (0 or 1) in the fixed pillar crossing around `origin`. Each palm covers every point
## within PRINT_HALF of that line.
static func pillar_print(origin:Vector3,k:int)->Array[Vector3]:
	var heel:=origin+Vector3(-2.2+2.6*k,0,0.85)
	return [heel,heel+Vector3(0,0,-2.6)]
func _rest(i:int)->Vector3:
	var p:=floori(i/2.0)
	if kind in [Kind.FIGHT,Kind.MERCY]:
		return center+Vector3(_side(i)*(2.3+0.45*p),3.8-1.04*p,0.6+0.75*p)
	return center+Vector3(_side(i)*(5.6+0.22*p),2.5+0.31*p,-1.4+1.4*p)
func _origin(i:int)->Vector3:
	if is_instance_valid(_keeper): return _keeper.arm_root(floori(i/2.0),int(_side(i)))
	return _rest(i)+Vector3(_side(i)*0.7,1.55,-0.6)
func _link_all()->void:
	for i in 6:
		var a:=_origin(i)
		var b:=hands[i].model.position
		var elbow:=a.lerp(b,0.52)+Vector3(_side(i)*0.47,0.62,-0.27)
		_stretch(links[i*2],a,elbow,0.33)
		_stretch(links[i*2+1],elbow,b,0.26)
func _stretch(beam:Node3D,a:Vector3,b:Vector3,w:float)->void:
	var d:=b-a
	beam.position=(a+b)*0.5
	if d.length()>0.0001: beam.basis=Basis.looking_at(d.normalized(),Vector3.RIGHT if absf(d.normalized().y)>0.97 else Vector3.UP).scaled_local(Vector3(w,w,d.length()))

func advance(delta:float)->void:
	if kind in [Kind.REST,Kind.MERCY]: return
	var ticks:=AshGardenClock.ticks(delta)
	time+=ticks
	if kind==Kind.SLAB:
		# The two physical palms part at the slab in a quiet, non-damaging demonstration.
		var spread:=1.0-cos(fposmod(time,180.0)/180.0*TAU)
		for k in 2:
			hands[k].model.position=center+Vector3(_side(k)*(0.48+spread*1.11),1.20,-0.75)
		slab_open=spread>1.05
		_link_all()
		return
	if not warning:
		if time < _wait: return
		_aim()
	var height:=5.3
	var raised:=_wait+_lift
	var falls:=raised+_hover
	var lands:=falls+_fall
	var holds:=lands+_held
	if time < raised:
		var amount:=clampf((time-_wait)/_lift,0,1)
		for k in 2:
			var h:=hands[pair*2+k]
			h.model.position=_from[k].lerp(h.heel+Vector3.UP*height,amount)
	elif time < falls:
		for k in 2: hands[pair*2+k].fall(height)
	elif time < lands:
		for k in 2: hands[pair*2+k].fall(lerpf(height,0.28,pow((time-falls)/_fall,1.8)))
	elif time < holds:
		for k in 2: hands[pair*2+k].fall(0.28)
		if not _did_hit:
			_did_hit=true
			strikes+=1
			var at:Vector3=_player.motor.global_position
			for k in 2:
				var h:=hands[pair*2+k]
				if at.y<1.72 and h.contains(at):
					_player.receive_enemy_attack({"damage":Tuning.PALM_DAMAGE if kind==Kind.FIGHT else 8.0,"attack":"azrakar_paired_palm","attacker_position":h.heel,"attacker_id":101000+pair})
					break
	elif _follow:
		# The second blow lifts from where the first landed and takes a new, visible aim.
		_follow=false
		_hover=0
		_lift=AshDifficulty.windup_ticks(Tuning.FOLLOW_LIFT)
		time=_wait
		_aim()
	elif time < holds+_return:
		for k in 2:
			var h:=hands[pair*2+k]
			h.model.position=(h.heel+Vector3.UP*0.28).lerp(_rest(pair*2+k),clampf((time-holds)/_return,0,1))
	else:
		for k in 2: hands[pair*2+k].rise(_rest(pair*2+k))
		cycle+=1
		pair=_rhythm.pick([0,1,2]) if kind==Kind.FIGHT else (pair+1)%3
		time=0
		warning=false
		_roll()
	_link_all()

## The next cycle's beat. Only the fight rolls dice and answers to the difficulty; the crossing is road, not boss.
func _roll()->void:
	var fight:=kind==Kind.FIGHT
	_wait=_rhythm.ticks(Tuning.WAIT_LOW,Tuning.WAIT_HIGH) if fight else WAIT
	_lift=AshDifficulty.windup_ticks(LIFT) if fight else LIFT
	_hover=AshDifficulty.windup_extra(_rhythm.ticks(Tuning.HOVER_LOW,Tuning.HOVER_HIGH)) if fight and _rhythm.chance(Tuning.HOVER_CHANCE) else 0.0
	_fall=AshDifficulty.windup_extra(FALL) if fight else FALL
	_held=AshDifficulty.recovery(HELD) if fight else HELD
	_return=AshDifficulty.recovery(Tuning.RETURN) if fight else RETURN
	_follow=fight and _rhythm.chance(Tuning.FOLLOW_CHANCE)

## Fix this blow's two footprints before the palms come down.
func _aim()->void:
	warning=true
	_did_hit=false
	var foot:Vector3=_player.motor.global_position
	foot.y=0
	var mirror:=-1.0 if kind==Kind.FIGHT and _rhythm.chance(0.5) else 1.0
	for k in 2:
		var i:=pair*2+k
		var print_line:=pillar_print(center,k)
		var heel:=print_line[0]
		var tip:=print_line[1]
		if kind==Kind.FIGHT:
			heel=foot+Vector3((-0.6 if k==0 else 2.25)*mirror,0,0.68)
			tip=heel+Vector3(0.72 if k==0 else -0.35,0,-2.30)
		_from[k]=hands[i].model.position
		hands[i].aim(heel,tip,PRINT_HALF)

## True just before and just after a blow lands (the route keeps subtitles off it).
func striking()->bool:
	var falls:=_wait+_lift+_hover
	return warning and time>=falls-14.0 and time<=falls+_fall+7.0

func mercy_hand(side: int) -> Palm:
	return hands[4 if side < 0 else 5]

func mercy_aim(side:int)->void:
	for i in 6: hands[i].rise(_rest(i))
	var h := mercy_hand(side)
	h.aim(Plan.impact_point(side),Plan.soldier_point(side),1.18)
	h.fall(4.85)
	_link_all()
func mercy_height(side:int,height:float)->void:
	mercy_hand(side).fall(height)
	_link_all()
