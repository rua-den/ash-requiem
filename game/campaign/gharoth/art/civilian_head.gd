extends RefCounted
## Use the real uncovered head and neck only. The licensed peasant outfit already includes limbs
## and hands; rendering the superhero body under it caused skin to fight the cloth (same bind pose).
static var heads:Dictionary={}

static func from_skin(mesh:ArrayMesh,skin:Skin,rig:Skeleton3D)->ArrayMesh:
	var key:=mesh.get_rid()
	if heads.has(key):return heads[key]
	var keep:=PackedByteArray()
	for b in skin.get_bind_count():
		var id:=skin.get_bind_name(b)
		if id.is_empty():id=rig.get_bone_name(skin.get_bind_bone(b))
		keep.append(int(id in [&"Head",&"neck_01"]))
	var result:=ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(s)
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var per:=floori(float(bones.size())/verts.size())
		var eligible:=PackedByteArray();eligible.resize(verts.size())
		for v in verts.size():
			var head_weight:=0.0
			for j in per:
				if keep[bones[v*per+j]]:head_weight+=weights[v*per+j]
			eligible[v]=int(head_weight>0.50)
		var filtered:=PackedInt32Array()
		for i in range(0,indices.size(),3):
			if eligible[indices[i]] and eligible[indices[i+1]] and eligible[indices[i+2]]:
				filtered.append(indices[i]);filtered.append(indices[i+1]);filtered.append(indices[i+2])
		if filtered.is_empty():continue
		arrays[Mesh.ARRAY_INDEX]=filtered
		for slot in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3]:arrays[slot]=null
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per==8 else 0)
		result.surface_set_material(result.get_surface_count()-1,mesh.surface_get_material(s))
	heads[key]=result;return result
