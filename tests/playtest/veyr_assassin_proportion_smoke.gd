extends SmokeBase
## Native field/pool and Skin binding fixture (not an organic combat route).
## Both A actors on Map I must reuse its original single stock prewarmed body.
const Field := preload("res://game/campaign/veyr/encounter_field.gd")
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const Stock := preload("res://game/enemy/assassin/assassin.tscn")
const Tuning := preload("res://game/enemy/assassin/assassin_tuning.tres")
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
var j: Journey
var path: String
var old_path: String
var source_skin: Skin
var original_binds: Array[Dictionary] = []
var original_mesh: Mesh
var original_materials: Array
var original_pose: Transform3D

func _run() -> void:
	IsolatedUserConfig.begin("veyr_assassin_proportion")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 41
	PlaytestSession.intro_seen = true
	path = "user://veyr-assassin-proportion-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	old_path = VeyrChapter.save_path
	VeyrChapter.save_path = path
	var state := Run.new(path)
	_check(state.start_new() and state.complete_opening(),"isolated Veyr opening fixture")
	for group: String in ["01a","01b","02a","02b","A1","A2","B1","B2"]:
		_seed_group(state,group)
	_check(state.group_state("A3")=="ready" and state.group_state("B3")=="ready","both authored A groups ready from completed prerequisite fixture")
	_check(Field.SCENES.A==Stock.resource_path and Field.PREWARM==["A","S","H"] and Field.scene_key("future","A")=="A","stock A scene, original map prewarm and future-kind fallback")
	var ids: Array[String] = []
	for group: String in Run.DATA.groups:
		for actor: Dictionary in Run.DATA.actor_list(group):
			if actor.kind=="A":
				ids.append(actor.id)
				_check(Field.scene_key(group,actor.kind)=="A","same exact stock pool key: " + String(actor.id))
	ids.sort()
	_check(ids==["Veyr.05c.02","Veyr.A3.02","Veyr.B3.02"],"all three authored A identities unchanged")
	VeyrChapter.run=state
	await _arrive(VeyrChapter.MAP_ONE_SCENE)
	var first: AshAssassin = _parked()
	_check(first!=null,"one original Map I stock A already parked")
	if first==null:
		await _cleanup()
		return
	_remember(first)
	var initial_hash: String = FileAccess.get_sha256(path)
	await j.enter("B3")
	var b: AshAssassin = await _actor("Veyr.B3.02")
	_check(b == first and _same_body(b) and _exact_skin(b, 1.0), "registered B3 first uses the original full-size prewarmed body")
	await _retreat("B3")
	await j.enter("A3")
	var a: AshAssassin = await _actor("Veyr.A3.02")
	_check(a == first and a == b and j.arena._pool.free_count(Stock) == 0 and _same_body(a) and _exact_skin(a, 0.62),
		"registered A3 reuses B3's full-size body and scales only the head bind, retaining mesh/material/rig/gear/receiver")
	var first_skin: Skin = _body(a).skin if a!=null else null
	_check(first_skin != null and first_skin != source_skin and FileAccess.get_sha256(path) == initial_hash,
		"copied Skin belongs to the model and B3 retreat followed by A3 spawn leaves save bytes intact")
	await _retreat("A3")
	await j.enter("A3")
	a=await _actor("Veyr.A3.02")
	_check(a==first and _same_body(a) and _exact_skin(a,.62),"actual A3 retreat/re-entry resizes the same body exactly once relative to original Skin")
	_check(FileAccess.get_sha256(path)==initial_hash,"repeated actual A3 spawn and retreat write no credit")
	await _kill_active("A3")
	_check(j.arena._pool.free_count(Stock)==1 and state.has_soul_credit("Veyr.A3.02"),"ordinary accepted defeat and dissolve return A3 to original stock pool")
	await j.enter("B3")
	b = await _actor("Veyr.B3.02")
	_check(b==first and _same_body(b) and _exact_skin(b,1.0) and _body(b).skin==source_skin,"authored B3 actually reuses A3's body, restores original exact shared Skin and retains combat/visual identity")
	await _retreat("B3")
	await j.enter("B3")
	b=await _actor("Veyr.B3.02")
	_check(b==first and _same_body(b) and _exact_skin(b,1.0),"B3 retry stays full-size with same stock pool body")
	await _kill_active("B3")
	await Journey.cleanup(self)
	# Map II prerequisites are just a save fixture; the native map scene and
	# real field spawn still decide the 05c actor's appearance independently.
	for group: String in ["A4","04a","04b"]:
		_seed_group(state,group)
	_check(state.operate_court_winch(),"fixture opens original court winch")
	_seed_group(state,"04c")
	_check(state.change_map(2),"fixture enters original map II")
	for group: String in ["05a","05b"]:
		_seed_group(state,group)
	_check(state.stop_machine(),"fixture stops original machine")
	await _arrive(VeyrChapter.MAP_TWO_SCENE)
	var second: AshAssassin = _parked()
	_check(second!=null,"one original Map II stock A already parked")
	if second!=null:
		_remember(second)
		await j.enter("05c")
		var c: AshAssassin = await _actor("Veyr.05c.02")
		_check(c==second and _same_body(c) and _exact_skin(c,1.0),"actual 05c remains stock full-head on its own map pool")
		await _retreat("05c")
		await j.enter("05c")
		c=await _actor("Veyr.05c.02")
		_check(c==second and _same_body(c) and _exact_skin(c,1.0),"Map II same-body retry retains stock head scale")
	# Direct stock scene (Lab's resource), independently from all campaign field
	# hooks, retains its original default. No shared Skin has been modified.
	var lab := Stock.instantiate() as AshAssassin
	root.add_child(lab)
	lab.set_physics_process(false)
	_check(_exact_skin(lab,1.0) and _body(lab).mesh==original_mesh,"independent stock/ Lab scene stays original full head and shared mesh")
	lab.free()
	await _cleanup()

func _seed_group(state: Run, group: String) -> void:
	_check(state.activate(group),"prerequisite fixture activates " + group)
	for actor: Dictionary in state.actors(group):
		_check(state.register_spawn(actor.id,state.active_attempt),"prerequisite fixture registers " + String(actor.id))
		_check(bool(state.record_death(actor.id,state.active_attempt).accepted),"prerequisite fixture credits " + String(actor.id))

func _arrive(scene: String) -> void:
	change_scene_to_file(scene)
	await scene_changed
	await _frames(5)
	j=Journey.new(self,current_scene,_check)

func _parked() -> AshAssassin:
	_check(j.arena._pool.free_count(Stock)==1,"exactly one stock A prewarmed per native map")
	for node: Node in j.arena._pool._all:
		if node is AshAssassin:
			return node as AshAssassin
	return null

func _body(actor: AshAssassin) -> MeshInstance3D:
	return actor.model.skeleton.get_node("Body") as MeshInstance3D

func _remember(actor: AshAssassin) -> void:
	var body := _body(actor)
	source_skin=body.skin
	# Record bind values before the first spawn and keep them through both maps.
	if original_binds.is_empty() and source_skin != null:
		for i: int in source_skin.get_bind_count():
			original_binds.append({
				"name": source_skin.get_bind_name(i),
				"bone": source_skin.get_bind_bone(i),
				"pose": source_skin.get_bind_pose(i),
			})
	original_mesh=body.mesh
	original_pose=actor.model.visual.transform
	original_materials=actor.model.body_materials.duplicate()
	_check(_exact_skin(actor,1.0),"unmodified prewarmed original Skin and eyes")

func _actor(id: String) -> AshAssassin:
	for i: int in 120:
		for enemy: Node in j.arena.grunts:
			if enemy.get_meta(&"veyr_actor","")==id:
				return enemy as AshAssassin
		await physics_frame
	_check(false,"native field did not spawn " + id)
	return null

func _same_body(actor: AshAssassin) -> bool:
	if actor==null:
		return false
	var model: AshEnemyModel = actor.model
	var hurt := actor.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
	var t := actor.tuning as AshAssassinTuning
	return actor.scene_file_path==Stock.resource_path and j.arena._pool.is_pooled(actor) and _body(actor).mesh==original_mesh and model.body_materials==original_materials \
		and model.visual.transform.is_equal_approx(original_pose) and model.model.resource_path.ends_with("Skeleton_Rogue.glb") and model.main_hand.resource_path.ends_with("Skeleton_Blade.gltf") and model.off_hand==null \
		and model.rig==AshEnemyAnimator.RIG_KAYKIT and model.clip_set==&"assassin" and t==Tuning \
		and is_equal_approx(t.windup_seconds,.6) and is_equal_approx(t.cue_seconds,.2) and is_equal_approx(t.lunge_distance,4.5) and is_equal_approx(t.lunge_half_width,.6) and is_equal_approx(t.attack_damage,16.0) \
		and actor.telegraph.get_script()==preload("res://game/vfx/attack_telegraph.gd") and actor.hurtbox.position.is_equal_approx(Vector3(0,.9,0)) and is_equal_approx((hurt.shape as SphereShape3D).radius,.5) \
		and actor.receiver.team_id==2 and is_equal_approx(actor.receiver.max_health,40.0) and is_equal_approx(actor.receiver.health,40.0)

func _exact_skin(actor: AshAssassin, factor: float) -> bool:
	if actor == null or source_skin == null:
		return false
	var model: AshEnemyModel = actor.model
	var skin: Skin = _body(actor).skin
	if skin == null or not is_equal_approx(model.head_scale, factor):
		return false
	if skin.get_bind_count() != original_binds.size() or source_skin.get_bind_count() != original_binds.size():
		return false
	if is_equal_approx(factor,1.0) and skin!=source_skin:
		return false
	if not is_equal_approx(factor,1.0) and skin==source_skin:
		return false
	var count: int = 0
	var head: int = model.skeleton.find_bone("head")
	for i: int in original_binds.size():
		var original: Dictionary = original_binds[i]
		var bone_name: StringName = original.name
		var bone: int = original.bone
		var pose: Transform3D = original.pose
		if source_skin.get_bind_name(i) != bone_name or source_skin.get_bind_bone(i) != bone \
				or not source_skin.get_bind_pose(i).is_equal_approx(pose):
			return false
		if skin.get_bind_name(i) != bone_name or skin.get_bind_bone(i) != bone:
			return false
		if bone_name == &"head" or bone == head:
			pose = Transform3D(Basis.from_scale(Vector3.ONE * factor)) * pose
			count += 1
		if not skin.get_bind_pose(i).is_equal_approx(pose):
			return false
	var eyes: int = 0
	for n: MeshInstance3D in model.skeleton.find_children("*","MeshInstance3D",false,false):
		if String(n.name).contains("Eyes"):
			eyes+=1
			if n.skin!=skin:
				return false
	return count==1 and eyes>0

func _retreat(group: String) -> void:
	# Crossing alone preserves the actor. Explicit cancellation still recycles it.
	await j.at(group,Vector3.BACK*8.0)
	await _frames(5)
	_check(j.route.run.active_group == group and j.arena._pool.free_count(Stock) == 0, "walk-away keeps original A: " + group)
	j.route.field.retreat()
	_check(j.route.run.active_group.is_empty() and j.arena.grunts.is_empty() and j.arena._pool.free_count(Stock)==1,"explicit reset parks original A: " + group)

func _kill_active(group: String) -> void:
	for i: int in 360:
		for enemy: Node in j.arena.grunts.duplicate():
			var hp := enemy.get_node("HitReceiver") as HitReceiver
			if hp.health>0.0:
				hp.apply_damage({"damage":9999.0,"style_event":"issen_true"})
		if j.route.run.cleared_groups.has(group) and j.arena._pool.free_count(Stock)==1:
			break
		await physics_frame
	_check(j.route.run.cleared_groups.has(group) and j.arena._pool.free_count(Stock)==1,"receiver defeat clears group and recycles A: " + group)

func _cleanup() -> void:
	await Journey.cleanup(self)
	VeyrChapter.reset_opening()
	VeyrChapter.save_path=old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	PlaytestSession.mode=PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed=-1
	IsolatedUserConfig.end()
	_finish("VEYR_ASSASSIN_PROPORTION_SMOKE")
