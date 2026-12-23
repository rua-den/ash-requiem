class_name AshEnemyMeshMerge
extends RefCounted
## Folds a KayKit skeleton's many meshes into one, so a body costs a few draw calls instead of one per part: the
## skinned parts, the rigid ones hanging on bones (hat, hood, cape, helmet) and the hand props. A rigid part is
## bound wholly to its bone, so it moves exactly as it did on its attachment. One surface per texture; the eyes stay
## a mesh of their own (they glow and cast no shadow). The merged mesh is built once per look, at pool prewarm,
## and shared; materials stay per instance (AshEnemyModel). Presentation only; no source asset is copied to disk.

static var _cache: Dictionary = {}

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
		for mi in parts:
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

## A copy of `skin` whose bind for `bone` is scaled about the bone's own origin, so everything riding it (skinned or
## rigid) resizes together. The bone itself is left alone: the clips key its scale. `skin` is shared and not written.
static func scaled_skin(skin: Skin, skeleton: Skeleton3D, bone: StringName, factor: float) -> Skin:
	var out := skin.duplicate() as Skin
	var bind := _bind_of(out, skeleton, bone)
	out.set_bind_pose(bind, Transform3D(Basis.from_scale(Vector3.ONE * factor)) * out.get_bind_pose(bind))
	return out

## Merges sibling meshes that share a material inside a prop that stays a node of its own (the lancer's spear aims
## itself): the parent keeps moving them as one.
static func merge_static(prop: Node, key: String) -> void:
	var by_parent: Dictionary = {}
	for node in prop.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.get_child_count() == 0 and mi.mesh.get_surface_count() == 1:
			var group: Array = [mi.get_parent(), mi.get_active_material(0)]
			by_parent.get_or_add(group, []).append(mi)
	for group: Array in by_parent:
		var list: Array = by_parent[group]
		if list.size() < 2:
			continue
		var cache_key := "%s/%s/%s" % [key, prop.get_path_to(group[0]), list[0].name]
		if not _cache.has(cache_key):
			var groups: Dictionary = {}
			for mi: MeshInstance3D in list:
				_append(groups, group[1], mi.mesh.surface_get_arrays(0), mi.transform, -1)
			_cache[cache_key] = _build(groups)
		var merged := list[0] as MeshInstance3D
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
	var texture: Variant = (material as StandardMaterial3D).albedo_texture
	var group_key: Variant = texture if texture != null else material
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

static func _build(groups: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for group: Dictionary in groups.values():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, group["arrays"])
		mesh.surface_set_material(mesh.get_surface_count() - 1, group["material"])
	return mesh
