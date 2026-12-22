extends SceneTree

# Armor readability: realistic Quaternius skins are bright enough to read against the dark arena (lifted albedo
# luminance floor, hue kept), female skins cover pelvis and legs, and the Ashen Longbow body is slim.
#   godot --headless --path . --script res://tests/playtest/armor_readability_smoke.gd

const MIN_LUMINANCE := 0.15
const MIN_SATURATION_KEPT := 0.5
const LEG_TOP_Y := 0.85
const LEG_BOTTOM_Y := 0.15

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

func _luminance(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

## Albedo as the kit shader shows it: palette base, gamma lifted by the shader's `lift`.
func _lifted(material: ShaderMaterial) -> Color:
	var base := material.get_shader_parameter("base_color") as Color
	var lift := float(material.get_shader_parameter("lift")) if material.get_shader_parameter("lift") != null else 0.88
	return Color(pow(base.r, lift), pow(base.g, lift), pow(base.b, lift))

## Every material the kit meshes use (one per surface and material kind), de-duplicated.
func _kit_materials(kit: Node) -> Array[ShaderMaterial]:
	var result: Array[ShaderMaterial] = []
	for instance in kit.find_children("Mesh", "MeshInstance3D", true, false):
		var mesh_instance := instance as MeshInstance3D
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_surface_override_material(surface) as ShaderMaterial
			if material != null and not result.has(material):
				result.append(material)
	return result

## Fraction of body vertices between the knees-to-hips band that the kit covers (mask >= 0.6).
func _leg_cover(body: MeshInstance3D) -> float:
	var arrays := body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	if colors.size() != vertices.size():
		return 0.0
	var total := 0
	var covered := 0
	for i in vertices.size():
		if vertices[i].y > LEG_BOTTOM_Y and vertices[i].y < LEG_TOP_Y:
			total += 1
			if colors[i].r >= 0.6:
				covered += 1
	return float(covered) / float(maxi(total, 1))

## The body mesh the kit masked (same pick as AshArmorKit): skinned, one surface, wide, with the body shader.
func _body_mesh(skeleton: Skeleton3D) -> MeshInstance3D:
	for child in skeleton.get_children():
		var candidate := child as MeshInstance3D
		if candidate != null and candidate.skin != null and candidate.mesh != null and candidate.mesh.get_surface_count() == 1 and candidate.mesh.get_aabb().size.x > 1.0 and candidate.get_surface_override_material(0) is ShaderMaterial:
			return candidate
	return null

## Pelvis-hung cloth (tabards, loincloths, lower cape) keeps clear of the legs: only a small push standing, a clearly larger one once a thigh swings.
func _check_leg_clearance(model: SuperheroCharacterModel, skin: SkinDef) -> void:
	var cloth := model.armor.get_node_or_null("Cloth") as AshArmorCloth
	if cloth == null:
		return
	var guarded: Array[AshArmorCloth.Entry] = []
	for entry in cloth.entries:
		if entry.plane != 0.0:
			guarded.append(entry)
	var tag := String(skin.id)
	if guarded.is_empty():
		return
	cloth.advance(0.1)
	var rest_push := 0.0
	for entry in guarded:
		rest_push = maxf(rest_push, entry.push)
	_check(rest_push < 0.12, "%s cloth hardly moves at rest (push %.3f)" % [tag, rest_push])
	# At rest the front hem hangs close to the thigh (it used to sit about 9 cm in front of it).
	var thigh_front := cloth.skeleton.get_bone_global_rest(cloth.skeleton.find_bone("thigh_l")).origin.z + 0.137
	for entry in guarded:
		if entry.plane > 0.0:
			var hem := cloth.skeleton.get_bone_global_rest(entry.pelvis) * entry.hem_point
			_check(hem.z - thigh_front <= 0.06, "%s front hem hangs close to the thigh at rest (%.3f m gap)" % [tag, hem.z - thigh_front])
	var skeleton := model.skeleton
	var swung := 0.0
	for angle in [-70.0, 70.0]:
		for side in ["_l", "_r"]:
			var thigh := skeleton.find_bone("thigh" + side)
			if thigh >= 0:
				skeleton.set_bone_pose_rotation(thigh, Quaternion(Vector3.RIGHT, deg_to_rad(angle)))
		cloth.advance(0.1)
		for entry in guarded:
			swung = maxf(swung, entry.push)
		for side in ["_l", "_r"]:
			var thigh := skeleton.find_bone("thigh" + side)
			if thigh >= 0:
				skeleton.reset_bone_pose(thigh)
	_check(swung > rest_push + 0.03, "%s cloth moves out of a swinging leg (push %.3f, rest %.3f)" % [tag, swung, rest_push])
	_check(swung <= AshArmorCloth.LEG_MAX_PUSH + 0.001, "%s leg push is bounded (%.3f)" % [tag, swung])

func _run() -> void:
	CharacterRegistry.config_path = "user://armor_readability_smoke.cfg"
	PlaytestSession.intro_seen = true
	for skin in SkinRegistry.all():
		if skin.model_family != SkinDef.FAMILY_QUATERNIUS:
			continue
		var model := SkinRegistry.build_model(skin) as SuperheroCharacterModel
		root.add_child(model)
		await _frames(3)
		var tag := String(skin.id)
		if skin.id == &"kane_r4_graphite":
			_check(model.armor == null, "Kane R4 wears only its authored plate")
			var plate := model.visual.find_child("Kane_Blackened_Plate", true, false) as MeshInstance3D
			_check(plate != null and plate.skin != null and plate.is_visible_in_tree(), "R4 equipped armour is skinned")
			if plate != null and plate.mesh != null:
				var bounds := plate.get_aabb()
				_check(bounds.position.y < LEG_BOTTOM_Y and bounds.end.y > LEG_TOP_Y, "R4 plate reaches boots and torso")
				var maps := 0
				for i in plate.mesh.get_surface_count():
					var mat := plate.get_active_material(i) as StandardMaterial3D
					if mat != null and mat.albedo_texture != null:
						maps += 1
				_check(maps >= 3, "R4 armour keeps its multiple authored PBR colour maps")
			model.queue_free()
			await _frames(1)
			continue
		if skin.id == &"kagari_r34":
			_check(model.armor == null, "R34 has no duplicate kit")
			var leg_top := 0.0
			for part: String in ["K_Boots", "K_Outfit", "K_Cape", "K_Hood"]:
				var mesh := model.visual.find_child(part, true, false) as MeshInstance3D
				_check(mesh != null and mesh.skin != null and mesh.is_visible_in_tree(), part + " skinned and visible")
				if mesh == null or mesh.mesh == null:
					continue
				var mat := mesh.get_active_material(0) as StandardMaterial3D
				_check(mat != null and mat.albedo_texture != null and _luminance(mat.albedo_color) >= MIN_LUMINANCE, part + " retains textured albedo")
				var bounds := mesh.get_aabb()
				if part == "K_Boots":
					_check(bounds.position.y < LEG_BOTTOM_Y, "R34 boots reach ankles")
					leg_top = bounds.end.y
				elif part == "K_Outfit":
					_check(bounds.position.y < leg_top and bounds.end.y > LEG_TOP_Y, "R34 trousers overlap boots and reach hips")
			model.queue_free()
			await _frames(1)
			continue
		_check(model.armor != null, "%s wears the armor kit" % tag)
		if model.armor == null:
			model.queue_free()
			continue
		var kit_materials := _kit_materials(model.armor)
		_check(kit_materials.size() >= 3, "%s kit shows at least three material kinds (%d)" % [tag, kit_materials.size()])
		for material in kit_materials:
			var lifted := _lifted(material)
			var base := material.get_shader_parameter("base_color") as Color
			var name := "metal" if float(material.get_shader_parameter("metallic_amount")) > 0.0 else "cloth"
			_check(_luminance(lifted) >= MIN_LUMINANCE or name == "cloth" and _luminance(lifted) >= MIN_LUMINANCE * 0.7, "%s %s albedo reads against the dark arena (lum %.2f)" % [tag, name, _luminance(lifted)])
			_check(lifted.s >= base.s * MIN_SATURATION_KEPT or base.s < 0.1, "%s %s keeps its hue (sat %.2f vs %.2f)" % [tag, name, lifted.s, base.s])
			_check(absf(lifted.h - base.h) < 0.02 or base.s < 0.1, "%s %s hue unchanged" % [tag, name])
		var body := _body_mesh(model.skeleton)
		_check(body != null, "%s body wears the under-armor material" % tag)
		if body != null and skin.body == SkinDef.BODY_FEMALE:
			var cover := _leg_cover(body)
			_check(cover >= 0.95, "%s female legs are covered (%.0f%%)" % [tag, cover * 100.0])
			var under := (body.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("under_color") as Color
			_check(_luminance(under) >= 0.05, "%s trousers are not a black blob (lum %.2f)" % [tag, _luminance(under)])
		await _check_leg_clearance(model, skin)
		model.queue_free()
		await _frames(1)

	# Jupiter R4 is an owner-approved Lab asset. Include both limbs and raised silver tips.
	var bow := AshBowMesh.build()
	root.add_child(bow.root)
	var art := bow.root.get_node("JupiterR4") as Node3D
	var box := AABB()
	var found := false
	for part: Node in art.find_children("*", "MeshInstance3D", true, false):
		var mi := part as MeshInstance3D
		if not mi.visible:
			continue
		var bounds: AABB = (art.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = box.merge(bounds) if found else bounds
		found = true
	_check(found and box.size.z <= 0.12, "Jupiter is thin front to back (%.3f)" % box.size.z)
	_check(box.position.y <= AshBowMesh.BOTTOM.y and box.end.y >= AshBowMesh.TOP.y and box.size.y < 1.5, "Jupiter surrounds its live string anchors (%.2f)" % box.size.y)
	_check(box.size.x < 0.45, "Jupiter limbs and tips stay compact (%.2f)" % box.size.x)
	_check(art.scene_file_path == "res://game/weapons/bow/jupiter/Jupiter-R4.glb", "Jupiter is the approved R4 art")
	_check(bow.nock_position().is_finite(), "bow nock position is finite")
	bow.root.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
	print("armor_readability_smoke: ", _checks, " checks, ", _failures.size(), " failures")
	quit(0 if _failures.is_empty() else 1)
