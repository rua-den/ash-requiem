extends AshEnemyModel
## Only the VI guard's rendered, already-licensed mesh. Preserve every vertex position,
## influence, index, clip and pose. Lighten selectively the weathered helm/shoulder plates.
## This is not a new enemy, a combat radius, a weapon attachment or a venue light.
static var _cache:Dictionary={}

func _ready()->void:
	super._ready()
	if skeleton==null:return
	for piece:MeshInstance3D in skeleton.find_children("*","MeshInstance3D",true,false):
		var src:=piece.mesh as ArrayMesh
		if src==null:continue
		var mats:Array[Material]=[]
		for s in src.get_surface_count():mats.append(piece.get_surface_override_material(s))
		piece.mesh=_polish(src)
		for s in mats.size():piece.set_surface_override_material(s,mats[s])
	# The existing body shader's LOCAL self-light, never WorldEnvironment or the ground.
	for part:Dictionary in body_materials:
		var material:=part.mat as ShaderMaterial
		if material!=null:material.set_shader_parameter(&"fill",0.34)

static func _polish(src:ArrayMesh)->ArrayMesh:
	var key:=src.get_rid()
	if _cache.has(key):return _cache[key]
	var result:=ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays:=src.surface_get_arrays(s)
		if arrays[Mesh.ARRAY_COLOR]!=null and arrays[Mesh.ARRAY_TEX_UV2]!=null:
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var dye:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			var finish:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
			for i in dye.size():
				var pt:=points[i]
				if dye[i].a>=0.98 or finish[i].x<0.30:continue
				# Native bind geometry: the warm helm and paired high plates are ash-bronze/steel,
				# not white bulbs. Hands, blade, buckle and cloth remain their original colors.
				var helmet:=pt.y>1.51 and absf(pt.x)<0.25
				var pauldron:=pt.y>1.25 and pt.y<1.61 and absf(pt.x)>0.16 and absf(pt.x)<0.44
				if not helmet and not pauldron:continue
				var old_alpha:=dye[i].a
				var light:=Color("968879").srgb_to_linear()
				dye[i]=dye[i].lerp(light,0.65 if helmet else 0.42)
				dye[i].a=old_alpha
			arrays[Mesh.ARRAY_COLOR]=dye
		var flags:=src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
		result.surface_set_material(result.get_surface_count()-1,src.surface_get_material(s))
	_cache[key]=result
	return result
