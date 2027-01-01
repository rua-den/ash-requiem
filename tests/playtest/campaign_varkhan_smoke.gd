extends SceneTree
## Isolated runtime fixture. Real player, physics melee queries, stock hit/AI/death and pool.
## This is not a full campaign playthrough or a Windows / real-time performance assessment.
const BOSS := preload("res://game/campaign/maps/map_two_boss.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const HERO := preload("res://game/player/player_combat.tscn")
const SWING := preload("res://game/weapons/katana/actions/heavy_sweep.tres")
const KIT := preload("res://game/campaign/maps/map_two_boss.gd")
var fails := 0
var checks := 0
var death_count := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", msg)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Highest point of the posed body and crown, CPU-skinned, in metres above the boss origin. The sword and the
## hands holding it are left out: a raised blade is not part of the body.
func _posed_top(boss: Node3D, clip: String, fraction: float) -> float:
	var model: AshEnemyModel = boss.model
	var skeleton := model.skeleton
	model.animator.pose_layer.cancel()
	model.animation_player.play(clip)
	model.animation_player.seek(model.animation_player.get_animation(clip).length * fraction, true)
	model.animation_player.pause()
	skeleton.force_update_all_bone_transforms()
	var top := -INF
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.skin == null:
			if String(mi.name).begins_with("CrownTine"):
				var attach := mi.get_parent() as BoneAttachment3D
				var xf := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(attach.bone_name)) * mi.transform
				top = maxf(top, (xf * mi.get_aabb()).end.y)
			continue
		var binds: Array[Transform3D] = []
		var held: Array[bool] = []
		for b in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(b)
			if bone < 0:
				bone = skeleton.find_bone(mi.skin.get_bind_name(b))
			binds.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * mi.skin.get_bind_pose(b))
			var bone_name := skeleton.get_bone_name(bone).get_slice("_", 0)
			held.append(bone_name in ["hand", "thumb", "index", "middle", "ring", "pinky"])
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / vertices.size()
			for i in vertices.size():
				var point := Vector3.ZERO
				var best := i * per
				for j in range(i * per, (i + 1) * per):
					point += (binds[bones[j]] * vertices[i]) * weights[j]
					if weights[j] > weights[best]:
						best = j
				if not held[bones[best]]:
					top = maxf(top, point.y)
	return top - boss.global_position.y

func _run() -> void:
	PlaytestSession.fixed_seed = 27 # one fixed set of Varkhan's rolls
	var stage := Node3D.new()
	root.add_child(stage)
	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(35,0.5,35)
	floor_col.shape = floor_box
	floor_col.position.y = -0.25
	floor_body.add_child(floor_col)
	stage.add_child(floor_body)
	var hero = HERO.instantiate()
	stage.add_child(hero)
	hero.motor.global_position = Vector3(0,0.02,1.65)
	var director := AshGruntDirector.new()
	stage.add_child(director)
	var pool := AshEnemyPool.new(stage)
	pool.prewarm(BOSS,1)
	pool.prewarm(ELITE,1)
	var boss = pool.acquire(BOSS)
	var plain: AshElite = pool.acquire(ELITE)
	boss.unpark(Vector3.ZERO)
	boss.setup(hero, director, 723,12.0)
	plain.unpark(Vector3(7,0,7))
	plain.setup(null,null,724,12.0)
	await _frames(4)
	_check(boss is AshElite and boss.is_in_group(&"campaign_boss") and boss.get_meta(&"campaign_boss_id")==&"varkhan" and boss.is_targetable(), "Varkhan is a real targetable campaign Elite")
	_check(boss.model.model_scale > plain.model.model_scale*1.15 and is_equal_approx(boss.receiver.health,700.0) and is_equal_approx(plain.receiver.health,300.0),"1.17x stock elite model scale (2.1x Kane) / 700 HP; Lab stock remains 300 HP")
	_check(boss.hurtbox.get_node("CollisionShape3D").shape is CapsuleShape3D and plain.hurtbox.get_node("CollisionShape3D").shape is SphereShape3D and not plain.is_in_group(&"campaign_boss"),"separate capsule and stock sphere, no shared pool/shape mutation")
	var crown := (boss.model.skeleton as Skeleton3D).find_child("CrownTine0",true,false) as MeshInstance3D
	var plate := (boss.model.skeleton as Skeleton3D).find_child("Body",true,false) as MeshInstance3D
	_check(crown!=null and crown.get_parent() is BoneAttachment3D and crown.global_position.y>3.6 and plate!=null and plate.skin!=null and crown.get_active_material(0) is ShaderMaterial,"crown horns and skinned armor follow animated skeleton and share the death shader")
	_check(boss.nameplate.text.contains("VARKHAN") and boss.nameplate.visible and boss.nameplate.position.y>4.4 and boss._look.bar.position.y>4.0,"boss name and posture/HP are above the body")
	var volume := boss.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
	var capsule := volume.shape as CapsuleShape3D
	var shape_top: float = volume.global_position.y - boss.global_position.y + capsule.height * 0.5
	var idle_top := _posed_top(boss, "Idle", 0.0)
	_check(absf(shape_top - idle_top) <= 0.2, "hurt capsule top %.2f m matches the posed idle model %.2f m" % [shape_top, idle_top])
	var attack_top := 0.0
	for spec: Array in AshEnemyAnimator.MELEE_ATTACKS.values():
		for fraction: float in [0.0, float(spec[1]), float(spec[2])]:
			attack_top = maxf(attack_top, _posed_top(boss, spec[0], fraction))
	_check(absf(shape_top - attack_top) <= 0.2, "and the tallest attack pose %.2f m" % attack_top)
	_check(absf(shape_top - capsule.height) <= 0.01, "hurt capsule bottom rests on the floor")
	boss.model.reset_pose()
	var space := stage.get_world_3d().direct_space_state
	for height in [0.3,0.9,2.65,3.9,4.55,6.0]:
		var params := PhysicsRayQueryParameters3D.create(Vector3(-2,height,0),Vector3(2,height,0),16)
		params.collide_with_areas = true
		params.collide_with_bodies = false
		var hit := space.intersect_ray(params)
		_check((hit.get("collider")==boss.hurtbox) == (height<shape_top), "Jolt hurt-volume ray at %.2f m: %s" %[height,"hits" if not hit.is_empty() else "clear"])
	# J is the stock light binding. Feed the input collector, not the hit receiver or an attack callback.
	var hp_before_key: float = boss.receiver.health
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_J
		key.physical_keycode = KEY_J
		key.pressed = pressed
		hero.collector.accept_input_event(key)
		await physics_frame
	await _frames(27)
	_check(boss.receiver.health < hp_before_key and String(boss.receiver.last_event.get("style_event","")).contains("light"),"real J key / ActionRunner / default Vesper hit the boss: HP %.1f -> %.1f" %[hp_before_key,boss.receiver.health])
	var saw_windup := false
	var saw_sweep := false
	var saw_recovery := false
	var hp_start: float = hero.health
	var hp_full: float = hero.health
	var landed_before := 0
	# The sweep comes in no set order: keep Kane standing until it does.
	for i in 900:
		await physics_frame
		if boss.last_kind != "sweep":
			hero.health = hp_full
			landed_before = boss.attacks_landed
		if boss.last_kind == "sweep" and boss.state == AshGrunt.State.WINDUP:
			saw_windup = boss.get_threat().unblockable
		saw_sweep = saw_sweep or (boss.attacks_landed>landed_before and boss.last_kind=="sweep")
		if boss.state == AshGrunt.State.RECOVERY and boss.last_kind == "sweep":
			saw_recovery = true
		if saw_recovery and saw_sweep:
			break
	_check(saw_windup and boss.get_node_or_null("BellSweepBoundary") == null,"native AI winds up the unblockable bell sweep without a floor boundary")
	_check(saw_sweep and hero.health<hp_start,"real stock player receives boss swing: HP %.1f -> %.1f" %[hp_start,hero.health])
	_check(saw_recovery and absf(boss._recovery_len()-1.65*0.75)<=8.0/60.0+0.001,"the punish window is a quarter shorter, about 1.24 s (%.2f)" % boss._recovery_len())
	# Isolate contact at exact distances. Miss/hit route still calls the real player receiver.
	await _frames(40)
	var edge_hit_hp: float = hero.health
	boss._kind = "sweep"
	boss._strike_at(boss.global_position + Vector3.BACK*4.10,4.10,1.0,2.6,-2.0,true)
	_check(is_equal_approx(hero.health,edge_hit_hp),"strictly outside sweep reach actually misses")
	boss._strike_at(boss.global_position + Vector3.BACK*4.00,4.00,1.0,2.6,-2.0,true)
	_check(hero.health<edge_hit_hp,"just inside sweep reach actually hits")
	# Tally normal authored katana hits through the same Jolt MeleeHitbox.step_hit routine the player
	# uses; only sample origins/timing are fixture-controlled, no receiver damage/kill injection.
	boss.setup(null,null,723,12.0)
	boss.died.connect(func(_who): death_count += 1)
	var register: MeleeHitbox = hero.melee_hitbox
	register.feedback_enabled = false
	var pre_sweep_hits: int = boss.receiver.hit_count
	var landed := 0
	var saw_break := false
	for i in 60:
		var origin: Vector3 = boss.global_position + Vector3(0,0.9,2.5)
		var events := register.step_hit(SWING, {"elapsed_seconds":0.30,"instance_id":8171+i},origin,Vector3.FORWARD,space)
		if not events.is_empty():
			landed += 1
		await _frames(8)
		saw_break = saw_break or boss.is_broken()
		if boss.is_dead():
			break
	_check(landed>0 and boss.receiver.hit_count==landed+pre_sweep_hits,"real Katana sweep queries accepted %d player hits" % landed)
	_check(saw_break, "normal weapon hits earn a posture break")
	_check(is_zero_approx(boss.receiver.health) and boss.is_dead() and death_count==1 and boss.hurtbox.collision_layer==0 and not boss.is_targetable(),"real HP reaches zero, single died signal, no remaining hurtbox or lock target")
	await _frames(65)
	_check(pool.free_count(BOSS)==1 and pool.free_count(ELITE)==0,"defeated boss returns only to the dedicated pool")
	var again = pool.acquire(BOSS)
	again.unpark(Vector3(2,0,2))
	again.setup(null,null,725,12.0)
	_check(again==boss and is_equal_approx(again.receiver.health,700) and again.receiver.hit_count==0 and again.nameplate.visible and not again.get_threat().threatening,"repeat encounter restores 700 HP, visible name and no attack in progress")
	KIT.configure(again)
	_check(again.find_children("VarkhanNameplate","Label3D",true,false).size()==1 and again.model.skeleton.find_children("CrownTine0","MeshInstance3D",true,false).size()==1,"repeated configure does not duplicate regalia or HUD")
	stage.queue_free()
	await _frames(4)
	# Runtime keeps detached VFX in pools for the whole game. End this stand-alone test process cleanly.
	for free_list: Array in AshHitSpark._pool.values():
		for spark in free_list:
			if is_instance_valid(spark) and not spark.is_inside_tree():
				spark.free()
	AshHitSpark._pool.clear()
	for burst in AshBurst._pool:
		if is_instance_valid(burst) and not burst.is_inside_tree():
			burst.free()
	AshBurst._pool.clear()
	print("CAMPAIGN_VARKHAN_SMOKE ",checks-fails,"/",checks," passed")
	quit(0 if fails==0 else 1)
