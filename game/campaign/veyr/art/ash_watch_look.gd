extends AshEnemyModel
## The chapter-I opening watch wears the existing licensed baked guard body.
## The source bake has one sword and a small buckler. Ordinary G is not the S
## shield enemy: remove precisely the buckler triangles, not the left hand.
## No rig, skin, vertex positions, collision, timing, or shared asset is altered.
static var _cache: Dictionary = {}

func _ready() -> void:
	super._ready()
	if skeleton == null:
		return
	for part: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh is ArrayMesh or part.skin == null:
			continue
		var materials: Array[Material] = []
		for s in part.mesh.get_surface_count():
			materials.append(part.get_surface_override_material(s))
		part.mesh = _ash_iron(part.mesh as ArrayMesh, part.skin, skeleton)
		for s in materials.size():
			part.set_surface_override_material(s, materials[s])
	# Existing enemy body shader only, no scene light/ground/global material.
	for entry: Dictionary in body_materials:
		var mat := entry.mat as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter(&"fill", 0.29)

## The authoring bake's _add_buckler rigid hand_l geometry uses precisely
## (self-light .06, metallic .25, roughness .55), unlike the bare hand.
## Drop only complete triangles whose three vertices match this signature.
static func is_buckler(arr: Array, i: int, skin: Skin, rig: Skeleton3D) -> bool:
	if arr[Mesh.ARRAY_COLOR] == null or arr[Mesh.ARRAY_TEX_UV] == null or arr[Mesh.ARRAY_TEX_UV2] == null or arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
		return false
	var colors: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var finish: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	if colors[i].a >= 0.5 or absf(uv[i].x - 0.06) > 0.001 or finish[i].distance_to(Vector2(0.25, 0.55)) > 0.001:
		return false
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var stride: int = bones.size() / colors.size()
	var bind: int = bones[i * stride]
	if weights[i * stride] < 0.999 or bind >= skin.get_bind_count():
		return false
	var name: StringName = skin.get_bind_name(bind)
	return name == &"hand_l" if name != &"" else skin.get_bind_bone(bind) == rig.find_bone(&"hand_l")

static func _ash_iron(source: ArrayMesh, skin: Skin, rig: Skeleton3D) -> ArrayMesh:
	var key: RID = source.get_rid()
	if _cache.has(key):
		return _cache[key]
	var result := ArrayMesh.new()
	for s in source.get_surface_count():
		var arr: Array = source.surface_get_arrays(s)
		var original: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var removed := PackedByteArray()
		removed.resize(points.size())
		for i in points.size():
			removed[i] = int(is_buckler(arr, i, skin, rig))
		var keep := PackedInt32Array()
		for i in range(0, original.size(), 3):
			# Body and buckler were appended as separate pieces by the authoring bake.
			# Never remove a mixed triangle.
			if removed[original[i]] and removed[original[i+1]] and removed[original[i+2]]:
				continue
			keep.append_array(PackedInt32Array([original[i], original[i+1], original[i+2]]))
		arr[Mesh.ARRAY_INDEX] = keep
		if arr[Mesh.ARRAY_COLOR] != null and arr[Mesh.ARRAY_TEX_UV2] != null:
			var dye: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var finish: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
			var ash_iron := Color("77838d").srgb_to_linear()
			var bronze := Color("a17d50").srgb_to_linear()
			for i in dye.size():
				var p: Vector3 = points[i]
				if dye[i].a >= 0.5 or finish[i].x < 0.30:
					continue
				var helm: bool = p.y > 1.51 and absf(p.x) < 0.25
				var shoulder: bool = p.y > 1.25 and p.y < 1.61 and absf(p.x) > 0.16 and absf(p.x) < 0.44
				if not helm and not shoulder:
					continue
				var alpha: float = dye[i].a
				var warm: bool = dye[i].r > dye[i].b * 1.6
				dye[i] = dye[i].lerp(bronze if warm else ash_iron, 0.70 if helm else 0.48)
				dye[i].a = alpha
			arr[Mesh.ARRAY_COLOR] = dye
		var flags: int = source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		result.surface_set_material(result.get_surface_count()-1, source.surface_get_material(s))
	_cache[key] = result
	return result
