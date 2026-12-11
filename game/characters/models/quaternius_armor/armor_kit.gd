class_name AshArmorKit
extends RefCounted
## Original procedural armor kit for the Quaternius Superhero skeleton (65-bone UE-style rig).
## Pieces are smooth-shaded ArrayMeshes built at load (rounded lathes, ellipsoids, cloth strips), warped onto the
## skeleton's measured proportions (see _Fit), cached per piece, side and fit in bone-local space, and parented
## through BoneAttachment3D nodes. Cloth pieces sway through AshArmorCloth (presentation only). The body gets a
## vertex mask (baked from bone weights) so covered areas fade to under-armor cloth.
##   var kit := AshArmorKit.apply(skeleton, &"heavy_plate")
## Calling apply again replaces the previous kit and restores the body first.

const KIT_NAME := "AshArmorKit"
const META_BODY := "_ash_armor_body"
const SHADER := preload("res://game/characters/models/quaternius_armor/armor_kit.gdshader")
const BODY_SHADER := preload("res://game/characters/models/quaternius_armor/armor_body.gdshader")
const FRONT := Vector3(0.0, 0.0, 1.0)
const METAL := 0
const CLOTH := 1

## piece id -> [bone (or bone prefix when sided), sided, material kind, fit region, cloth sway]
const SWAY_NONE := 0
const SWAY_BACK := 1 # hangs behind the body: never swings forward into the legs
const SWAY_FRONT := 2 # hangs in front: never swings back into the legs
const SWAY_FREE := 3
const PIECES := {
	&"helm": ["Head", false, METAL, &"head", SWAY_NONE],
	&"hood": ["Head", false, CLOTH, &"head", SWAY_NONE],
	&"hood_ragged": ["Head", false, CLOTH, &"head", SWAY_NONE],
	&"hood_tail": ["Head", false, CLOTH, &"head", SWAY_BACK],
	&"gorget": ["neck_01", false, METAL, &"head", SWAY_NONE],
	&"pauldron_heavy": ["upperarm", true, METAL, &"arm", SWAY_NONE],
	&"pauldron_light": ["upperarm", true, CLOTH, &"arm", SWAY_NONE],
	&"cuirass_heavy": ["spine_03", false, METAL, &"torso", SWAY_NONE],
	&"cuirass_light": ["spine_03", false, CLOTH, &"torso", SWAY_NONE],
	&"mantle": ["spine_03", false, CLOTH, &"torso", SWAY_FREE],
	&"fauld": ["pelvis", false, METAL, &"torso", SWAY_NONE],
	&"vambrace": ["lowerarm", true, METAL, &"arm", SWAY_NONE],
	&"wrap_arm": ["lowerarm", true, CLOTH, &"arm", SWAY_NONE],
	&"cuisse": ["thigh", true, METAL, &"leg", SWAY_NONE],
	&"greave": ["calf", true, METAL, &"leg", SWAY_NONE],
	&"wrap_leg": ["calf", true, CLOTH, &"leg", SWAY_NONE],
	&"boot": ["foot", true, METAL, &"leg", SWAY_NONE],
	&"boot_cloth": ["foot", true, CLOTH, &"leg", SWAY_NONE],
	&"cape_upper": ["spine_03", false, CLOTH, &"torso", SWAY_BACK],
	&"cape_lower": ["pelvis", false, CLOTH, &"torso", SWAY_BACK],
	&"cape_upper_ragged": ["spine_03", false, CLOTH, &"torso", SWAY_BACK],
	&"cape_lower_ragged": ["pelvis", false, CLOTH, &"torso", SWAY_BACK],
	&"loin_back": ["pelvis", false, CLOTH, &"torso", SWAY_BACK],
	&"loin_front": ["pelvis", false, CLOTH, &"torso", SWAY_FRONT],
}

## Variant data: piece list, palette per material kind, and body cover (bone -> strength).
const VARIANTS := {
	&"heavy_plate": {
		"pieces": [&"helm", &"gorget", &"pauldron_heavy", &"cuirass_heavy", &"fauld", &"vambrace", &"cuisse", &"greave", &"boot"],
		"metal": {"base": Color(0.2, 0.21, 0.24), "trim": Color(0.4, 0.29, 0.16), "wear": Color(0.6, 0.58, 0.55), "metallic": 0.7, "rough": 0.55, "grime": 0.55, "wear_amount": 0.6},
		"cloth": {"base": Color(0.16, 0.08, 0.08), "trim": Color(0.3, 0.2, 0.12), "wear": Color(0.35, 0.28, 0.25), "metallic": 0.0, "rough": 0.95, "grime": 0.5, "wear_amount": 0.2},
		"rim": Color(1.0, 0.5, 0.2),
		"cover": {"spine_01": 1.0, "spine_02": 1.0, "spine_03": 1.0, "pelvis": 0.9, "neck_01": 1.0, "clavicle_l": 1.0, "clavicle_r": 1.0, "upperarm_l": 1.0, "upperarm_r": 1.0, "lowerarm_l": 1.0, "lowerarm_r": 1.0, "thigh_l": 1.0, "thigh_r": 1.0, "calf_l": 1.0, "calf_r": 1.0, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0, "Head": 0.0},
	},
	&"light_hood": {
		"pieces": [&"hood", &"pauldron_light", &"cuirass_light", &"wrap_arm", &"wrap_leg", &"boot", &"cape_upper", &"cape_lower", &"hood_tail"],
		"metal": {"base": Color(0.24, 0.22, 0.2), "trim": Color(0.35, 0.27, 0.16), "wear": Color(0.5, 0.46, 0.4), "metallic": 0.35, "rough": 0.7, "grime": 0.6, "wear_amount": 0.7},
		"cloth": {"base": Color(0.13, 0.15, 0.14), "trim": Color(0.22, 0.2, 0.15), "wear": Color(0.3, 0.3, 0.27), "metallic": 0.0, "rough": 0.95, "grime": 0.55, "wear_amount": 0.25},
		"rim": Color(1.0, 0.55, 0.25),
		"cover": {"spine_01": 1.0, "spine_02": 1.0, "spine_03": 1.0, "pelvis": 1.0, "neck_01": 0.8, "lowerarm_l": 1.0, "lowerarm_r": 1.0, "thigh_l": 1.0, "thigh_r": 1.0, "calf_l": 1.0, "calf_r": 1.0, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0},
	},
	&"ragged_cloth": {
		"pieces": [&"hood_ragged", &"mantle", &"wrap_arm", &"wrap_leg", &"boot_cloth", &"cape_upper_ragged", &"cape_lower_ragged", &"hood_tail", &"loin_back", &"loin_front"],
		"metal": {"base": Color(0.2, 0.2, 0.19), "trim": Color(0.3, 0.26, 0.2), "wear": Color(0.45, 0.43, 0.4), "metallic": 0.3, "rough": 0.8, "grime": 0.7, "wear_amount": 0.5},
		"cloth": {"base": Color(0.2, 0.17, 0.13), "trim": Color(0.3, 0.12, 0.08), "wear": Color(0.38, 0.34, 0.28), "metallic": 0.0, "rough": 1.0, "grime": 0.7, "wear_amount": 0.3},
		"rim": Color(1.0, 0.45, 0.15),
		"cover": {"spine_01": 0.9, "spine_02": 0.9, "spine_03": 0.9, "pelvis": 1.0, "neck_01": 0.7, "lowerarm_l": 0.9, "lowerarm_r": 0.9, "calf_l": 1.0, "calf_r": 1.0, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0, "thigh_l": 1.0, "thigh_r": 1.0},
	},
}

static var _mesh_cache: Dictionary = {}

static func variants() -> Array[StringName]:
	var result: Array[StringName] = []
	for key in VARIANTS.keys():
		result.append(key as StringName)
	return result

## `palette` (optional) recolours the variant: {"metal": {...}, "cloth": {...}, "rim": Color}; each material dict
## holds any of the VARIANTS keys (base, trim, wear, metallic, rough, grime, wear_amount) and overrides only those.
static func apply(skeleton: Skeleton3D, variant: StringName = &"heavy_plate", palette: Dictionary = {}) -> Node3D:
	clear(skeleton)
	if not VARIANTS.has(variant):
		push_warning("AshArmorKit: unknown variant %s, using heavy_plate" % variant)
		variant = &"heavy_plate"
	var data: Dictionary = _with_palette(VARIANTS[variant], palette)
	var root := Node3D.new()
	root.name = KIT_NAME
	root.set_meta("variant", variant)
	skeleton.add_child(root)
	var fit := _Fit.new(skeleton)
	var cloth: AshArmorCloth = AshArmorCloth.new()
	cloth.name = "Cloth"
	root.add_child(cloth)
	var materials: Array[ShaderMaterial] = [_make_material(data["metal"], data["rim"]), _make_material(data["cloth"], data["rim"])]
	for piece in data["pieces"]:
		var info: Array = PIECES[piece]
		var sides: Array[float] = [1.0]
		if info[1]:
			sides.append(-1.0)
		for side in sides:
			var bone_name := String(info[0])
			if info[1]:
				bone_name += "_l" if side > 0.0 else "_r"
			var bone := skeleton.find_bone(bone_name)
			if bone < 0:
				continue
			var attachment := BoneAttachment3D.new()
			attachment.name = String(piece)
			if info[1]:
				attachment.name = "%s_%s" % [piece, "r" if side < 0.0 else "l"]
			attachment.bone_name = bone_name
			attachment.use_external_skeleton = true
			attachment.external_skeleton = NodePath("../..")
			root.add_child(attachment)
			var instance := MeshInstance3D.new()
			instance.name = "Mesh"
			instance.mesh = _piece_mesh(fit, skeleton, piece, side, bone)
			instance.material_override = materials[info[2]]
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			attachment.add_child(instance)
			if info[4] != SWAY_NONE:
				cloth.add_piece(skeleton, attachment, instance, info[4], 0.5 if piece == &"mantle" else 1.0)
	_cover_body(skeleton, data["cover"], data["cloth"], data["rim"])
	return root

## Measured proportions the kit fits to (ratios against the reference male body); for tests and tooling.
static func fit_info(skeleton: Skeleton3D) -> Dictionary:
	var fit := _Fit.new(skeleton)
	return {"valid": fit.valid, "reference": fit.signature == "ref", "shoulder": fit.shoulder, "hip": fit.hip, "body": fit.body, "foot_len": fit.foot_len}

static func _with_palette(base: Dictionary, palette: Dictionary) -> Dictionary:
	if palette.is_empty():
		return base
	var data := base.duplicate()
	for kind in ["metal", "cloth"]:
		if palette.has(kind):
			var merged: Dictionary = (base[kind] as Dictionary).duplicate()
			merged.merge(palette[kind] as Dictionary, true)
			data[kind] = merged
	if palette.has("rim"):
		data["rim"] = palette["rim"]
	return data

## Removes the kit and restores the original body mesh and material.
static func clear(skeleton: Skeleton3D) -> void:
	var existing := skeleton.get_node_or_null(KIT_NAME)
	if existing != null:
		skeleton.remove_child(existing)
		existing.queue_free()
	if skeleton.has_meta(META_BODY):
		var saved: Dictionary = skeleton.get_meta(META_BODY)
		var body := saved["instance"] as MeshInstance3D
		if is_instance_valid(body):
			body.mesh = saved["mesh"]
			body.set_surface_override_material(0, null)
		skeleton.remove_meta(META_BODY)

static func _make_material(palette: Dictionary, rim: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("base_color", palette["base"])
	material.set_shader_parameter("trim_color", palette["trim"])
	material.set_shader_parameter("wear_color", palette["wear"])
	material.set_shader_parameter("rim_color", rim)
	material.set_shader_parameter("metallic_amount", palette["metallic"])
	material.set_shader_parameter("roughness_amount", palette["rough"])
	material.set_shader_parameter("grime_amount", palette["grime"])
	material.set_shader_parameter("wear_amount", palette["wear_amount"])
	return material

# --- Body cover mask ---------------------------------------------------------------------------

static func _cover_body(skeleton: Skeleton3D, cover: Dictionary, palette: Dictionary, rim: Color) -> void:
	var body: MeshInstance3D = null
	for child in skeleton.get_children():
		var candidate := child as MeshInstance3D
		if candidate != null and candidate.skin != null and candidate.mesh != null and candidate.mesh.get_surface_count() == 1 and candidate.mesh.get_aabb().size.x > 1.0:
			body = candidate
	if body == null:
		return
	var original := body.mesh as ArrayMesh
	var source_material := original.surface_get_material(0) as BaseMaterial3D
	if original == null or source_material == null:
		return
	var skin := body.skin
	var strength := PackedFloat32Array()
	strength.resize(skin.get_bind_count())
	for i in skin.get_bind_count():
		var bind_name := String(skin.get_bind_name(i))
		if bind_name.is_empty():
			bind_name = skeleton.get_bone_name(skin.get_bind_bone(i))
		strength[i] = float(cover.get(bind_name, 0.0))
	var arrays := original.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per_vertex := bones.size() / maxi(count, 1)
	var colors := PackedColorArray()
	colors.resize(count)
	for v in count:
		var mask := 0.0
		for k in per_vertex:
			var bind := bones[v * per_vertex + k]
			if bind >= 0 and bind < strength.size():
				mask += weights[v * per_vertex + k] * strength[bind]
		colors[v] = Color(clampf(mask, 0.0, 1.0), 0.0, 0.0, 1.0)
	arrays[Mesh.ARRAY_COLOR] = colors
	var covered := ArrayMesh.new()
	covered.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	covered.custom_aabb = original.get_aabb()
	var material := ShaderMaterial.new()
	material.shader = BODY_SHADER
	material.set_shader_parameter("albedo_texture", source_material.albedo_texture)
	material.set_shader_parameter("rim_color", rim)
	# Padded cloth / trousers under the plate and in the body gaps: the cloth colour, a little darker.
	material.set_shader_parameter("under_color", (palette["base"] as Color).darkened(0.25))
	skeleton.set_meta(META_BODY, {"instance": body, "mesh": original})
	body.mesh = covered
	body.set_surface_override_material(0, material)

# --- Piece meshes ------------------------------------------------------------------------------

static func _piece_mesh(fit: _Fit, skeleton: Skeleton3D, piece: StringName, side: float, bone: int) -> ArrayMesh:
	var key := "%s|%s|%s" % [piece, side, fit.signature]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var builder := _Builder.new()
	_build_piece(builder, piece)
	var info: Array = PIECES[piece]
	var mesh := builder.to_mesh(skeleton.get_bone_global_rest(bone).affine_inverse(), side < 0.0, fit, info[3])
	_mesh_cache[key] = mesh
	return mesh

## Geometry is authored for the reference (male) skeleton rest space (T-pose, +Z front, left = +X) for the
## left side; `_Fit` then warps it onto the actual skeleton's proportions. Only rounded forms: no spikes.
static func _build_piece(b: _Builder, piece: StringName) -> void:
	match piece:
		&"helm":
			b.lathe(Vector3(0, 1.62, -0.01), Vector3(0, 1.87, -0.012), [Vector4(0.0, 0.1, 0.112, 1.0), Vector4(0.05, 0.114, 0.126, 0.5), Vector4(0.3, 0.114, 0.132, 0.0), Vector4(0.55, 0.11, 0.13, 0.0), Vector4(0.76, 0.094, 0.112, 0.0), Vector4(0.9, 0.062, 0.075, 0.0), Vector4(0.97, 0.026, 0.032, 0.3), Vector4(1.0, 0.004, 0.005, 0.6)], 14)
			b.ellipsoid(Vector3(0, 1.735, 0.085), Vector3(0.108, 0.026, 0.05), 14, 7, 0.4)
		&"hood":
			b.lathe(Vector3(0, 1.5, -0.01), Vector3(0, 1.88, -0.03), [Vector4(0.0, 0.14, 0.15, 0.6), Vector4(0.12, 0.122, 0.134, 0.0), Vector4(0.4, 0.126, 0.146, 0.0), Vector4(0.68, 0.122, 0.142, 0.0), Vector4(0.88, 0.09, 0.106, 0.0), Vector4(0.97, 0.04, 0.05, 0.0), Vector4(1.0, 0.006, 0.008, 0.0)], 14, true, 0.66, 2)
		&"hood_ragged":
			b.lathe(Vector3(0, 1.44, -0.01), Vector3(0, 1.89, -0.045), [Vector4(0.0, 0.2, 0.19, 0.7), Vector4(0.13, 0.15, 0.162, 0.0), Vector4(0.33, 0.126, 0.146, 0.0), Vector4(0.6, 0.132, 0.152, 0.0), Vector4(0.84, 0.098, 0.116, 0.0), Vector4(0.96, 0.05, 0.06, 0.0), Vector4(1.0, 0.006, 0.01, 0.0)], 14, true, 0.6, 2)
		&"hood_tail":
			b.sway(1.78, 1.42, 1.3)
			b.cape(1.78, 1.42, -0.155, -0.215, 0.07, 0.1, 6, 6, false, 0.0)
		&"gorget":
			b.lathe(Vector3(0, 1.49, -0.03), Vector3(0, 1.62, -0.03), [Vector4(0.0, 0.14, 0.12, 0.8), Vector4(0.12, 0.125, 0.108, 0.2), Vector4(0.5, 0.1, 0.092, 0.0), Vector4(0.88, 0.088, 0.084, 0.1), Vector4(1.0, 0.09, 0.086, 0.5)], 14, false)
		&"pauldron_heavy":
			b.lathe(Vector3(0.085, 1.465, -0.07), Vector3(0.36, 1.455, -0.07), [Vector4(0.0, 0.05, 0.055, 0.6), Vector4(0.06, 0.1, 0.108, 0.1), Vector4(0.3, 0.14, 0.15, 0.0), Vector4(0.55, 0.15, 0.158, 0.0), Vector4(0.8, 0.13, 0.138, 0.0), Vector4(0.94, 0.1, 0.108, 0.1), Vector4(1.0, 0.07, 0.076, 0.6)], 14)
			b.lathe(Vector3(0.2, 1.425, -0.07), Vector3(0.42, 1.415, -0.07), [Vector4(0.0, 0.07, 0.075, 0.5), Vector4(0.12, 0.12, 0.128, 0.1), Vector4(0.5, 0.128, 0.136, 0.0), Vector4(0.88, 0.11, 0.118, 0.1), Vector4(1.0, 0.08, 0.086, 0.6)], 14)
		&"pauldron_light":
			b.lathe(Vector3(0.12, 1.47, -0.07), Vector3(0.31, 1.455, -0.07), [Vector4(0.0, 0.05, 0.055, 0.5), Vector4(0.1, 0.092, 0.1, 0.1), Vector4(0.45, 0.118, 0.126, 0.0), Vector4(0.82, 0.104, 0.11, 0.0), Vector4(1.0, 0.07, 0.074, 0.5)], 12)
		&"cuirass_heavy":
			b.lathe(Vector3(0, 1.08, -0.015), Vector3(0, 1.52, -0.005), [Vector4(0.0, 0.158, 0.12, 0.8), Vector4(0.06, 0.168, 0.128, 0.2), Vector4(0.28, 0.156, 0.118, 0.0), Vector4(0.5, 0.176, 0.136, 0.0), Vector4(0.7, 0.2, 0.152, 0.0), Vector4(0.86, 0.2, 0.148, 0.0), Vector4(0.96, 0.172, 0.126, 0.2), Vector4(1.0, 0.145, 0.108, 0.7)], 16, false, 0.0, 99, [0.0, 0.0, 0.0, 0.01, 0.026, 0.026, 0.012, 0.0])
		&"cuirass_light":
			b.lathe(Vector3(0, 1.12, -0.015), Vector3(0, 1.5, -0.005), [Vector4(0.0, 0.16, 0.122, 0.7), Vector4(0.1, 0.168, 0.128, 0.1), Vector4(0.34, 0.158, 0.12, 0.0), Vector4(0.7, 0.19, 0.145, 0.0), Vector4(0.92, 0.178, 0.132, 0.1), Vector4(1.0, 0.15, 0.112, 0.6)], 14, false, 0.0, 99, [0.0, 0.0, 0.0, 0.016, 0.01, 0.0])
		&"mantle":
			b.sway(1.55, 1.37, 1.0)
			b.lathe(Vector3(0, 1.37, -0.01), Vector3(0, 1.56, -0.03), [Vector4(0.0, 0.27, 0.215, 0.8), Vector4(0.15, 0.245, 0.195, 0.2), Vector4(0.5, 0.2, 0.165, 0.0), Vector4(0.85, 0.14, 0.12, 0.0), Vector4(1.0, 0.105, 0.098, 0.2)], 14, false)
		&"fauld":
			b.lathe(Vector3(0, 0.84, -0.04), Vector3(0, 1.1, -0.03), [Vector4(0.0, 0.225, 0.175, 0.8), Vector4(0.12, 0.215, 0.168, 0.2), Vector4(0.5, 0.188, 0.148, 0.0), Vector4(0.85, 0.172, 0.132, 0.0), Vector4(1.0, 0.162, 0.124, 0.4)], 16, false)
			b.lathe(Vector3(0, 0.9, -0.04), Vector3(0, 1.08, -0.03), [Vector4(0.0, 0.205, 0.158, 0.6), Vector4(0.2, 0.196, 0.152, 0.1), Vector4(1.0, 0.17, 0.13, 0.3)], 16, false)
		&"vambrace":
			b.lathe(Vector3(0.45, 1.4555, -0.07), Vector3(0.7, 1.4555, -0.07), [Vector4(0.0, 0.058, 0.058, 0.6), Vector4(0.1, 0.07, 0.07, 0.1), Vector4(0.4, 0.068, 0.068, 0.0), Vector4(0.85, 0.054, 0.054, 0.0), Vector4(1.0, 0.05, 0.05, 0.5)], 12, false)
			b.ellipsoid(Vector3(0.455, 1.4555, -0.07), Vector3(0.05, 0.062, 0.062), 12, 6, 0.3)
		&"wrap_arm":
			b.lathe(Vector3(0.47, 1.4555, -0.07), Vector3(0.69, 1.4555, -0.07), [Vector4(0.0, 0.056, 0.056, 0.6), Vector4(0.4, 0.063, 0.063, 0.0), Vector4(1.0, 0.05, 0.05, 0.5)], 10, false)
		&"cuisse":
			b.lathe(Vector3(0.114, 0.97, -0.04), Vector3(0.114, 0.55, -0.04), [Vector4(0.0, 0.106, 0.108, 0.6), Vector4(0.12, 0.118, 0.12, 0.1), Vector4(0.55, 0.098, 0.1, 0.0), Vector4(1.0, 0.076, 0.078, 0.5)], 12, false)
		&"greave":
			b.lathe(Vector3(0.114, 0.52, -0.045), Vector3(0.114, 0.1, -0.06), [Vector4(0.0, 0.082, 0.084, 0.5), Vector4(0.18, 0.08, 0.092, 0.1), Vector4(0.8, 0.056, 0.062, 0.0), Vector4(1.0, 0.052, 0.054, 0.5)], 12, false)
			b.ellipsoid(Vector3(0.114, 0.55, 0.035), Vector3(0.06, 0.056, 0.05), 12, 6, 0.3)
		&"wrap_leg":
			b.lathe(Vector3(0.114, 0.46, -0.045), Vector3(0.114, 0.12, -0.06), [Vector4(0.0, 0.078, 0.078, 0.5), Vector4(0.4, 0.074, 0.08, 0.0), Vector4(1.0, 0.052, 0.054, 0.5)], 10, false)
		&"boot":
			b.ellipsoid(Vector3(0.114, 0.052, 0.025), Vector3(0.056, 0.052, 0.145), 12, 7, 0.4)
			b.lathe(Vector3(0.114, 0.07, -0.078), Vector3(0.114, 0.2, -0.068), [Vector4(0.0, 0.066, 0.07, 0.4), Vector4(0.5, 0.062, 0.066, 0.0), Vector4(1.0, 0.06, 0.062, 0.5)], 12, false)
		&"boot_cloth":
			b.ellipsoid(Vector3(0.114, 0.05, 0.025), Vector3(0.052, 0.05, 0.14), 10, 6, 0.3)
			b.lathe(Vector3(0.114, 0.07, -0.078), Vector3(0.114, 0.17, -0.068), [Vector4(0.0, 0.062, 0.066, 0.4), Vector4(1.0, 0.056, 0.058, 0.5)], 10, false)
		&"cape_upper":
			b.sway(1.5, 1.1, 1.4)
			b.cape(1.5, 1.1, -0.17, -0.19, 0.17, 0.21, 6, 8, false, 0.0)
		&"cape_lower":
			b.sway(1.2, 0.6, 1.4)
			b.cape(1.2, 0.6, -0.2, -0.245, 0.2, 0.27, 7, 8, false, 0.0)
		&"cape_upper_ragged":
			b.sway(1.5, 1.08, 1.4)
			b.cape(1.5, 1.08, -0.17, -0.19, 0.18, 0.23, 6, 8, true, 0.04)
		&"cape_lower_ragged":
			b.sway(1.2, 0.48, 1.4)
			b.cape(1.2, 0.48, -0.2, -0.25, 0.21, 0.3, 7, 8, true, 0.08)
		&"loin_back":
			b.sway(1.0, 0.56, 1.3)
			b.cape(1.0, 0.56, -0.17, -0.2, 0.09, 0.12, 5, 5, true, 0.05)
		&"loin_front":
			b.sway(1.0, 0.58, 1.3)
			b.cape(1.0, 0.58, 0.17, 0.2, 0.09, 0.11, 5, 5, true, 0.05)

## Maps authored (reference male) rest-space points onto the actual skeleton's proportions, measured from
## bone rest positions: heights by landmark (floor, ankle, knee, hip, chest, neck, head), shoulder and hip
## widths, arm and foot lengths. Identity on the reference body, generic for any body on the same rig.
class _Fit extends RefCounted:
	const REF_Y := [0.0, 0.0865, 0.5424, 0.9712, 1.3109, 1.5205, 1.5998, 1.9]
	const REF_ARM_X := [0.0, 0.212, 0.463, 0.7065, 0.8065]
	const REF_HIP_X := 0.1143
	const REF_ARM_Y := 1.4555
	const REF_ARM_Z := -0.0654
	const REF_FOOT_LEN := 0.1422
	var act_y: Array[float] = []
	var act_arm_x: Array[float] = []
	var dz_y: Array[float] = []
	var shoulder := 1.0
	var hip := 1.0
	var body := 1.0
	var foot_len := 1.0
	var arm_y := 0.0
	var arm_z := 0.0
	var hip_x := 0.0
	var signature := "ref"
	var valid := false

	func _init(skeleton: Skeleton3D) -> void:
		var need := ["foot_l", "calf_l", "thigh_l", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "ball_l"]
		for n in need:
			if skeleton.find_bone(n) < 0:
				return
		var foot := _rest(skeleton, "foot_l")
		var ball := _rest(skeleton, "ball_l")
		var head := _rest(skeleton, "Head")
		var thigh := _rest(skeleton, "thigh_l")
		var upper := _rest(skeleton, "upperarm_l")
		body = clampf(head.y / REF_Y[6], 0.7, 1.4)
		shoulder = clampf(upper.x / REF_ARM_X[1], 0.7, 1.4)
		hip = clampf(thigh.x / REF_HIP_X, 0.7, 1.4)
		foot_len = clampf((ball.z - foot.z) / REF_FOOT_LEN, 0.6, 1.5)
		hip_x = thigh.x
		arm_y = upper.y
		arm_z = upper.z
		act_y = [0.0, foot.y, _rest(skeleton, "calf_l").y, thigh.y, _rest(skeleton, "spine_03").y, _rest(skeleton, "neck_01").y, head.y, head.y + 0.3 * body]
		dz_y = [0.0, foot.z - (-0.0875), _rest(skeleton, "calf_l").z - (-0.0361), thigh.z - (-0.036), 0.0, 0.0, 0.0, 0.0]
		var lower := _rest(skeleton, "lowerarm_l")
		var hand := _rest(skeleton, "hand_l")
		act_arm_x = [0.0, upper.x, lower.x, hand.x, hand.x + 0.1 * clampf(hand.x - lower.x, 0.1, 0.4) / 0.2435]
		valid = true
		var parts: Array[String] = []
		for v in act_y:
			parts.append("%.3f" % v)
		for v in act_arm_x:
			parts.append("%.3f" % v)
		parts.append("%.3f" % foot_len)
		parts.append("%.3f" % arm_y)
		signature = ",".join(parts)
		if _is_reference():
			signature = "ref"

	func _is_reference() -> bool:
		for i in REF_Y.size():
			if absf(act_y[i] - REF_Y[i]) > 0.0015:
				return false
		for i in REF_ARM_X.size():
			if absf(act_arm_x[i] - REF_ARM_X[i]) > 0.0015:
				return false
		return absf(hip - 1.0) < 0.003 and absf(arm_y - REF_ARM_Y) < 0.0015 and absf(foot_len - 1.0) < 0.01

	static func _rest(skeleton: Skeleton3D, bone: String) -> Vector3:
		return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

	static func _map(value: float, ref: Array, act: Array) -> float:
		var n := ref.size()
		if value <= ref[0]:
			return value - ref[0] + act[0]
		for i in n - 1:
			if value <= ref[i + 1]:
				var t: float = (value - ref[i]) / (ref[i + 1] - ref[i])
				return lerpf(act[i], act[i + 1], t)
		return value - ref[n - 1] + act[n - 1]

	func map_y(y: float) -> float:
		return _map(y, REF_Y, act_y)

	## Remaps a left-side authored point for a piece region (&"head", &"torso", &"arm", &"leg").
	func warp(p: Vector3, region: StringName) -> Vector3:
		if signature == "ref" or not valid:
			return p
		var y := map_y(p.y)
		match region:
			&"arm":
				var g := clampf(0.5 * (shoulder + body), 0.7, 1.4)
				var ax := _map(absf(p.x), REF_ARM_X, act_arm_x)
				return Vector3(ax * signf(p.x if p.x != 0.0 else 1.0), arm_y + (p.y - REF_ARM_Y) * g, arm_z + (p.z - REF_ARM_Z) * g)
			&"leg":
				var g := clampf(0.5 * (hip + body), 0.7, 1.4)
				var dz := _map(p.y, REF_Y, dz_y)
				var zs := lerpf(foot_len, g, smoothstep(0.08, 0.25, p.y))
				return Vector3(hip_x + (p.x - REF_HIP_X) * g, y, -0.04 + dz + (p.z + 0.04) * zs)
			&"head":
				var g := clampf(body, 0.8, 1.25)
				return Vector3(p.x * g, y, -0.02 + (p.z + 0.02) * g)
			_:
				var t := smoothstep(0.97, 1.45, p.y)
				var wx := lerpf(hip, shoulder, t)
				var depth := 0.5 + 0.5 * wx
				return Vector3(p.x * wx, y, -0.01 + (p.z + 0.01) * depth)

class _Builder extends RefCounted:
	var points := PackedVector3Array()
	var edges := PackedFloat32Array()
	var sways := PackedFloat32Array()
	var sway_top := 0.0
	var sway_bottom := 0.0
	var sway_power := 1.0

	## Vertices between y = sway_top (weight 0) and sway_bottom (weight 1) get cloth sway weight.
	func sway(top: float, bottom: float, power := 1.0) -> void:
		sway_top = top
		sway_bottom = bottom
		sway_power = power

	func _sway_weight(p: Vector3) -> float:
		if sway_top == sway_bottom:
			return 0.0
		return pow(clampf((sway_top - p.y) / (sway_top - sway_bottom), 0.0, 1.0), sway_power)

	## Adds a triangle wound so its front face points away from `inside`.
	func tri(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, ea := 0.0, eb := 0.0, ec := 0.0) -> void:
		var out := ((a + b + c) / 3.0) - inside
		if (b - a).cross(c - a).dot(out) > 0.0:
			var swap := b
			b = c
			c = swap
			var swap_edge := eb
			eb = ec
			ec = swap_edge
		points.append_array([a, b, c])
		edges.append_array([ea, eb, ec])
		sways.append_array([_sway_weight(a), _sway_weight(b), _sway_weight(c)])

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, e := 0.0) -> void:
		tri(a, b, c, inside, e, e, e)
		tri(a, c, d, inside, e, e, e)

	## Smooth ellipsoid; `edge` is the wear/trim value at the poles, fading to 0 at the equator.
	func ellipsoid(center: Vector3, radii: Vector3, sides := 12, rings := 6, edge := 0.0) -> void:
		var grid: Array = []
		var edge_grid: Array = []
		for r in rings + 1:
			var phi := PI * float(r) / float(rings)
			var line: Array[Vector3] = []
			for s in sides:
				var theta := TAU * float(s) / float(sides)
				line.append(center + Vector3(radii.x * sin(phi) * cos(theta), radii.y * cos(phi), radii.z * sin(phi) * sin(theta)))
			grid.append(line)
			edge_grid.append(edge * absf(cos(phi)))
		for r in rings:
			for s in sides:
				var n := (s + 1) % sides
				var e0: float = edge_grid[r]
				var e1: float = edge_grid[r + 1]
				tri(grid[r][s], grid[r][n], grid[r + 1][n], center, e0, e0, e1)
				tri(grid[r][s], grid[r + 1][n], grid[r + 1][s], center, e0, e1, e1)

	## Rings are Vector4(t along a->b, radius along the sideways axis, radius along the front axis, edge).
	## `fwd_shift` (optional, one per ring) pushes a ring forward: chest curve.
	func lathe(a: Vector3, b: Vector3, rings: Array, sides := 8, caps := true, open_half_angle := 0.0, open_from := 99, fwd_shift: Array = []) -> void:
		var up := (b - a).normalized()
		var fwd := FRONT if absf(up.dot(FRONT)) < 0.9 else Vector3.UP
		fwd = (fwd - up * fwd.dot(up)).normalized()
		var right := up.cross(fwd)
		var inside := a.lerp(b, 0.5)
		var ring_points: Array = []
		for i in rings.size():
			var r: Vector4 = rings[i]
			var center := a.lerp(b, r.x)
			if not fwd_shift.is_empty():
				center += fwd * float(fwd_shift[i])
			var ps := PackedVector3Array()
			for s in sides:
				var theta := TAU * float(s) / float(sides)
				ps.append(center + right * cos(theta) * r.y + fwd * sin(theta) * r.z)
			ring_points.append(ps)
		for i in rings.size() - 1:
			var lo: PackedVector3Array = ring_points[i]
			var hi: PackedVector3Array = ring_points[i + 1]
			for s in sides:
				var n := (s + 1) % sides
				if open_half_angle > 0.0 and i >= open_from:
					var mid := TAU * (float(s) + 0.5) / float(sides)
					if absf(angle_difference(mid, PI * 0.5)) < open_half_angle:
						continue
				var e_lo: float = (rings[i] as Vector4).w
				var e_hi: float = (rings[i + 1] as Vector4).w
				tri(lo[s], lo[n], hi[n], inside, e_lo, e_lo, e_hi)
				tri(lo[s], hi[n], hi[s], inside, e_lo, e_hi, e_hi)
		if caps:
			for end in [0, rings.size() - 1]:
				var ps: PackedVector3Array = ring_points[end]
				var center := a.lerp(b, (rings[end] as Vector4).x)
				for s in sides:
					tri(center, ps[s], ps[(s + 1) % sides], inside, 0.5, 0.5, 0.5)

	## A hanging cloth strip behind (or in front of) the body, double sided via the shader. Folds are soft sine
	## waves; a ragged hem is a smooth scallop (`hem` = scallop depth), never spikes.
	func cape(y0: float, y1: float, z0: float, z1: float, w0: float, w1: float, rows: int, cols: int, ragged: bool, hem: float) -> void:
		var grid: Array = []
		var out_sign := 1.0 if z0 > 0.0 else -1.0
		for r in rows + 1:
			var t := float(r) / float(rows)
			var line: Array[Vector3] = []
			for c in cols + 1:
				var u := float(c) / float(cols) * 2.0 - 1.0
				var y := lerpf(y0, y1, t)
				var z := lerpf(z0, z1, t) + out_sign * (0.012 * t * sin(u * 3.3 + t * 2.0) - 0.02 * (1.0 - u * u) * t)
				if ragged:
					y -= t * t * t * hem * (0.55 + 0.45 * sin(u * PI * 2.0 + 0.6))
					u *= 1.0 - 0.08 * t
				line.append(Vector3(u * lerpf(w0, w1, t), y, z))
			grid.append(line)
		var inside := Vector3(0, (y0 + y1) * 0.5, 1.0 if out_sign < 0.0 else -1.0)
		for r in rows:
			for c in cols:
				var e := 0.5 if r == rows - 1 else 0.0
				quad(grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c], inside, e)

	func to_mesh(inverse: Transform3D, flipped: bool, fit: _Fit, region: StringName) -> ArrayMesh:
		var count := points.size()
		var pos: Array[Vector3] = []
		pos.resize(count)
		for i in count:
			var p := fit.warp(points[i], region)
			if flipped:
				p.x = -p.x
			pos[i] = inverse * p
		# Area-weighted smooth normals, welded by position.
		var accum := {}
		for i in range(0, count, 3):
			var n := (pos[i + 2] - pos[i]).cross(pos[i + 1] - pos[i])
			if flipped:
				n = -n
			for k in 3:
				var key := Vector3i(roundi(pos[i + k].x * 20000.0), roundi(pos[i + k].y * 20000.0), roundi(pos[i + k].z * 20000.0))
				accum[key] = (accum[key] as Vector3 if accum.has(key) else Vector3.ZERO) + n
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, count, 3):
			var order := [0, 1, 2]
			if flipped:
				order = [0, 2, 1]
			for k in order:
				var q := pos[i + k]
				var key := Vector3i(roundi(q.x * 20000.0), roundi(q.y * 20000.0), roundi(q.z * 20000.0))
				var normal: Vector3 = (accum[key] as Vector3).normalized()
				if normal.is_zero_approx():
					normal = Vector3.UP
				st.set_normal(normal)
				st.set_color(Color(edges[i + k], sways[i + k], 0.0, 1.0))
				st.add_vertex(q)
		return st.commit()
