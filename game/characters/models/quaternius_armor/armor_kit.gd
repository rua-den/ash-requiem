class_name AshArmorKit
extends RefCounted
## Original procedural armor kit for the Quaternius Superhero skeleton (65-bone UE-style rig).
## Pieces are flat-shaded ArrayMeshes built at load (bevelled boxes, lathes, cloth strips), cached
## per piece and side in bone-local space, and parented through BoneAttachment3D nodes. The body
## gets a vertex mask (baked from bone weights) so covered areas fade to under-armor cloth.
##   var kit := AshArmorKit.apply(skeleton, &"heavy_plate")
## Calling apply again replaces the previous kit and restores the body first.

const KIT_NAME := "AshArmorKit"
const META_BODY := "_ash_armor_body"
const SHADER := preload("res://game/characters/models/quaternius_armor/armor_kit.gdshader")
const BODY_SHADER := preload("res://game/characters/models/quaternius_armor/armor_body.gdshader")
const FRONT := Vector3(0.0, 0.0, 1.0)
const METAL := 0
const CLOTH := 1

## piece id -> [bone (or bone prefix when sided), sided, material kind]
const PIECES := {
	&"helm": ["Head", false, METAL],
	&"hood": ["Head", false, CLOTH],
	&"hood_ragged": ["Head", false, CLOTH],
	&"gorget": ["neck_01", false, METAL],
	&"pauldron_heavy": ["upperarm", true, METAL],
	&"pauldron_light": ["upperarm", true, CLOTH],
	&"cuirass_heavy": ["spine_03", false, METAL],
	&"cuirass_light": ["spine_03", false, CLOTH],
	&"mantle": ["spine_03", false, CLOTH],
	&"fauld": ["pelvis", false, METAL],
	&"vambrace": ["lowerarm", true, METAL],
	&"wrap_arm": ["lowerarm", true, CLOTH],
	&"cuisse": ["thigh", true, METAL],
	&"greave": ["calf", true, METAL],
	&"wrap_leg": ["calf", true, CLOTH],
	&"boot": ["foot", true, METAL],
	&"boot_cloth": ["foot", true, CLOTH],
	&"cape_upper": ["spine_03", false, CLOTH],
	&"cape_lower": ["pelvis", false, CLOTH],
	&"cape_upper_ragged": ["spine_03", false, CLOTH],
	&"cape_lower_ragged": ["pelvis", false, CLOTH],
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
		"pieces": [&"hood", &"pauldron_light", &"cuirass_light", &"wrap_arm", &"boot", &"cape_upper", &"cape_lower"],
		"metal": {"base": Color(0.24, 0.22, 0.2), "trim": Color(0.35, 0.27, 0.16), "wear": Color(0.5, 0.46, 0.4), "metallic": 0.35, "rough": 0.7, "grime": 0.6, "wear_amount": 0.7},
		"cloth": {"base": Color(0.13, 0.15, 0.14), "trim": Color(0.22, 0.2, 0.15), "wear": Color(0.3, 0.3, 0.27), "metallic": 0.0, "rough": 0.95, "grime": 0.55, "wear_amount": 0.25},
		"rim": Color(1.0, 0.55, 0.25),
		"cover": {"spine_01": 1.0, "spine_02": 1.0, "spine_03": 1.0, "neck_01": 0.8, "lowerarm_l": 1.0, "lowerarm_r": 1.0, "calf_l": 0.8, "calf_r": 0.8, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0},
	},
	&"ragged_cloth": {
		"pieces": [&"hood_ragged", &"mantle", &"wrap_arm", &"wrap_leg", &"boot_cloth", &"cape_upper_ragged", &"cape_lower_ragged"],
		"metal": {"base": Color(0.2, 0.2, 0.19), "trim": Color(0.3, 0.26, 0.2), "wear": Color(0.45, 0.43, 0.4), "metallic": 0.3, "rough": 0.8, "grime": 0.7, "wear_amount": 0.5},
		"cloth": {"base": Color(0.2, 0.17, 0.13), "trim": Color(0.3, 0.12, 0.08), "wear": Color(0.38, 0.34, 0.28), "metallic": 0.0, "rough": 1.0, "grime": 0.7, "wear_amount": 0.3},
		"rim": Color(1.0, 0.45, 0.15),
		"cover": {"spine_01": 0.9, "spine_02": 0.9, "spine_03": 0.9, "pelvis": 0.8, "neck_01": 0.7, "lowerarm_l": 0.9, "lowerarm_r": 0.9, "calf_l": 0.9, "calf_r": 0.9, "foot_l": 1.0, "foot_r": 1.0, "ball_l": 1.0, "ball_r": 1.0, "thigh_l": 0.6, "thigh_r": 0.6},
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
			instance.mesh = _piece_mesh(skeleton, piece, side, bone)
			instance.material_override = materials[info[2]]
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			attachment.add_child(instance)
	_cover_body(skeleton, data["cover"], data["metal"], data["rim"])
	return root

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
	material.set_shader_parameter("under_color", (palette["base"] as Color).darkened(0.65))
	skeleton.set_meta(META_BODY, {"instance": body, "mesh": original})
	body.mesh = covered
	body.set_surface_override_material(0, material)

# --- Piece meshes ------------------------------------------------------------------------------

static func _piece_mesh(skeleton: Skeleton3D, piece: StringName, side: float, bone: int) -> ArrayMesh:
	var key := "%s|%s" % [piece, side]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var builder := _Builder.new()
	builder.mirror = side < 0.0
	_build_piece(builder, piece)
	var mesh := builder.to_mesh(skeleton.get_bone_global_rest(bone).affine_inverse(), builder.mirror)
	_mesh_cache[key] = mesh
	return mesh

## Geometry is authored in skeleton rest space (T-pose, +Z front, left = +X) for the left side.
static func _build_piece(b: _Builder, piece: StringName) -> void:
	match piece:
		&"helm":
			b.lathe(Vector3(0, 1.62, -0.005), Vector3(0, 1.86, -0.01), [Vector4(0.0, 0.1, 0.115, 1.0), Vector4(0.14, 0.108, 0.122, 0.0), Vector4(0.5, 0.108, 0.128, 0.0), Vector4(0.8, 0.088, 0.105, 0.0), Vector4(1.0, 0.02, 0.03, 1.0)], 10)
			b.box(Vector3(0, 1.745, 0.115), Vector3(0.1, 0.016, 0.026), 0.006)
			b.box(Vector3(0, 1.69, 0.12), Vector3(0.014, 0.05, 0.016), 0.005)
			b.box(Vector3(0, 1.86, -0.03), Vector3(0.012, 0.035, 0.09), 0.005)
		&"hood":
			b.lathe(Vector3(0, 1.5, -0.01), Vector3(0, 1.87, -0.025), [Vector4(0.0, 0.135, 0.145, 1.0), Vector4(0.2, 0.118, 0.13, 0.0), Vector4(0.45, 0.125, 0.145, 0.0), Vector4(0.7, 0.12, 0.14, 0.0), Vector4(0.9, 0.085, 0.1, 0.0), Vector4(1.0, 0.02, 0.03, 0.0)], 10, true, 0.62, 2)
		&"hood_ragged":
			b.lathe(Vector3(0, 1.44, -0.01), Vector3(0, 1.88, -0.04), [Vector4(0.0, 0.2, 0.19, 1.0), Vector4(0.15, 0.15, 0.16, 0.0), Vector4(0.35, 0.125, 0.145, 0.0), Vector4(0.6, 0.13, 0.15, 0.0), Vector4(0.85, 0.095, 0.115, 0.0), Vector4(1.0, 0.015, 0.04, 0.0)], 9, true, 0.55, 2)
		&"gorget":
			b.lathe(Vector3(0, 1.49, -0.03), Vector3(0, 1.6, -0.03), [Vector4(0.0, 0.135, 0.115, 1.0), Vector4(0.5, 0.105, 0.095, 0.0), Vector4(1.0, 0.085, 0.082, 1.0)], 10, false)
		&"pauldron_heavy":
			b.lathe(Vector3(0.09, 1.46, -0.07), Vector3(0.345, 1.45, -0.07), [Vector4(0.0, 0.07, 0.07, 1.0), Vector4(0.28, 0.125, 0.135, 0.0), Vector4(0.55, 0.14, 0.15, 0.0), Vector4(0.8, 0.125, 0.135, 0.0), Vector4(1.0, 0.1, 0.108, 1.0)], 9)
			b.lathe(Vector3(0.2, 1.575, -0.07), Vector3(0.215, 1.69, -0.07), [Vector4(0.0, 0.04, 0.04, 1.0), Vector4(1.0, 0.004, 0.004, 1.0)], 6)
		&"pauldron_light":
			b.lathe(Vector3(0.13, 1.47, -0.07), Vector3(0.3, 1.455, -0.07), [Vector4(0.0, 0.08, 0.085, 1.0), Vector4(0.4, 0.112, 0.12, 0.0), Vector4(0.75, 0.105, 0.112, 0.0), Vector4(1.0, 0.085, 0.09, 1.0)], 8)
		&"cuirass_heavy":
			b.lathe(Vector3(0, 1.08, -0.015), Vector3(0, 1.51, -0.005), [Vector4(0.0, 0.168, 0.13, 1.0), Vector4(0.15, 0.185, 0.14, 0.0), Vector4(0.55, 0.205, 0.155, 0.0), Vector4(0.85, 0.2, 0.15, 0.0), Vector4(1.0, 0.165, 0.125, 1.0)], 10, false)
			b.box(Vector3(0, 1.33, 0.15), Vector3(0.016, 0.13, 0.026), 0.007)
			b.box(Vector3(0, 1.4, 0.145), Vector3(0.12, 0.014, 0.024), 0.006)
		&"cuirass_light":
			b.lathe(Vector3(0, 1.12, -0.015), Vector3(0, 1.49, -0.005), [Vector4(0.0, 0.165, 0.125, 1.0), Vector4(0.2, 0.175, 0.132, 0.0), Vector4(0.7, 0.195, 0.148, 0.0), Vector4(1.0, 0.16, 0.125, 1.0)], 9, false)
			b.box(Vector3(0, 1.13, 0.0), Vector3(0.19, 0.022, 0.15), 0.008)
		&"mantle":
			b.lathe(Vector3(0, 1.37, -0.01), Vector3(0, 1.55, -0.03), [Vector4(0.0, 0.25, 0.2, 1.0), Vector4(0.45, 0.2, 0.17, 0.0), Vector4(1.0, 0.11, 0.1, 0.0)], 9, false)
		&"fauld":
			b.lathe(Vector3(0, 0.86, -0.04), Vector3(0, 1.1, -0.03), [Vector4(0.0, 0.215, 0.165, 1.0), Vector4(0.45, 0.2, 0.155, 0.0), Vector4(1.0, 0.17, 0.13, 1.0)], 10, false)
		&"vambrace":
			b.lathe(Vector3(0.45, 1.46, -0.07), Vector3(0.7, 1.46, -0.07), [Vector4(0.0, 0.06, 0.06, 1.0), Vector4(0.15, 0.07, 0.07, 0.0), Vector4(0.85, 0.056, 0.056, 0.0), Vector4(1.0, 0.052, 0.052, 1.0)], 8, false)
			b.box(Vector3(0.45, 1.46, -0.07), Vector3(0.025, 0.07, 0.07), 0.012)
		&"wrap_arm":
			b.lathe(Vector3(0.47, 1.46, -0.07), Vector3(0.69, 1.46, -0.07), [Vector4(0.0, 0.058, 0.058, 1.0), Vector4(0.5, 0.062, 0.062, 0.0), Vector4(1.0, 0.05, 0.05, 1.0)], 7, false)
		&"cuisse":
			b.lathe(Vector3(0.11, 0.95, -0.04), Vector3(0.11, 0.56, -0.04), [Vector4(0.0, 0.108, 0.108, 1.0), Vector4(0.15, 0.115, 0.115, 0.0), Vector4(0.6, 0.095, 0.095, 0.0), Vector4(1.0, 0.078, 0.078, 1.0)], 8, false)
		&"greave":
			b.lathe(Vector3(0.11, 0.52, -0.045), Vector3(0.11, 0.11, -0.06), [Vector4(0.0, 0.085, 0.085, 1.0), Vector4(0.2, 0.082, 0.092, 0.0), Vector4(0.8, 0.056, 0.062, 0.0), Vector4(1.0, 0.052, 0.052, 1.0)], 8, false)
			b.box(Vector3(0.11, 0.55, 0.045), Vector3(0.062, 0.05, 0.036), 0.016)
		&"wrap_leg":
			b.lathe(Vector3(0.11, 0.46, -0.045), Vector3(0.11, 0.12, -0.06), [Vector4(0.0, 0.08, 0.08, 1.0), Vector4(0.4, 0.075, 0.082, 0.0), Vector4(1.0, 0.052, 0.054, 1.0)], 7, false)
		&"boot":
			b.box(Vector3(0.11, 0.06, 0.03), Vector3(0.056, 0.06, 0.14), 0.014)
			b.lathe(Vector3(0.11, 0.08, -0.075), Vector3(0.11, 0.2, -0.065), [Vector4(0.0, 0.068, 0.07, 1.0), Vector4(1.0, 0.06, 0.062, 1.0)], 8, false)
		&"boot_cloth":
			b.box(Vector3(0.11, 0.055, 0.03), Vector3(0.05, 0.055, 0.135), 0.01)
			b.lathe(Vector3(0.11, 0.08, -0.075), Vector3(0.11, 0.17, -0.065), [Vector4(0.0, 0.062, 0.064, 1.0), Vector4(1.0, 0.056, 0.058, 1.0)], 7, false)
		&"cape_upper":
			b.cape(1.5, 1.1, -0.145, -0.17, 0.17, 0.21, 4, 5, false)
		&"cape_lower":
			b.cape(1.2, 0.62, -0.182, -0.2, 0.2, 0.26, 5, 5, false)
		&"cape_upper_ragged":
			b.cape(1.5, 1.1, -0.145, -0.17, 0.18, 0.23, 4, 6, true)
		&"cape_lower_ragged":
			b.cape(1.2, 0.5, -0.182, -0.2, 0.21, 0.3, 6, 6, true)

class _Builder extends RefCounted:
	var points := PackedVector3Array()
	var edges := PackedFloat32Array()
	var mirror := false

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

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, e := 0.0) -> void:
		tri(a, b, c, inside, e, e, e)
		tri(a, c, d, inside, e, e, e)

	func _box_point(center: Vector3, half: Vector3, bevel: float, s: Vector3, axis: int) -> Vector3:
		var v := Vector3.ZERO
		for k in 3:
			v[k] = s[k] * (half[k] if k == axis else half[k] - bevel)
		return center + v

	func box(center: Vector3, half: Vector3, bevel: float) -> void:
		var signs: Array[float] = [-1.0, 1.0]
		for axis in 3:
			var j := (axis + 1) % 3
			var k := (axis + 2) % 3
			for sa in signs:
				var corner := func(sj: float, sk: float) -> Vector3:
					var s := Vector3.ZERO
					s[axis] = sa
					s[j] = sj
					s[k] = sk
					return _box_point(center, half, bevel, s, axis)
				quad(corner.call(-1.0, -1.0), corner.call(1.0, -1.0), corner.call(1.0, 1.0), corner.call(-1.0, 1.0), center, 0.0)
				for sj in signs:
					# Bevel strip between face `axis` and face `j` along axis k.
					var strip := func(sk: float, which: int) -> Vector3:
						var s := Vector3.ZERO
						s[axis] = sa
						s[j] = sj
						s[k] = sk
						return _box_point(center, half, bevel, s, which)
					quad(strip.call(-1.0, axis), strip.call(-1.0, j), strip.call(1.0, j), strip.call(1.0, axis), center, 1.0)
		for sx in signs:
			for sy in signs:
				for sz in signs:
					var s := Vector3(sx, sy, sz)
					tri(_box_point(center, half, bevel, s, 0), _box_point(center, half, bevel, s, 1), _box_point(center, half, bevel, s, 2), center, 1.0, 1.0, 1.0)

	## Rings are Vector4(t along a->b, radius along the sideways axis, radius along the front axis, edge).
	func lathe(a: Vector3, b: Vector3, rings: Array, sides := 8, caps := true, open_half_angle := 0.0, open_from := 99) -> void:
		var up := (b - a).normalized()
		var fwd := FRONT if absf(up.dot(FRONT)) < 0.9 else Vector3.UP
		fwd = (fwd - up * fwd.dot(up)).normalized()
		var right := up.cross(fwd)
		var inside := a.lerp(b, 0.5)
		var ring_points: Array = []
		for ring in rings:
			var r: Vector4 = ring
			var center := a.lerp(b, r.x)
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
					tri(center, ps[s], ps[(s + 1) % sides], inside, 1.0, 1.0, 1.0)

	## A hanging cloth strip behind the body; double sided via the shader, optional ragged hem.
	func cape(y0: float, y1: float, z0: float, z1: float, w0: float, w1: float, rows: int, cols: int, ragged: bool) -> void:
		var grid: Array = []
		for r in rows + 1:
			var t := float(r) / float(rows)
			var line: Array[Vector3] = []
			for c in cols + 1:
				var u := float(c) / float(cols) * 2.0 - 1.0
				var y := lerpf(y0, y1, t)
				var z := lerpf(z0, z1, t) - 0.015 * sin(u * 2.4 + t * 3.0)
				if ragged:
					var noise := fposmod(sin(float(c) * 12.9898 + float(r) * 78.233) * 43758.5453, 1.0)
					y -= t * t * (0.02 + 0.11 * noise) * (1.0 if c % 2 == 0 else 0.45)
					u *= 1.0 - 0.1 * t
				line.append(Vector3(u * lerpf(w0, w1, t), y, z))
			grid.append(line)
		var inside := Vector3(0, (y0 + y1) * 0.5, 1.0)
		for r in rows:
			for c in cols:
				var e := 1.0 if r == rows - 1 else 0.0
				quad(grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c], inside, e)

	func to_mesh(inverse: Transform3D, flipped: bool) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, points.size(), 3):
			var p: Array[Vector3] = [points[i], points[i + 1], points[i + 2]]
			var e: Array[float] = [edges[i], edges[i + 1], edges[i + 2]]
			if flipped:
				for k in 3:
					p[k].x = -p[k].x
				var swap := p[1]
				p[1] = p[2]
				p[2] = swap
				var swap_edge := e[1]
				e[1] = e[2]
				e[2] = swap_edge
			for k in 3:
				p[k] = inverse * p[k]
			var normal := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
			for k in 3:
				st.set_smooth_group(-1)
				st.set_normal(normal)
				st.set_color(Color(e[k], 0.0, 0.0, 1.0))
				st.add_vertex(p[k])
		return st.commit()
