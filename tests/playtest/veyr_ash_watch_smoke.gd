extends SmokeBase
const Field := preload("res://game/campaign/veyr/encounter_field.gd")
const Watch := preload("res://game/campaign/veyr/art/ash_watch.tscn")
const Stock := preload("res://game/enemy/grunt.tscn")
const GUARD := preload("res://game/enemy/models/baked/guard.scn")
const SHIELD := preload("res://game/enemy/models/baked/shield.scn")
const HAMMER := preload("res://game/enemy/models/baked/hammer.scn")
const SHARED_SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")
const SHARED_HEAVY := preload("res://game/campaign/veyr/logic/heavy.tscn")
const BOSS := preload("res://game/campaign/veyr/logic/boss.tscn")
const Run := preload("res://game/campaign/veyr/logic/run.gd")

func _run() -> void:
	# Explicit authored IDs by map: fail closed if the route's roster later grows.
	var expected_ids: Dictionary = {
		1: ["Veyr.01a.01", "Veyr.01b.01", "Veyr.02a.01", "Veyr.02a.02",
			"Veyr.02b.01", "Veyr.02b.02", "Veyr.A2.01", "Veyr.A2.02",
			"Veyr.A3.01", "Veyr.A4.01", "Veyr.B2.02", "Veyr.B2.03", "Veyr.B3.01",
			"Veyr.B4.01", "Veyr.04a.01", "Veyr.04a.02", "Veyr.04a.03",
			"Veyr.04b.01", "Veyr.04b.02", "Veyr.04b.03"],
		2: ["Veyr.05b.01", "Veyr.05b.02", "Veyr.05c.01", "Veyr.05d.02",
			"Veyr.05d.03", "Veyr.05e.01", "Veyr.K.01", "Veyr.K.02"],
	}
	var scoped := true
	var unchanged_non_g := 0
	var caster_exception: Array[String] = []
	for map_id: int in [1, 2]:
		var selected: Array[String] = []
		var authored_g: Array[String] = []
		for id: String in Run.DATA.groups_on_map(map_id):
			for actor: Dictionary in Run.DATA.actor_list(id):
				var key: String = Field.scene_key(id, actor.kind)
				if actor.kind == "G":
					authored_g.append(actor.id)
					scoped = scoped and key == Field.WATCH
				elif actor.id in ["Veyr.A1.01", "Veyr.A2.03", "Veyr.A4.02", "Veyr.05a.01", "Veyr.05c.03", "Veyr.05e.02", "Veyr.K.03"]:
					# R06 approved same skeleton C rollout, independently covered in caster smoke.
					scoped = scoped and actor.kind == "C" and key == Field.CASTER_PILOT
					caster_exception.append(actor.id)
				else:
					scoped = scoped and key == actor.kind
					unchanged_non_g += int(key == actor.kind)
				if key == Field.WATCH:
					selected.append(actor.id)
		_check(selected == expected_ids[map_id] and authored_g == expected_ids[map_id],
			"map %d exact authored watch IDs (%d), no non-G replacement" % [map_id, selected.size()])
	_check(scoped and unchanged_non_g > 0 and caster_exception == ["Veyr.A1.01", "Veyr.A2.03", "Veyr.A4.02", "Veyr.05a.01", "Veyr.05c.03", "Veyr.05e.02", "Veyr.K.03"], "role selection unchanged, including exactly seven reviewed skeleton C IDs")
	_check(Field.scene_key("future_group", "G") == "G"
		and Field.scene_key("B2", "S") == "S" and Field.scene_key("future_group", "C") == "C" and Field.scene_key("K", "C") == Field.CASTER_PILOT
		and Field.scene_key("05c", "A") == "A" and Field.scene_key("04c", "H") == "H"
		and Field.scene_key("06", "V") == "V", "stable semantic keys for future and mixed roles")
	_check(Field.SCENES.G == Stock.resource_path and Field.PREWARM == ["A", "S", "H"]
		and not Field.PREWARM.has(Field.WATCH) and not Field.PREWARM.has("G"),
		"shared stock G scene, Veyr field prewarm list and watch lazy policy unchanged")
	var a := Watch.instantiate() as AshGrunt
	var b := Stock.instantiate() as AshGrunt
	root.add_child(a); a.set_physics_process(false)
	root.add_child(b); b.set_physics_process(false)
	_check(a.get_script() == b.get_script() and a.tuning == b.tuning and a.state == b.state and a.attacks_started == b.attacks_started, "identical original AI, tuning, initial state and attacks")
	var aa := a.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
	var bb := b.hurtbox.get_node("CollisionShape3D") as CollisionShape3D
	_check(a.receiver.get_script() == b.receiver.get_script() and a.receiver.team_id == b.receiver.team_id and a.receiver.health == b.receiver.health and a.receiver.max_health == b.receiver.max_health, "original HP/receiver/ordinary team")
	_check(a.hurtbox.position == b.hurtbox.position and a.hurtbox.collision_layer == b.hurtbox.collision_layer and a.hurtbox.collision_mask == b.hurtbox.collision_mask and aa.shape == bb.shape, "original hit geometry/layers")
	_check(a.model.looks == null and a.model.main_hand == null and a.model.off_hand == null,
		"G never gains a shield or extra weapon mount")
	_body_contract(a.model, GUARD, &"melee", "G")
	for role: String in ["S", "H"]:
		var shared: PackedScene = SHARED_SHIELD if role == "S" else SHARED_HEAVY
		var variant := load(Field.SCENES[role]) as PackedScene
		_check(variant != shared and variant.resource_path.begins_with("res://game/campaign/veyr/art/"),
			"%s uses a local wrapper; shared chapters keep original scenes" % role)
		var local := variant.instantiate() as AshElite
		var control := shared.instantiate() as AshElite
		root.add_child(local); local.set_physics_process(false)
		root.add_child(control); control.set_physics_process(false)
		var target := local.get_node("Hurtbox") as Area3D
		var stock := control.get_node("Hurtbox") as Area3D
		var hit := local.get_node("HitReceiver") as HitReceiver
		var stock_hit := control.get_node("HitReceiver") as HitReceiver
		_check(local.get_script() == control.get_script() and hit.get_script() == stock_hit.get_script()
			and hit.max_health == stock_hit.max_health and hit.health == stock_hit.health and hit.team_id == stock_hit.team_id
			and target.transform == stock.transform and target.collision_mask == stock.collision_mask
			and target.collision_layer == stock.collision_layer
			and (target.get_node("CollisionShape3D") as CollisionShape3D).shape == (stock.get_node("CollisionShape3D") as CollisionShape3D).shape
			and local.state == control.state and local.attacks_started == control.attacks_started,
			"%s original AI, HP, receiver, hurt geometry and starting state" % role)
		_check(local.model.model == control.model.model and local.model.model_scale == control.model.model_scale,
			"%s same rig and scale, local visual change only" % role)
		_body_contract(local.model, SHIELD if role == "S" else HAMMER, &"shield" if role == "S" else &"melee", role)
		if role == "S":
			_check(local.has_node("Body/WeirShieldPlate") and local.model.skeleton.has_node("ShieldArm")
				and local.model.animation_player.has_animation(&"Punch_Jab"), "tower plate, hand IK and bash clip remain")
		else:
			_check(local.has_node("HammerFan"), "hammer fan telegraph still exists")
	_check(Field.SCENES.V == BOSS.resource_path and Field.SCENES.A == "res://game/enemy/assassin/assassin.tscn",
		"Varkhan and existing stock skeleton Rogue were not replaced")
	# Three G actors spawn simultaneously in 04a/04b. The local pool must
	# deliver three different live bodies, then return exactly the recycled one.
	var pool := AshEnemyPool.new(root)
	pool.prewarm(Stock, 1)
	var w := pool.acquire(Watch) as AshGrunt
	var w2 := pool.acquire(Watch) as AshGrunt
	var w3 := pool.acquire(Watch) as AshGrunt
	var g := pool.acquire(Stock) as AshGrunt
	_check(w != w2 and w2 != w3 and w != w3 and pool.free_count(Watch) == 0,
		"three simultaneous watch acquires have distinct instances")
	_check(w.scene_file_path == Watch.resource_path and w2.scene_file_path == Watch.resource_path
		and w3.scene_file_path == Watch.resource_path and g.scene_file_path == Stock.resource_path
		and w.get_script() == g.get_script(), "pool isolation uses exact PackedScene keys")
	w2.recycler.call(w2)
	var again := pool.acquire(Watch) as AshGrunt
	_check(again == w2 and again != w and again != w3 and pool.free_count(Stock) == 0,
		"watch recycles only the released instance, not a current watch or stock G")
	_finish("VEYR_ASH_WATCH")


## Inspect actual model geometry rather than a resource name or tint. Human heads/cloth
## use textured surfaces. The replacement has no such surface and has actual skull-bound
## projections to each side. The weapon is still the original exact triangles in the hand.
func _body_contract(model: AshEnemyModel, donor: PackedScene, clips: StringName, role: String) -> void:
	var original := donor.instantiate()
	var src := original.find_child("Skeleton3D", true, false) as Skeleton3D
	var rig := model.skeleton
	var same_rest := rig.get_bone_count() == 65 and src.get_bone_count() == 65
	for i in mini(rig.get_bone_count(), src.get_bone_count()):
		same_rest = same_rest and rig.get_bone_name(i) == src.get_bone_name(i) and rig.get_bone_rest(i) == src.get_bone_rest(i)
	_check(same_rest and model.rig == AshEnemyAnimator.RIG_UAL and model.clip_set == clips
		and model.animation_player.has_animation(&"Sword_Attack") and model.animation_player.has_animation(&"Sword_Finishing_Cut"),
		"%s same UAL skeleton, bone rests and native attack clips" % role)
	var before := src.get_node("Body") as MeshInstance3D
	var after := rig.get_node("Body") as MeshInstance3D
	var old_weapon := _weapon_geometry(before)
	_check(not old_weapon.is_empty() and old_weapon == _weapon_geometry(after), "%s hand-held weapon triangles, pose and colors retained" % role)
	var head := rig.find_bone("Head")
	var anchor := rig.get_bone_global_rest(head).origin
	var left := false
	var right := false
	var solid := true
	var skin_names := {}
	for s in after.mesh.get_surface_count():
		var arrays := after.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var skin: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in points.size():
			var name := after.skin.get_bind_name(skin[i * 4])
			solid = solid and colors[i].a < 0.5
			if weights[i*4] > .99:
				skin_names[name] = true
				if name == &"Head":
					var off := points[i] - anchor
					left = left or (off.x < -.22 and off.y > .15)
					right = right or (off.x > .22 and off.y > .15)
	_check(after.mesh != before.mesh and solid and left and right and skin_names.size() >= 14
		and not (rig.get_node("Eyes") as MeshInstance3D).is_visible_in_tree(),
		"%s solid-art monster, no human face/outfit or eyeballs, twin skull projections, animated limbs" % role)
	_check(after.mesh.get_surface_count() == 1 and after.get_surface_override_material(0) is ShaderMaterial,
		"%s single skinned surface with the real status/hit/dissolve shader" % role)
	original.free()

## The bake gives its hand_r weapon pieces a unique rigid bind and .4 roughness.
## Use ordered triangle corners (not unused vertices), including color, UV and finish.
func _weapon_geometry(body: MeshInstance3D) -> Array:
	var result: Array = []
	for s in body.mesh.get_surface_count():
		var a := body.mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var binds: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var finish: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for f in range(0, idx.size(), 3):
			var corners: Array = []
			for n in 3:
				var i := idx[f+n]
				if body.skin.get_bind_name(binds[i*4]) != &"hand_r" or weights[i*4] < .999 or colors[i].a >= .5 or absf(finish[i].y - .4) > .001:
					break
				corners.append([pts[i], colors[i], uv[i], finish[i]])
			if corners.size() == 3:
				result.append(corners)
	return result
