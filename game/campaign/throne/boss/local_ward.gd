extends Node3D
## One Kagari ward per volley. Only shards over its actual disc hang in midair.
## Reaching the center alone does not win: carry movement through it, then hit the real
## opened body. The cold outside pulse still strikes a Kane who skips the shelter.
signal opened
signal closed
const S:=preload("res://game/campaign/throne/logic/throne_plan.gd")
const Floor:=preload("res://game/campaign/throne/route/city_floor.gd")
const RADIUS:=1.72
const EDGE_SLOP:=0.12 # Ignore small edge/sideways steps when resolving a retreat.
const CYCLE_TICKS:=264.0
const OPEN_TICKS:=138.0
const Tuning:=preload("res://game/campaign/throne/boss/malachar_tuning.gd")
var center:=Vector3.ZERO
var running:=false
var window:=false
var age:=0.0
var cycle:=0
var failures:=0
var suspended:=0
var outside_impacts:=0
var endured:=0
var openings:=0
var _inside_walk:=0.0
var _visited:=false
var _seed:=0
var _last:=Vector3.ZERO
var _push:=0.0
## The backdraft's next rolled beat and the late feather's tick (-1: none).
var _rhythm:AshBossRhythm
var _press:=0.0
var _late:=-1.0
var _shown:Node3D
var _shade:Node3D
var _hero:Node
var _her:Node3D
var _shards:Array[Dictionary]=[]
func setup(player:Node,her:Node3D,seed_value:int)->void:
	_hero=player
	_her=her
	_seed=seed_value
	_shown=Node3D.new()
	_shown.name="SingleLocalWard"
	add_child(_shown)
	var mat:=AshGardenShape.material(Color("c8bbaa"),1)
	_shown.add_child(AshGardenShape.instance(AshGardenShape.band_mesh(RADIUS-0.09,RADIUS+0.055,0,360),mat,0.058))
	# A three-dimensional arch and a coarse silver lace, visible without glow.
	for plane in 2:
		for i in 8:
			var a:=PI*i/8
			var b:=PI*(i+1)/8
			var p:=Vector3(cos(a)*RADIUS,sin(a)*2.3,0)
			var q:=Vector3(cos(b)*RADIUS,sin(b)*2.3,0)
			if plane==1:
				p=Vector3(0,p.y,p.x)
				q=Vector3(0,q.y,q.x)
			var beam:=Floor.box(_shown,(p+q)*0.5,Vector3.ONE,Color("c2bac2"))
			var d:=q-p
			beam.basis=Basis.looking_at(d.normalized(),Vector3.FORWARD).scaled_local(Vector3(0.038,0.038,d.length()))
	_shown.hide()
	_shade=Node3D.new()
	_shade.name="EnduranceAtKanesShoulder"
	var host:Node3D=player.motor
	for sk:Skeleton3D in player.find_children("*","Skeleton3D",true,false):
		for bone:StringName in [&"spine_03",&"spine",&"chest"]:
			if sk.find_bone(bone)>=0:
				var seat:=BoneAttachment3D.new()
				seat.bone_name=bone
				sk.add_child(seat)
				host=seat
				break
		if host!=player.motor: break
	host.add_child(_shade)
	_shade.position=Vector3(-0.22,0.28,0.10) if host!=player.motor else Vector3(-0.32,0.60,0.10)
	# Broken horn, shoulder and a short trailing outline; never a second armed fighter.
	Floor.box(_shade,Vector3.ZERO,Vector3(0.33,0.41,0.19),Color("615962"))
	for n:int in [-1,1]:
		var horn:=Floor.box(_shade,Vector3(n*0.18,0.23,0),Vector3(0.08,0.13 if n==-1 else 0.30,0.09),Color("b39f91"))
		horn.rotation.z=-n*0.40
	Floor.box(_shade,Vector3(-0.17,-0.23,0.08),Vector3(0.38,0.15,0.22),Color("776871"))
	_shade.hide()
func start()->void:
	running=true
	cycle=0
	_rhythm=AshBossRhythm.new(Tuning.WARD_SALT)
	_begin()
func _begin()->void:
	_clear_shards()
	age=0
	window=false
	_inside_walk=0
	_visited=false
	_push=0
	_press=AshDifficulty.windup_ticks(_rhythm.ticks(Tuning.PRESS_LOW,Tuning.PRESS_HIGH))
	_late=_rhythm.ticks(Tuning.LATE_LOW,Tuning.LATE_HIGH) if _rhythm.chance(Tuning.LATE_CHANCE) else -1.0
	center=S.ward_point(posmod(_seed+cycle,3))
	_last=_hero.motor.global_position
	_shown.position=center
	_shown.show()
	_shade.hide()
	_her.offer_ward(center+Vector3(-1.35,0,0.87),center)
	_shard(center,0) # this stone hangs; the other, simultaneously visible one does not.
	_shard(S.OUTSIDE_FALL,0)
	var player_at:Vector3=_hero.motor.global_position*Vector3(1,0,1)
	if _flat(player_at,center)>RADIUS+0.4: _shard(player_at,AshDifficulty.windup_extra(_rhythm.ticks(Tuning.STONE_WAIT_LOW,Tuning.STONE_WAIT_HIGH)))
func _shard(at:Vector3,wait:float)->void:
	var body:=Node3D.new()
	add_child(body)
	var shard:=Floor.box(body,Vector3.ZERO,Vector3(0.27,0.93,0.17),Color("bcaea5"))
	shard.rotation.z=0.35
	body.position=at+Vector3.UP*5.7
	_shards.append({"body":body,"at":at,"y":5.7,"wait":wait,"frozen":false,"fallen":false})
func _advance_rocks(ticks:float)->void:
	for shot:Dictionary in _shards:
		if shot.fallen or shot.frozen: continue
		shot.wait-=ticks
		if shot.wait>0: continue
		shot.y=maxf(0.18,float(shot.y)-0.090*ticks/AshDifficulty.windup_extra(1.0)) # the fall is the feather's telegraph
		if _flat(shot.at,center)<=RADIUS and shot.y<=2.30:
			shot.frozen=true
			shot.y=2.30
			suspended+=1
		elif shot.y<=0.18:
			shot.fallen=true
			outside_impacts+=1
			var foot:Vector3=_hero.motor.global_position
			if _flat(foot,shot.at)<=0.69 and foot.y<1.9:
				_hero.receive_enemy_attack({"damage":10.0*Tuning.DAMAGE,"attacker_position":shot.at,"attacker_id":111005,"attack":"stone_feather"})
		shot.body.position=shot.at+Vector3.UP*float(shot.y)
func advance(delta:float)->void:
	if not running: return
	var ticks:=AshGardenClock.ticks(delta)
	age+=ticks
	_advance_rocks(ticks)
	if window:
		if age>=AshDifficulty.recovery(OPEN_TICKS):
			closed.emit()
			if not running: return
			failures+=1
			cycle+=1
			_begin()
		return
	if _late>=0 and age>=_late:
		_late=-1.0
		_shard(_hero.motor.global_position*Vector3(1,0,1),0)
	var foot:Vector3=_hero.motor.global_position
	var from_center:Vector3=(foot-center)*Vector3(1,0,1)
	var radius:float=from_center.length()
	if radius>RADIUS+EDGE_SLOP and from_center.dot(center.direction_to(S.THRONE_CENTER)) < -EDGE_SLOP:
		# Back outside on the approach bank: neither a partial nor a completed
		# sheltered walk can be carried around the disc. Re-entry is immediate.
		_inside_walk=0.0
		_visited=false
	if radius<=RADIUS and _hero.motor.is_on_floor() and not _hero.is_dodging():
		_inside_walk+=minf(0.24,_flat(_last,foot))
		_visited=_inside_walk>=0.52 and _shards[0].frozen
	if _visited and _flat(foot,S.THRONE_CENTER)<=2.48 and _hero.motor.is_on_floor() and _flat(_last,foot)>0.012:
		# This particular backdraft is consciously carried through. All later hazards
		# retain normal collision and HP rules; nothing attacks on Kane's behalf.
		endured+=1
		openings+=1
		window=true
		age=0
		_shade.show()
		opened.emit()
	elif not _visited and _flat(foot,S.THRONE_CENTER)<=2.48:
		_push+=ticks
		if _push>=_press:
			_push=0.0
			_press=AshDifficulty.windup_ticks(_rhythm.ticks(Tuning.PRESS_LOW,Tuning.PRESS_HIGH))
			_hero.receive_enemy_attack({"damage":6.0*Tuning.DAMAGE,"attacker_position":S.THRONE_CENTER,"attacker_id":111006,"attack":"stone_backdraft"})
	_last=foot
	if not window and age>=CYCLE_TICKS:
		failures+=1
		cycle+=1
		_begin()
func stop()->void:
	running=false
	window=false
	_clear_shards()
	_shown.hide()
	_shade.hide()
	_her.release_ward()
func _clear_shards()->void:
	for shot:Dictionary in _shards:
		if is_instance_valid(shot.body): shot.body.queue_free()
	_shards.clear()
func _flat(a:Vector3,b:Vector3)->float: return Vector2(a.x-b.x,a.z-b.z).length()
