extends RefCounted
## Framebuffer-only comparison of two exact loam shaders in the same paused world.
const LIVE := preload("res://game/campaign/gharoth/art/loam.gdshader")
const SURFACES: Array[String] = ["Loam", "SplitTrunk", "Ravine-1", "Ravine1", "Hollow", "Tangle"]
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]
const ZOOMS: Array[float] = [AshCombatCamera.ZOOM_MIN, AshCombatCamera.ZOOM_DEFAULT, AshCombatCamera.ZOOM_MAX]
var captures: Dictionary = {}
var failed: bool = false

func observe(tree: SceneTree, arena: Node, route: Variant, tick: int, args: Dictionary) -> void:
	var hero: Node3D = arena.player.motor
	# The driver starts at the chapter's old entry: skip the required leg once and put Kane there (a fixture, not play).
	if route.leg.active() and route.leg.skip():
		route.place_player(arena.player.motor)
	var tag: String = ""
	if not captures.has("guard-rest") and route.run.rooms == 1 and route.cart_running and route.cuts.is_empty():
		if hero.global_position.z <= -17.35 and _idle_guard(route):
			tag = "guard-rest"
	if not captures.has("moving-feeds") and route.run.rooms == 2 and route.cart_running and route.cuts.is_empty():
		if hero.global_position.z <= -35.7:
			tag = "moving-feeds"
	if tag.is_empty():
		return
	var root: Window = tree.root
	var old_size: Vector2i = root.size
	var camera: Camera3D = arena.camera_rig.camera
	var old_zoom: float = camera.size
	var reference: Shader = Shader.new()
	reference.code = FileAccess.get_file_as_string(str(args.baseline_loam))
	var materials: Array[ShaderMaterial] = _surface_materials(route.layout)
	if reference.code.is_empty() or materials.size() != 2:
		failed = true
		push_error("Expected the real floor and upright material and nonempty baseline shader")
		return
	var scene: Dictionary = {
		"tick": tick, "room": route.run.rooms, "cart_age": route.cart_age,
		"kane": _point(hero.global_position), "camera": _point(camera.global_position),
		"cart": _point(route.layout.cart.global_position), "guard_bits": route.run.guard_bits,
		"guards": [], "frames": {},
	}
	for guard: Variant in route._guards:
		if is_instance_valid(guard):
			scene.guards.append({"position": _point(guard.global_position), "state": AshGrunt.State.keys()[guard.state]})
	var params: Array[Variant] = []
	for material: ShaderMaterial in materials:
		params.append([material.get_shader_parameter(&"grain"), material.get_shader_parameter(&"upright") == true])
	print("LOAM_SNAPSHOT_BEGIN ", tag, " tick=", tick)
	tree.paused = true
	for size: Vector2i in SIZES:
		root.size = size
		await tree.process_frame
		await tree.process_frame
		for zoom: float in ZOOMS:
			camera.size = zoom
			var key: String = "%s-%d-z%s" % [tag, size.y, str(zoom)]
			scene.frames[key] = _screen_points(camera, hero, route.layout, size)
			_render(tree, str(args.pics), key + "-" + str(args.candidate_label), size)
			_set_shader(materials, params, reference)
			_render(tree, str(args.pics), key + "-r05", size)
			_set_shader(materials, params, LIVE)
	camera.size = old_zoom
	root.size = old_size
	await tree.process_frame
	tree.paused = false
	captures[tag] = scene
	print("LOAM_SNAPSHOT ", tag, " tick=", tick, " room=", route.run.rooms, " hero=", hero.global_position)

func _idle_guard(route: Variant) -> bool:
	for guard: Variant in route._guards:
		if is_instance_valid(guard) and guard.state in [AshGrunt.State.APPROACH, AshGrunt.State.CIRCLE, AshGrunt.State.CLOSE]:
			return true
	return false

func _surface_materials(layout: Node3D) -> Array[ShaderMaterial]:
	var materials: Array[ShaderMaterial] = []
	for name: String in SURFACES:
		var surface: Node = layout.get_node_or_null(name)
		if surface == null:
			continue
		for child: Node in surface.get_children():
			if child is MeshInstance3D and child.material_override is ShaderMaterial:
				var material: ShaderMaterial = child.material_override
				if material.shader == LIVE and material not in materials:
					materials.append(material)
	return materials

func _set_shader(materials: Array[ShaderMaterial], params: Array[Variant], shader: Shader) -> void:
	for i: int in materials.size():
		var material: ShaderMaterial = materials[i]
		material.shader = shader
		material.set_shader_parameter(&"upright", params[i][1])
		material.set_shader_parameter(&"grain", params[i][0])

func _render(tree: SceneTree, output: String, name: String, size: Vector2i) -> void:
	RenderingServer.force_draw(false)
	var image: Image = tree.root.get_texture().get_image()
	if image == null or image.get_size() != size or not is_equal_approx(tree.root.scaling_3d_scale, 1.0):
		failed = true
		push_error("Expected full-scale native framebuffer %s for %s" % [size, name])
		return
	if image.save_png(output.path_join(name + ".png")) != OK:
		failed = true
		push_error("Could not write " + name)

func _screen_points(camera: Camera3D, hero: Node3D, layout: Variant, size: Vector2i) -> Dictionary:
	var scale: Vector2 = Vector2(size) / camera.get_viewport().get_visible_rect().size
	var points: Dictionary = {"hero": _screen(camera, hero.global_position, scale)}
	for id: StringName in [&"wheel", &"flank"]:
		var bead: MeshInstance3D = layout.pulses.get(id)
		var track: Array = layout.tracks.get(id, [])
		if bead == null or not bead.is_visible_in_tree() or track.is_empty():
			continue
		var wood: MeshInstance3D = track[0]
		var offset: Vector3 = (wood.global_position - bead.global_position).normalized() * 0.5
		points[str(id)] = {
			"pulse": _screen(camera, bead.global_position, scale),
			"wood": _screen(camera, bead.global_position + offset, scale),
		}
	return points

func _screen(camera: Camera3D, point: Vector3, scale: Vector2) -> Array[float]:
	var pixel: Vector2 = camera.unproject_position(point) * scale
	return [pixel.x, pixel.y]

func _point(point: Vector3) -> Array[float]:
	return [point.x, point.y, point.z]
