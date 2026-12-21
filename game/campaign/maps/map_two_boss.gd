extends RefCounted
## Campaign-only identity and original bellfoundry regalia. Geometry is authored here, not a downloaded
## skin. Sizes for armor are in rig-local metres; the encounter tell is in world metres at floor level.

static func configure(enemy: Node) -> void:
	if enemy == null or not enemy.has_method("get_threat") or enemy.get("nameplate") == null:
		return
	enemy.set_meta(&"campaign_boss", true)
	enemy.set_meta(&"campaign_boss_id", &"varkhan")
	enemy.add_to_group(&"campaign_boss")

static func _metal(color: Color, warmth := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.56
	mat.roughness = 0.59
	if warmth > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = warmth
	return mat

static func _fit(parent: Node3D, label: String, shape: Mesh, point: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = shape
	part.material_override = material
	part.position = point
	part.scale = size
	parent.add_child(part)
	return part

static func _frustum(top: float, bottom: float, length: float, faces: int) -> CylinderMesh:
	var geo := CylinderMesh.new()
	geo.top_radius = top
	geo.bottom_radius = bottom
	geo.height = length
	geo.radial_segments = faces
	geo.rings = 0
	return geo

static func _socket(rig: Skeleton3D, bone: String) -> BoneAttachment3D:
	if rig.find_bone(bone) < 0:
		return null
	var slot := BoneAttachment3D.new()
	slot.name = "Foundry_" + bone.replace(".", "_")
	slot.bone_name = bone
	rig.add_child(slot)
	return slot

static func mount_regalia(model: AshEnemyModel) -> void:
	if model == null or model.skeleton == null:
		return
	var rig := model.skeleton
	var helm := _socket(rig, "head")
	var cuirass := _socket(rig, "chest")
	if helm == null or cuirass == null:
		return
	var iron := _metal(Color("#332D39"))
	var copper := _metal(Color("#9D5840"))
	var bronze := _metal(Color("#CA9358"))
	var ember := _metal(Color("#FFAB48"), 0.74)
	# Flared, open-crown bell: the face and ember eyes stay readable below the lip.
	_fit(helm, "BellLip", _frustum(0.216, 0.263, 0.075, 12), Vector3(0,0.213,0), Vector3(1,1,0.84), bronze)
	_fit(helm, "IronCirclet", _frustum(0.205, 0.22, 0.096, 12), Vector3(0,0.287,0), Vector3(1,1,0.84), iron)
	for i in 6:
		var a := float(i) * TAU / 6.0
		var tine := _fit(helm, "CrownTine%d" % i, _frustum(0.014,0.049,0.232 if i%2 == 0 else 0.18,4),
				Vector3(sin(a)*0.182,0.369,cos(a)*0.153), Vector3.ONE, bronze if i%2 == 0 else copper)
		tine.rotation.z = -sin(a)*0.26
		tine.rotation.x = cos(a)*0.26
	# Chest plates follow the animated chest. Individual forgings expose a narrow glowing bell seam.
	_fit(cuirass, "ForgedGorget", _frustum(0.184,0.292,0.125,8), Vector3(0,0.099,0.01), Vector3(1,1,0.7), iron)
	for side in [-1.0,1.0]:
		var suffix: String = "L" if side < 0 else "R"
		var plate := _fit(cuirass, "BellPlate"+suffix, _frustum(0.105,0.146,0.259,6),
				Vector3(side*0.097,-0.015,0.11), Vector3(1,1,0.55), copper)
		plate.rotation.z = -side*0.22
		# On the chest just above the arm sockets, not on flailing upper-arm local axes.
		_fit(cuirass,"ShoulderLip"+suffix,_frustum(0.117,0.178,0.096,8),
				Vector3(0.245*side,0.10,0),Vector3(1.12,1.0,0.86),bronze)
		_fit(cuirass,"ShoulderMantle"+suffix,_frustum(0.07,0.138,0.111,8),
				Vector3(0.245*side,0.192,0),Vector3(1.16,1.0,0.90),iron)
	var core := _fit(cuirass, "FoundryClapper", _frustum(0.052,0.014,0.18,4),
			Vector3(0,-0.021,0.202),Vector3(1,1,0.68),ember)
	core.rotation.y = PI*0.25

static func make_sweep_ring(host: Node3D, radius: float) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.outer_radius = radius
	ring.inner_radius = radius - 0.095
	ring.rings = 80
	ring.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#FFA35A")
	var mesh := _fit(host, "BellSweepBoundary", ring, Vector3(0,0.055,0), Vector3(1,0.25,1), mat)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.hide()
	return mesh

static func make_nameplate(host: Node3D) -> Label3D:
	var plate := Label3D.new()
	plate.name = "VarkhanNameplate"
	plate.text = "VARKHAN  ·  THE BELLFOUNDRY COLOSSUS"
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.no_depth_test = true
	plate.font_size = 52
	plate.pixel_size = 0.0038
	plate.outline_size = 12
	plate.modulate = Color("#FADCB4")
	plate.outline_modulate = Color("#261921")
	plate.position.y = 6.23
	plate.render_priority = 8
	host.add_child(plate)
	return plate
