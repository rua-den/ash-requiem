extends SceneTree

# Procedural hair for the female Quaternius skins (AshArmorKit hair pieces): Kagari and Nokori have a hair surface on the
# head bone (cap + ponytail / braid), it sits at head height and inside a plausible radius, the ponytail / braid is a
# swaying cloth entry that keeps clear of the body, it follows the head bone, the mesh is cached, and helmed male skins
# add no hair. The hero contact ring and fill light exist in the arena grounding.
#   godot --headless --path . --script res://tests/playtest/hair_smoke.gd

const HEAD_MIN_Y := 1.45
const HEAD_MAX_Y := 1.95
const MAX_RADIUS_XZ := 0.3

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

## Hair surfaces of a kit: [attachment, instance, surface index] for every surface whose material is the hair kind.
func _hair_surfaces(kit: Node) -> Array:
	var result: Array = []
	for attachment in kit.get_children():
		var instance := attachment.get_node_or_null("Mesh") as MeshInstance3D
		if instance == null:
			continue
		for surface in instance.mesh.get_surface_count():
			var material := instance.get_surface_override_material(surface) as ShaderMaterial
			if material != null and int(material.get_shader_parameter("kind")) == AshArmorKit.HAIR:
				result.append([attachment, instance, surface])
	return result

func _run() -> void:
	CharacterRegistry.config_path = "user://hair_smoke.cfg"
	PlaytestSession.intro_seen = true
	var female_seen := 0
	# Keep cover for the shared braid geometry without adding its archived fighter to the roster.
	var nokori := load("res://game/characters/skins/data/nokori_ragged.tres") as SkinDef
	var geometry_skins: Array[SkinDef] = SkinRegistry.all().duplicate()
	if nokori != null:
		geometry_skins.append(nokori)
	for skin in geometry_skins:
		if skin.model_family != SkinDef.FAMILY_QUATERNIUS:
			continue
		var model := SkinRegistry.build_model(skin) as SuperheroCharacterModel
		root.add_child(model)
		await _frames(3)
		var tag := String(skin.id)
		if skin.id == &"kane_r4_graphite":
			var helmet := model.skeleton.get_node_or_null("Kane_Helmet") as MeshInstance3D
			var face := model.skeleton.get_node_or_null("Kane_Face") as MeshInstance3D
			var helmeted := helmet != null and helmet.is_visible_in_tree() and face != null and helmet.skin == face.skin
			_check(helmeted, "JawPinned wears its authored bound helmet by default")
			for name_: String in ["Kane_Hair", "Kane_Strands", "Kane_Wisps"]:
				var piece := model.visual.find_child(name_, true, false) as MeshInstance3D
				_check(piece != null and piece.skin != null, name_ + " original skinned mesh retained")
				_check(piece != null and piece.is_visible_in_tree() != helmeted, name_ + " hidden only under valid helmet")
				if piece != null and piece.mesh != null:
					var bounds := piece.get_aabb()
					_check(bounds.position.y > 1.0 and bounds.end.y < 2.15, name_ + " retained near head")
					if name_ == "Kane_Hair":
						var mat := piece.get_active_material(0) as StandardMaterial3D
						_check(mat != null and mat.albedo_texture != null, "Kane keeps published painted hair texture")
			model.queue_free()
			await _frames(1)
			continue
		if skin.id == &"kagari_r34":
			# R34 uses a skinned fringe under the hood, without a separate cloth ponytail.
			var fringe := model.visual.find_child("K_Hair", true, false) as MeshInstance3D
			_check(fringe != null and fringe.skin != null and fringe.is_visible_in_tree(), "R34 skinned fringe")
			if fringe != null and fringe.mesh != null:
				var bounds := fringe.get_aabb()
				_check(bounds.position.y > 0.9 and bounds.end.y <= HEAD_MAX_Y, "R34 fringe stays near head")
				_check(bounds.size.x < MAX_RADIUS_XZ and bounds.size.z < MAX_RADIUS_XZ, "R34 fringe fits hood")
				var count := 0
				for surface in fringe.mesh.get_surface_count():
					count += fringe.mesh.surface_get_array_len(surface)
				_check(count > 100 and count < 20000, "R34 hair vertex budget")
			model.queue_free()
			await _frames(1)
			continue
		if model.armor == null:
			_check(false, "%s wears the armor kit" % tag)
			continue
		var hair := _hair_surfaces(model.armor)
		if skin.body == SkinDef.BODY_FEMALE:
			female_seen += 1
			_check(hair.size() >= 2, "%s has hair surfaces (cap and tail) (%d)" % [tag, hair.size()])
			var swaying := 0
			for entry in hair:
				var attachment := entry[0] as BoneAttachment3D
				var instance := entry[1] as MeshInstance3D
				_check(attachment.bone_name == "Head", "%s hair rides the head bone (%s)" % [tag, attachment.bone_name])
				var arrays := instance.mesh.surface_get_arrays(entry[2])
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var rest := model.skeleton.get_bone_global_rest(model.skeleton.find_bone("Head"))
				var lowest := INF
				var highest := -INF
				var widest := 0.0
				for v in vertices:
					var p := rest * v
					lowest = minf(lowest, p.y)
					highest = maxf(highest, p.y)
					widest = maxf(widest, Vector2(p.x, p.z).length())
				_check(highest <= HEAD_MAX_Y and lowest >= 0.9, "%s hair stays near the head (y %.2f..%.2f)" % [tag, lowest, highest])
				_check(widest < MAX_RADIUS_XZ, "%s hair stays narrow (%.2f m)" % [tag, widest])
				_check(vertices.size() > 100 and vertices.size() < 20000, "%s hair mesh is lightweight (%d verts)" % [tag, vertices.size()])
			var cloth := model.armor.get_node_or_null("Cloth") as AshArmorCloth
			if cloth != null:
				for e in cloth.entries:
					var swaying_hair := false
					for h in hair:
						if (h[0] as Node) == e.attachment:
							swaying_hair = true
					if swaying_hair:
						swaying += 1
						cloth.advance(0.2)
						_check(cloth.body_depth(e) <= AshArmorCloth.BODY_GAP + 0.001, "%s hair tail keeps clear of the body" % tag)
			_check(swaying >= 1, "%s ponytail or braid sways as cloth (%d)" % [tag, swaying])
			# The hair follows the head bone: turning the head moves the attachment with it.
			var head := model.skeleton.find_bone("Head")
			var before := (hair[0][0] as Node3D).global_position
			model.skeleton.set_bone_pose_rotation(head, Quaternion(Vector3.UP, deg_to_rad(40.0)) * Quaternion(Vector3.RIGHT, deg_to_rad(25.0)))
			await _frames(2)
			var tail_attachment := hair[hair.size() - 1][0] as Node3D
			var moved := tail_attachment.global_transform.basis.z.angle_to(Vector3.BACK)
			model.skeleton.reset_bone_pose(head)
			_check(moved > 0.1, "%s hair turns with the head (%.2f rad)" % [tag, moved])
			_check(before.is_finite(), "%s hair position is finite" % tag)
		else:
			_check(hair.is_empty(), "%s (helmed male kit) adds no hair" % tag)
		model.queue_free()
		await process_frame
	_check(female_seen >= 2, "both female skins were checked (%d)" % female_seen)
	# The two female variants produce different hair (ponytail vs braid) and the meshes are cached across builds.
	var kagari := SkinRegistry.get_skin(&"kagari_hood")
	_check(kagari != null and nokori != null and kagari.armor_variant != nokori.armor_variant, "Kagari and Nokori use different kit variants")
	var cache_before := AshArmorKit._mesh_cache.size()
	var again := SkinRegistry.build_model(kagari) as SuperheroCharacterModel
	root.add_child(again)
	await _frames(2)
	_check(AshArmorKit._mesh_cache.size() == cache_before, "rebuilding a skin reuses cached hair meshes")
	again.queue_free()
	await _check_grounding()
	print("hair_smoke checks: ", _checks, " failures: ", _failures.size())
	quit(1 if not _failures.is_empty() else 0)

func _check_grounding() -> void:
	var stub := GDScript.new()
	stub.source_code = "extends Node3D\nvar player: Node3D\nvar grunts: Array = []\n"
	stub.reload()
	var arena := Node3D.new()
	arena.set_script(stub)
	root.add_child(arena)
	var player := Node3D.new()
	var motor := Node3D.new()
	motor.name = "Motor"
	player.add_child(motor)
	arena.add_child(player)
	arena.set("player", player)
	var grounding := AshActorGrounding.new()
	arena.add_child(grounding)
	await _frames(2)
	_check(grounding.get_node_or_null("HeroFill") is OmniLight3D and not (grounding.get_node("HeroFill") as OmniLight3D).shadow_enabled, "hero fill light exists without shadows")
	_check(grounding.get_node_or_null("HeroRing") != null, "hero contact ring exists")
	arena.queue_free()
	await process_frame
