extends SmokeBase
const Field := preload("res://game/campaign/veyr/encounter_field.gd")
const Watch := preload("res://game/campaign/veyr/art/ash_watch.tscn")
const Look := preload("res://game/campaign/veyr/art/ash_watch_look.gd")
const Stock := preload("res://game/enemy/grunt.tscn")
const Donor := preload("res://game/enemy/models/baked/guard.scn")
const Knight := preload("res://game/characters/models/third_party/kaykit_adventurers/Knight.glb")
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
	_check(scoped and unchanged_non_g > 0 and caster_exception == ["Veyr.A1.01", "Veyr.A2.03", "Veyr.A4.02", "Veyr.05a.01", "Veyr.05c.03", "Veyr.05e.02", "Veyr.K.03"], "every authored non-G scene unchanged except exactly seven approved C IDs")
	_check(Field.scene_key("future_group", "G") == "G"
		and Field.scene_key("B2", "S") == "S" and Field.scene_key("future_group", "C") == "C" and Field.scene_key("K", "C") == Field.CASTER_PILOT
		and Field.scene_key("05c", "A") == "A" and Field.scene_key("04c", "H") == "H"
		and Field.scene_key("06", "V") == "V", "future and non-G actors stay stock, including mixed roles")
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
	_check(a.model.model == Donor and a.model.looks == null and a.model.main_hand == null and a.model.off_hand == null and a.model.skeleton.get_bone_count() == 65, "one existing rig, no added weapon mount")
	_check(a.model.clip_set == &"melee" and a.model.rig == AshEnemyAnimator.RIG_UAL and a.model.animation_player.has_animation(&"Sword_Attack") and a.model.animation_player.has_animation(&"Sword_Finishing_Cut"), "native melee clip table, not shield/bash")
	var donor := Donor.instantiate() as Node3D
	var sk := donor.find_child("Skeleton3D",true,false) as Skeleton3D
	var knight := Knight.instantiate() as Node3D
	var shield := knight.find_child("Round_Shield",true,false) as MeshInstance3D
	var expected := 0
	for s in shield.mesh.get_surface_count():
		expected += shield.mesh.surface_get_array_index_len(s)
	var removed := 0
	var colored := 0
	var preserved := true
	var mixed := false
	var sword_faces := 0
	var left_near := 0
	var normal_delta := 0.0
	var sword_dye_diff := 0
	var left_near_bones: Dictionary = {}
	for source: MeshInstance3D in sk.find_children("*","MeshInstance3D",true,false):
		var current := a.model.skeleton.find_child(String(source.name),true,false) as MeshInstance3D
		if current == null or current.mesh.get_surface_count() != source.mesh.get_surface_count():
			preserved = false
			continue
		for s in source.mesh.get_surface_count():
			var before := source.mesh.surface_get_arrays(s)
			var after := current.mesh.surface_get_arrays(s)
			for key: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				preserved = preserved and before[key] == after[key]
			# Godot octahedrally repacks the unit normal when rebuilding an ArrayMesh.
			var normals: PackedVector3Array = before[Mesh.ARRAY_NORMAL]
			var rebuilt: PackedVector3Array = after[Mesh.ARRAY_NORMAL]
			for i in normals.size():
				normal_delta = maxf(normal_delta, normals[i].distance_to(rebuilt[i]))
			if before[Mesh.ARRAY_COLOR] != after[Mesh.ARRAY_COLOR]:
				colored += 1
			var kept := PackedInt32Array()
			var idx: PackedInt32Array = before[Mesh.ARRAY_INDEX]
			var bones: PackedInt32Array = before[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = before[Mesh.ARRAY_WEIGHTS]
			var vertices: PackedVector3Array = before[Mesh.ARRAY_VERTEX]
			var dyes: PackedColorArray = before[Mesh.ARRAY_COLOR]
			var after_dyes: PackedColorArray = after[Mesh.ARRAY_COLOR]
			@warning_ignore("integer_division")
			var stride: int = bones.size()/vertices.size()
			var hand_r := sk.find_bone(&"hand_r")
			var hand_l := sk.find_bone(&"hand_l")
			for i in range(0,idx.size(),3):
				var count := 0
				var rigid_sword := true
				for j in 3:
					var k := idx[i+j]
					count += int(Look.is_buckler(before,k,source.skin,sk))
					var bind := bones[k*stride]
					var bone_name := source.skin.get_bind_name(bind)
					var is_right := bone_name == &"hand_r" if bone_name != &"" else source.skin.get_bind_bone(bind) == hand_r
					if vertices[k].distance_to(sk.get_bone_global_rest(hand_l).origin) < 0.2 and not Look.is_buckler(before,k,source.skin,sk):
						left_near += 1
						left_near_bones[bone_name] = int(left_near_bones.get(bone_name,0))+1
					rigid_sword = rigid_sword and is_right and weights[k*stride] > 0.999 and dyes[k].a < 0.5 and vertices[k].distance_to(sk.get_bone_global_rest(hand_r).origin) > 0.2
				if count == 3:
					removed += 3
				else:
					mixed = mixed or count > 0
					kept.append_array(PackedInt32Array([idx[i],idx[i+1],idx[i+2]]))
				if rigid_sword:
					sword_faces+=1
					for j in 3:
						if dyes[idx[i+j]] != after_dyes[idx[i+j]]:
							sword_dye_diff += 1
							preserved = false
			preserved = preserved and kept == after[Mesh.ARRAY_INDEX]
	print("ASH_WATCH_NORMAL max_delta=",normal_delta," left_near_bones=",left_near_bones," sword_dye_diff=",sword_dye_diff)
	print("ASH_WATCH_MESH indices=",removed," expected=",expected," mixed=",mixed," retained=",preserved," recolored_surfaces=",colored," sword_faces=",sword_faces," left_near_indices=",left_near)
	donor.free(); knight.free()
	_check(expected > 0 and removed == expected and not mixed, "all and only the real source buckler triangles removed (%d indices == %d authored Knight indices); no mixed hands" % [removed, expected])
	_check(preserved and normal_delta < 0.001 and colored > 0 and sword_faces > 0 and left_near > 0, "exact retained vertex/UV/skin/index and sword colors (%d sword faces), left-palm-adjacent indexed geometry (%d corners), bounded normal repack; iron dyed" % [sword_faces,left_near])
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
