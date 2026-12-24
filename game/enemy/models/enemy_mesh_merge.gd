class_name AshEnemyMeshMerge
extends RefCounted
## Folds a KayKit skeleton's many meshes into one, so a body costs a few draw calls instead of one per part: the
## skinned parts, the rigid ones hanging on bones (hat, hood, cape, helmet) and the hand props. A rigid part is
## bound wholly to its bone, so it moves exactly as it did on its attachment. One surface per texture; the eyes stay
## a mesh of their own (they glow and cast no shadow). The merged mesh is built once per look, at pool prewarm,
## and shared; materials stay per instance (AshEnemyModel). Presentation only; no source asset is copied to disk.

static var _cache: Dictionary = {}
## The surface material of a prop made only of plain colours (merge_static).
static var _flat_material: StandardMaterial3D

## Replaces the loose meshes under `skeleton` (bone attachments included) with a single skinned "Body" mesh.
## `key` identifies the combination of rig, hidden parts and props, which all share one mesh.
static func merge_body(skeleton: Skeleton3D, key: String) -> void:
	var parts: Array[MeshInstance3D] = []
	var skin: Skin = null
	for node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if not String(mi.name).contains("Eyes") and _bone_of(mi, skeleton) != &"?":
			parts.append(mi)
			if skin == null:
				skin = mi.skin
	if skin == null:
		return # nothing skinned to merge into: leave the model as imported
	# One mesh has one Skin: a part bound to another one stays loose.
	parts = parts.filter(func(mi: MeshInstance3D) -> bool: return mi.skin == null or mi.skin == skin)
	if not _cache.has(key):
		var groups: Dictionary = {} # albedo texture -> {material, arrays}
		# Plain-coloured parts (our own headgear) go last: they join a textured surface as vertex colour, at no extra draw.
		var ordered := parts.duplicate()
		ordered.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return not _is_flat(a) and _is_flat(b))
		for mi: MeshInstance3D in ordered:
			var bone := _bone_of(mi, skeleton)
			var xf := Transform3D.IDENTITY
			var bind := -1
			if not bone.is_empty():
				bind = _bind_of(skin, skeleton, bone)
				# final = bone pose * bind pose * vertex, and the part sat at bone pose * local * vertex.
				xf = skin.get_bind_pose(bind).affine_inverse() * _local_to(mi, _attachment_of(mi, skeleton))
			for s in mi.mesh.get_surface_count():
				_append(groups, mi.get_active_material(s), mi.mesh.surface_get_arrays(s), xf, bind)
		_cache[key] = _build(groups)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _cache[key]
	body.skin = skin
	for mi in parts:
		var attachment := _attachment_of(mi, skeleton)
		mi.free()
		if attachment != null and attachment.find_children("*", "MeshInstance3D", true, false).is_empty():
			attachment.free()
	skeleton.add_child(body)
	body.skeleton = NodePath("..")

## Merges sibling meshes that share a material (plain-coloured ones share one, whatever their colours) inside a prop that stays a node of its own (the lancer's spear aims
## itself): the parent keeps moving them as one.
static func merge_static(prop: Node, key: String) -> void:
	var by_parent: Dictionary = {}
	for node in prop.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.get_child_count() == 0 and mi.mesh.get_surface_count() == 1:
			var group: Array = [mi.get_parent(), null if _is_flat(mi) else mi.get_active_material(0)]
			by_parent.get_or_add(group, []).append(mi)
	for group: Array in by_parent:
		var list: Array = by_parent[group]
		if list.size() < 2:
			continue
		var cache_key := "%s/%s/%s" % [key, prop.get_path_to(group[0]), list[0].name]
		if not _cache.has(cache_key):
			var groups: Dictionary = {}
			for mi: MeshInstance3D in list:
				_append(groups, mi.get_active_material(0), mi.mesh.surface_get_arrays(0), mi.transform, -1)
			_cache[cache_key] = _build(groups)
		var merged := list[0] as MeshInstance3D
		merged.material_override = null
		merged.transform = Transform3D.IDENTITY
		merged.mesh = _cache[cache_key]
		for n in range(1, list.size()):
			(list[n] as MeshInstance3D).free()

## "" for a skinned mesh, the bone name for one on a bone attachment, "?" for anything that must stay as it is
## (it, or a node above it, runs a script and may move on its own).
static func _bone_of(mi: MeshInstance3D, skeleton: Skeleton3D) -> StringName:
	var node: Node = mi
	while node != skeleton:
		if node.get_script() != null:
			return &"?"
		node = node.get_parent()
	var attachment := _attachment_of(mi, skeleton)
	if attachment != null:
		return StringName(attachment.bone_name)
	return &"" if mi.skin != null else &"?"

static func _attachment_of(node: Node, skeleton: Skeleton3D) -> BoneAttachment3D:
	while node != skeleton:
		if node is BoneAttachment3D:
			return node as BoneAttachment3D
		node = node.get_parent()
	return null

static func _local_to(node: Node3D, ancestor: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while node != ancestor:
		xf = node.transform * xf
		node = node.get_parent() as Node3D
	return xf

## Index of the skin bind that follows `bone`.
static func _bind_of(skin: Skin, skeleton: Skeleton3D, bone: StringName) -> int:
	for bind in skin.get_bind_count():
		if skin.get_bind_name(bind) == bone or skin.get_bind_bone(bind) == skeleton.find_bone(bone):
			return bind
	push_error("AshEnemyMeshMerge: no skin bind for bone %s" % bone)
	return 0

## Appends one surface to the group of its texture, moved by `xf`; `bind` >= 0 skins it rigidly to that bind.
static func _append(groups: Dictionary, material: Material, source: Array, xf: Transform3D, bind: int) -> void:
	var standard := material as StandardMaterial3D
	var texture: Variant = standard.albedo_texture
	var group_key: Variant = texture
	if texture == null:
		# Vertex colour in the first textured surface, or a plain-colour surface of its own when there is none.
		group_key = groups.keys()[0] if not groups.is_empty() else &"flat"
		if group_key is StringName:
			material = _plain_surface()
	if not groups.has(group_key):
		var empty: Array = []
		empty.resize(Mesh.ARRAY_MAX)
		empty[Mesh.ARRAY_VERTEX] = PackedVector3Array()
		empty[Mesh.ARRAY_NORMAL] = PackedVector3Array()
		empty[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
		empty[Mesh.ARRAY_INDEX] = PackedInt32Array()
		groups[group_key] = {"material": material, "arrays": empty}
	var out: Array = groups[group_key]["arrays"]
	var verts: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var count := verts.size()
	var first: int = (out[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var turn := Transform3D(xf.basis.orthonormalized(), Vector3.ZERO)
	out[Mesh.ARRAY_VERTEX].append_array(xf * verts)
	out[Mesh.ARRAY_NORMAL].append_array(turn * (source[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var uv: Variant = source[Mesh.ARRAY_TEX_UV]
	if uv == null:
		uv = PackedVector2Array()
		uv.resize(count)
	if texture == null:
		uv = PackedVector2Array()
		uv.resize(count) # UV.x is self light in the shader's vertex-colour path
		_append_colors(out, first, count, standard)
	elif out[Mesh.ARRAY_COLOR] != null:
		_append_colors(out, first, count, null)
	out[Mesh.ARRAY_TEX_UV].append_array(uv)
	var index: Variant = source[Mesh.ARRAY_INDEX]
	if index == null:
		index = PackedInt32Array(range(count))
	for i: int in index:
		out[Mesh.ARRAY_INDEX].append(first + i)
	var bones: Variant = source[Mesh.ARRAY_BONES]
	var weights: Variant = source[Mesh.ARRAY_WEIGHTS]
	if bind >= 0:
		bones = PackedInt32Array()
		bones.resize(count * 4)
		bones.fill(bind)
		weights = PackedFloat32Array()
		weights.resize(count * 4)
		for i in count:
			weights[i * 4] = 1.0
	if bones != null:
		if out[Mesh.ARRAY_BONES] == null:
			out[Mesh.ARRAY_BONES] = PackedInt32Array()
			out[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
		out[Mesh.ARRAY_BONES].append_array(bones)
		out[Mesh.ARRAY_WEIGHTS].append_array(weights)

static func _is_flat(mi: MeshInstance3D) -> bool:
	var material := mi.get_active_material(0) as StandardMaterial3D
	return material != null and material.albedo_texture == null

## The vertex-colour contract of enemy_model.gdshader: COLOR.a below 0.5 marks an untextured vertex (0.25 keeps the
## full rim), COLOR.rgb is its linear colour, UV2 its metallic and roughness. Textured vertices are padded with
## white, alpha 1, so a surface without any plain part carries no colour array at all.
static func _append_colors(out: Array, first: int, count: int, plain: StandardMaterial3D) -> void:
	if out[Mesh.ARRAY_COLOR] == null:
		var white := PackedColorArray()
		white.resize(first)
		white.fill(Color.WHITE)
		var none := PackedVector2Array()
		none.resize(first)
		out[Mesh.ARRAY_COLOR] = white
		out[Mesh.ARRAY_TEX_UV2] = none
	var colors := PackedColorArray()
	colors.resize(count)
	var surface := PackedVector2Array()
	surface.resize(count)
	var color := Color.WHITE
	if plain != null:
		color = plain.albedo_color.srgb_to_linear()
		color.a = 0.25
		surface.fill(Vector2(plain.metallic, plain.roughness))
	colors.fill(color)
	out[Mesh.ARRAY_COLOR].append_array(colors)
	out[Mesh.ARRAY_TEX_UV2].append_array(surface)

static func _plain_surface() -> StandardMaterial3D:
	if _flat_material == null:
		_flat_material = StandardMaterial3D.new()
		_flat_material.albedo_color = Color(0.5, 0.5, 0.5) # the rest tint a status colour is measured against
		_flat_material.set_meta(&"own_tint", true)
	return _flat_material

static func _build(groups: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for group: Dictionary in groups.values():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, group["arrays"])
		mesh.surface_set_material(mesh.get_surface_count() - 1, group["material"])
	return mesh
