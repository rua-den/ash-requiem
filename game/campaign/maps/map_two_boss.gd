extends RefCounted
## Campaign-only identity and the encounter tell (world metres at floor level). Varkhan's armour and crown are
## part of his baked rig (game/enemy/models/baked/varkhan.scn).

static func configure(enemy: Node) -> void:
	if enemy == null or not enemy.has_method("get_threat") or enemy.get("nameplate") == null:
		return
	enemy.set_meta(&"campaign_boss", true)
	enemy.set_meta(&"campaign_boss_id", &"varkhan")
	enemy.add_to_group(&"campaign_boss")

static func _fit(parent: Node3D, label: String, shape: Mesh, point: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = shape
	part.material_override = material
	part.position = point
	part.scale = size
	parent.add_child(part)
	return part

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
	plate.position.y = 4.95
	plate.render_priority = 8
	host.add_child(plate)
	return plate
