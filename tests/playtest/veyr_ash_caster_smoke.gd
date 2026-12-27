extends SmokeBase
const Field := preload("res://game/campaign/veyr/encounter_field.gd")
const Pilot := preload("res://game/campaign/veyr/art/ash_caster.tscn")
const Stock := preload("res://game/enemy/caster/caster.tscn")
const Looks := preload("res://game/enemy/models/looks/caster_looks.tres")
const Run := preload("res://game/campaign/veyr/logic/run.gd")

func _run() -> void:
	var selected: Array[String] = []
	var stock_c: Array[String] = []
	var scoped := true
	for map_id: int in [1,2]:
		for group: String in Run.DATA.groups_on_map(map_id):
			for actor: Dictionary in Run.DATA.actor_list(group):
				var key: String = Field.scene_key(group, actor.kind)
				if key == Field.CASTER_PILOT:
					selected.append(actor.id)
					scoped = scoped and actor.kind == "C"
				elif actor.kind == "C":
					stock_c.append(actor.id)
					scoped = scoped and key == "C"
				elif actor.kind == "G":
					scoped = scoped and key == Field.WATCH
				else:
					scoped = scoped and key == actor.kind
	_check(scoped and selected == ["Veyr.A1.01","Veyr.A2.03","Veyr.A4.02","Veyr.05a.01","Veyr.05c.03","Veyr.05e.02","Veyr.K.03"]
		and stock_c.is_empty(),
		"all seven exact authored C IDs use the reviewed local skeleton, all 28 G and non-C unchanged")
	_check(Field.scene_key("future","C")=="C" and Field.scene_key("A1","G")=="G"
		and Field.SCENES.C==Stock.resource_path and Field.PREWARM==["A","S","H"]
		and not Field.PREWARM.has(Field.CASTER_PILOT), "no future, other-kind, stock scene or field pool policy change")
	# Separate actor parents each repeat the original look counter from its own zero.
	var stock_parent := Node3D.new()
	var pilot_parent := Node3D.new()
	root.add_child(stock_parent); root.add_child(pilot_parent)
	var seen: Array[int]=[]
	var stock_actors: Array[AshCaster]=[]
	for i in 2:
		var stock := Stock.instantiate() as AshCaster
		var pilot := Pilot.instantiate() as AshCaster
		stock_parent.add_child(stock);stock.set_physics_process(false)
		pilot_parent.add_child(pilot);pilot.set_physics_process(false)
		stock_actors.append(stock)
		var original := stock.model
		var changed := pilot.model
		var index: int = Looks.looks.find(changed.look)
		seen.append(index)
		_check(original.looks==Looks and changed.looks==Looks and original.look==changed.look
			and original.tint==changed.tint and original.eye_color==changed.eye_color and original.desaturation==changed.desaturation
			and original.model==changed.model and original.main_hand==changed.main_hand and original.off_hand==changed.off_hand
			and changed.rig==AshEnemyAnimator.RIG_KAYKIT and changed.clip_set==&"caster"
			and changed.animation_player.has_animation(&"Spellcast_Shoot"),
			"both native caster looks/mesh/staff/clip and shader tints retained (look %d)" % index)
		var original_body := original.skeleton.get_node("Body") as MeshInstance3D
		var changed_body := changed.skeleton.get_node("Body") as MeshInstance3D
		var a: Skin = original_body.skin
		var b: Skin = changed_body.skin
		var head_id := changed.skeleton.find_bone("head")
		var hand_id := changed.skeleton.find_bone("handslot.r")
		var unchanged:=a!=b and a.get_bind_count()==b.get_bind_count() and original_body.mesh==changed_body.mesh
		var changed_heads:=0
		var right_binds:=0
		for j in a.get_bind_count():
			var name1:=a.get_bind_name(j)
			var bind_bone:=a.get_bind_bone(j)
			var is_head:=name1==&"head" or bind_bone==head_id
			var is_right:=name1==&"handslot.r" or bind_bone==hand_id
			unchanged=unchanged and name1==b.get_bind_name(j) and bind_bone==b.get_bind_bone(j)
			var expected:Transform3D=a.get_bind_pose(j)
			if is_head:
				changed_heads+=1
				expected=Transform3D(Basis.from_scale(Vector3.ONE*0.62))*expected
			if is_right:right_binds+=1
			unchanged=unchanged and b.get_bind_pose(j).is_equal_approx(expected)
		_check(unchanged and changed_heads==1 and right_binds>0
			and is_equal_approx(original.head_scale,1.0) and is_equal_approx(changed.head_scale,0.62),
			"copied local Skin only head bind scaled, exact shared mesh and unchanged staff/other binds (look %d)" % index)
		var eyes_same:=true
		var eyes:=0
		for n:MeshInstance3D in changed.skeleton.find_children("*","MeshInstance3D",false,false):
			if String(n.name).contains("Eyes"):
				eyes+=1;eyes_same=eyes_same and n.skin==b
		_check(eyes_same and eyes>0,"eyes remain on same local resized skin (look %d)"%index)
		var ah:=stock.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
		var bh:=pilot.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
		_check(pilot.tuning==stock.tuning and pilot.receiver.get_script()==stock.receiver.get_script()
			and pilot.receiver.max_health==stock.receiver.max_health and pilot.receiver.health==stock.receiver.health
			and pilot.receiver.team_id==stock.receiver.team_id and ah.shape==bh.shape
			and stock.hurtbox.position==pilot.hurtbox.position and stock.hurtbox.collision_layer==pilot.hurtbox.collision_layer
			and stock.hurtbox.collision_mask==pilot.hurtbox.collision_mask
			and stock.state==pilot.state and stock.attacks_started==pilot.attacks_started and stock.bolts_fired==pilot.bolts_fired,
			"identical original caster tuning/HP/receiver/collision and initial state (look %d)"%index)
		_check(is_equal_approx(pilot.tuning.windup_seconds,.9) and is_equal_approx(pilot.tuning.cue_seconds,.2)
			and is_equal_approx(pilot.tuning.aim_lock_fraction,.55) and is_equal_approx(pilot.tuning.active_seconds,.1)
			and is_equal_approx(pilot.tuning.bolt_speed,8.5) and is_equal_approx(pilot.tuning.bolt_radius,.55)
			and is_equal_approx(pilot.tuning.damage,14.0) and is_equal_approx(AshCasterBolt.HEIGHT,1.1),
			"original exact attack window, lock, cue, damage, speed, radius and bolt height (look %d)"%index)
	_check(seen==[0,1],"both distinct original authored looks tested; not replaced or forced in gameplay")
	# The local pilot scene uses its own pool key. Shared stock C remains head 1.
	var pool_parent := Node3D.new()
	root.add_child(pool_parent)
	var pool := AshEnemyPool.new(pool_parent)
	pool.prewarm(Stock,1)
	var c := pool.acquire(Pilot) as AshCaster
	var original_c := pool.acquire(Stock) as AshCaster
	_check(c.scene_file_path==Pilot.resource_path and original_c.scene_file_path==Stock.resource_path
		and is_equal_approx(c.model.head_scale,.62) and is_equal_approx(original_c.model.head_scale,1.0),
		"separate stock and pilot caster PackedScene pool keys")
	c.recycler.call(c)
	var recycled:=pool.acquire(Pilot) as AshCaster
	_check(recycled==c and is_equal_approx(recycled.model.head_scale,.62)
		and is_equal_approx(original_c.model.head_scale,1.0) and pool.free_count(Stock)==0,
		"pool recycle preserves local head scale and never leaks it to stock caster")
	_finish("VEYR_ASH_CASTER")
