extends SmokeBase
## Garden dressing: adds no collider, leaves every collider and marker as the grey box built them, hides no floor from
## the gameplay camera, keeps petals off the fight floors, follows the effects level and frees without leaks.

const Layout := preload("res://game/campaign/garden/terrain/layout.gd")
const Fountain := preload("res://game/campaign/garden/terrain/fountain.gd")
const Art := preload("res://game/campaign/garden/art/garden_art.gd")
const Dressing := preload("res://game/campaign/garden/art/garden_dressing.gd")
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const Floor := preload("res://game/campaign/garden/art/garden_floor.gdshader")
const GroundSheet := preload("res://game/campaign/surfaces/ground_sheet.png")
const Glass := preload("res://game/campaign/garden/art/still_glass.gdshader")
const BUILDS := {"map 3": [Layout, 3], "map 4": [Layout, 4], "fountain alone": [Fountain, 4]}


func _run() -> void:
	# The first pass checks, and loads shaders and modules; building again must give everything back. Map 3 and the
	# court cover both kinds of layout and keep the run short.
	for label: String in BUILDS:
		await _build(label, true)
	_check_ash_gate()
	await _frames(3)
	var baseline: Array[int] = _counts()
	for label: String in ["map 3", "fountain alone"]:
		await _build(label, false)
	await _frames(3)
	var left: Array[int] = _counts()
	_check(left == baseline, "freeing the dressed maps leaks nothing (objects, resources, nodes, orphans %s -> %s)" % [
		baseline, left])
	_finish("garden_art_smoke")


func _check_ash_gate() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	var road: StaticBody3D = Bars.make(fixture, "FightDoor_07a", Vector3.ZERO, 10.0, 1.4)
	var terrace: StaticBody3D = Bars.make(fixture, "FightDoor_08a", Vector3.ZERO, 10.0, 1.4)
	var first: StandardMaterial3D = (road.get_child(-1) as MeshInstance3D).material_override
	var later: StandardMaterial3D = (terrace.get_child(-1) as MeshInstance3D).material_override
	_check(first.emission.get_luminance() * first.emission_energy_multiplier < later.emission.get_luminance() * later.emission_energy_multiplier,
		"07a's crossbars emit less light than the terrace's crossbars")
	var road_shape := road.get_child(0) as CollisionShape3D
	var terrace_shape := terrace.get_child(0) as CollisionShape3D
	_check(road_shape.transform == terrace_shape.transform and (road_shape.shape as BoxShape3D).size == (terrace_shape.shape as BoxShape3D).size,
		"the ash road treatment leaves the gate collider in place")
	road.set_closed(true)
	_check(road.visible and road.collision_layer == 1, "a closed ash road gate is visible and blocks the world layer")
	road.set_closed(false)
	_check(not road.visible and road.collision_layer == 0, "opening the ash road gate removes its mesh and collision together")
	fixture.free()


func _counts() -> Array[int]:
	var counts: Array[int] = []
	for monitor: Performance.Monitor in [Performance.OBJECT_COUNT, Performance.OBJECT_RESOURCE_COUNT,
			Performance.OBJECT_NODE_COUNT, Performance.OBJECT_ORPHAN_NODE_COUNT]:
		counts.append(int(Performance.get_monitor(monitor)))
	return counts


func _build(label: String, checked: bool) -> void:
	var map: int = BUILDS[label][1]
	var layout: Node3D = BUILDS[label][0].new()
	root.add_child(layout)
	layout.build(map)
	var colliders: Array[String] = _colliders(layout)
	var markers: Array[String] = _markers(layout)
	var art: Node3D = Art.dress(layout, map)
	await _frames(2)
	if checked:
		_check(_colliders(art).is_empty(), label + ": the art has no collider")
		_check(_colliders(layout) == colliders, label + ": the grey box's colliders are unchanged")
		_check(_markers(layout) == markers, label + ": markers are unchanged")
		_check(layout.get_node("Geometry").find_children("*", "MeshInstance3D", true, false).all(
			func(mesh: MeshInstance3D) -> bool: return not mesh.visible or String(mesh.name).ends_with("Water")),
			label + ": no grey box is left showing")
		_check_sight(label, layout, art)
		_check_dry_basins(label, layout, art)
		_check_sculpted_surfaces(label, art)
		_check_quality(label, art)
		if label == "fountain alone":
			var again: Node3D = Art.dress(layout, map)
			_check(again != art and art.is_queued_for_deletion() and layout.find_children("GardenArt*", "", false, false).size() == 1,
				label + ": dressing again replaces the old art")
	root.remove_child(layout)
	layout.queue_free()
	await _frames(2)


func _check_dry_basins(label: String, layout: Node3D, art: Node3D) -> void:
	var expected: int = {"map 3": 1, "map 4": 3}.get(label, 0)
	var basins: Array[AABB] = art.scenery.dry_basins
	_check(basins.size() == expected, "%s: %d dry basins dress the approach" % [label, expected])
	for box: AABB in basins:
		var footprint := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		for deck: Dictionary in layout.decks:
			var lane := Rect2(deck.x0, deck.z1, deck.x1 - deck.x0, deck.z0 - deck.z1)
			_check(not lane.intersects(footprint), "%s: dry basin stands clear of %s" % [label, deck.name])


func _check_sculpted_surfaces(label: String, art: Node3D) -> void:
	var relief := 0
	var root := 0
	var shallows := 0
	var mineral := 0
	var lower_shelf := 0
	var pool_shelves := 0
	var carved_shells := 0
	var shell_span := AABB()
	var meshes: Array[Node] = art.find_children("*", "MeshInstance3D", false, false)
	for mesh: MeshInstance3D in meshes:
		if not mesh.name.begins_with("Floor"):
			continue
		var material := mesh.material_override as ShaderMaterial
		_check(material != null and material.shader == Floor, label + ": floor batches use the dressed surface shader")
		if material != null:
			_check(material.get_shader_parameter("ground_sheet") == GroundSheet,
				label + ": the dressed surface shader uses the shared texture atlas")
		var surface: Array = mesh.mesh.surface_get_arrays(0)
		var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
		var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		for index: int in colors.size():
			var color: Color = colors[index]
			var at: Vector3 = vertices[index]
			var kind := roundi(color.a * 8.0)
			if color.is_equal_approx(Dressing.FOUNTAIN_CARTOUCHE):
				shell_span = AABB(at, Vector3.ZERO) if carved_shells == 0 else shell_span.expand(at)
				carved_shells += 1
			relief += int(kind == 8)
			root += int(kind == 7)
			shallows += int(kind == 5)
			mineral += int(kind == 8 and color.r > 0.70 and color.g > 0.68 and color.r - color.b > 0.065)
			if kind == 8 and at.x > 21.55 and at.z < -52.1 and at.z > -59.0 and at.y < -2.10 and at.y > -2.7:
				lower_shelf += 1
			if kind == 8 and at.x > 8.8 and at.z < -94.0 and at.z > -102.5 and at.y > 1.7 and at.y < 3.2:
				pool_shelves += 1
	_check((carved_shells > 200) == (label != "map 3"), label + ": the fountain plinth carries five sculpted shells")
	if carved_shells > 0:
		_check(shell_span.size.x > 4.0 and shell_span.size.y > 0.45 and shell_span.size.z > 0.04,
			label + ": the carvings span the face of the plinth and have real relief")
		_check(AABB(Vector3(-3.0, 5.0, -149.6), Vector3(6.0, 1.1, 1.6)).encloses(shell_span),
			label + ": the carved relief fits the existing fountain blocker")
	_check((shallows > 0) == (label != "map 3"), label + ": shallow water is confined to the reservoir and fountain")
	_check((mineral > 100) == (label == "map 4"), label + ": scalloped mineral coping is batched along the channel and reservoir")
	_check((lower_shelf > 16) == (label == "map 4"), label + ": mineral terraces extend below the channel lip")
	_check((pool_shelves > 32) == (label == "map 4"), label + ": reservoir mineral shelves extend below the walkable bank")
	_check(relief > 500 and root > 200, "%s: sculpted forms are merged with the floor batches" % label)
	var falls := 0
	var bridge_curtain := 0
	var channel_trickles := 0
	var first_trickle := INF
	var last_trickle := -INF
	var channel_catchpools := 0
	for mesh: MeshInstance3D in meshes:
		if not mesh.name.begins_with("Glass"):
			continue
		var shader := mesh.material_override as ShaderMaterial
		_check(shader != null and shader.shader == Glass, "%s: still water uses the shared painted-glass shader" % label)
		var surface: Array = mesh.mesh.surface_get_arrays(0)
		var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
		var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		for index: int in normals.size():
			var at: Vector3 = vertices[index]
			var channel_bank: bool = at.x > 21.65 and at.z < -52.1 and at.z > -60.0
			if channel_bank and absf(normals[index].y) > 0.85 and at.y < -3.15:
				channel_catchpools += 1
			if absf(normals[index].y) >= 0.64:
				continue
			falls += 1
			if channel_bank and at.y < -1.5 and at.y > -3.17:
				channel_trickles += 1
				first_trickle = minf(first_trickle, at.z)
				last_trickle = maxf(last_trickle, at.z)
			if at.x < -24.0 and at.z < -46.0 and at.z > -57.5 and at.y < 3.5 and at.y > -1.6:
				bridge_curtain += 1
	_check((bridge_curtain > 80) == (label == "map 4"), label + ": layered falls extend into the ravine west of the bridge")
	# A single ribbon is narrower than one metre along the bank.
	var separate_trickles: bool = channel_trickles > 10 and last_trickle - first_trickle > 1.10
	_check((separate_trickles and channel_catchpools > 25) == (label == "map 4"),
		"%s: frozen trickles at least a metre apart lead to low catchpools (%d steep, %d near waterline, %.2f m span)" % [
			label, channel_trickles, channel_catchpools, last_trickle - first_trickle])
	_check(falls > 24, "%s: frozen waterfall strips have steep faces (%d)" % [label, falls])
	_check(meshes.size() <= 48, "%s: dressing stays in its batched mesh budget (%d)" % [label, meshes.size()])


func _colliders(from: Node) -> Array[String]:
	var found: Array[String] = []
	for node: Node in from.find_children("*", "", true, false):
		if node is CollisionObject3D or node is CollisionShape3D or node is CSGShape3D:
			var body := node as Node3D
			found.append("%s %s %s" % [from.get_path_to(node), body.transform, node.get("collision_layer")])
	return found


func _markers(layout: Node3D) -> Array[String]:
	var found: Array[String] = [str(layout.points), str(layout.decks), str(layout.areas)]
	for marker: Node3D in layout.get_node("Anchors").get_children():
		found.append("%s %s" % [marker.name, marker.position])
	return found


## Every vertex and petal of the art: none may stand between the camera and a floor higher than a rail does (except on
## the footprint of a piece the grey box itself stands up), and no petal may be over a fight floor.
func _check_sight(label: String, layout: Node3D, art: Node3D) -> void:
	var yaw := deg_to_rad(AshCombatCamera.BASE_YAW_DEG)
	var pitch := deg_to_rad(AshCombatCamera.PITCH_DEG)
	var to_camera := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var points := PackedVector3Array()
	var lowest := INF
	for deck: Dictionary in layout.decks:
		lowest = minf(lowest, minf(deck.y0, deck.y1))
	var stood: Array[AABB] = _standing(layout)
	for mesh: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh is ArrayMesh:
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for index: int in range(0, vertices.size(), 11):
				if vertices[index].y > lowest + 1.2 and not _on(stood, vertices[index]):
					points.append(vertices[index])
	var over_floor := 0
	# Read from the dressing: a headless run's renderer keeps no instance transforms.
	var petals: Array = art.scenery.petals
	for petal: Array in petals:
		var at: Vector3 = petal[0].origin
		points.append(at)
		for box: AABB in layout.areas.values():
			if at.x > box.position.x and at.x < box.end.x and at.z > box.position.z and at.z < box.end.z and at.y > box.position.y - 0.8:
				over_floor += 1
	var hidden := 0
	var first := Vector3.INF
	for point: Vector3 in points:
		for deck: Dictionary in layout.decks:
			var floor_y: float = minf(deck.y0, deck.y1)
			if point.y <= maxf(deck.y0, deck.y1) + 1.2:
				continue
			# Where the camera ray through this point meets Kane's chest height over the deck.
			var spot: Vector3 = point - to_camera * ((point.y - floor_y - 0.9) / to_camera.y)
			if spot.z >= deck.z0 - 0.1 or spot.z <= deck.z1 + 0.1:
				continue
			var row: Vector4 = (deck.s as Vector4).lerp(deck.n, inverse_lerp(deck.z0, deck.z1, spot.z))
			if spot.x > row.y + 0.1 and spot.x < row.z - 0.1:
				hidden += 1
				if not first.is_finite():
					first = point
				break
	_check(points.size() > 500, label + ": there is tall scenery to test (%d points)" % points.size())
	_check(hidden == 0, "%s: %d art points hide a floor from the camera, first %s" % [label, hidden, first])
	var drawn: int = (art.get_node("Petals") as MultiMeshInstance3D).multimesh.instance_count
	_check(petals.size() > 100 and petals.size() == drawn and over_floor == 0,
		"%s: petals hang clear of the fight floors (%d of %d over)" % [label, over_floor, petals.size()])


## Footprints of the grey box's own props, banks, arches and spire.
func _standing(layout: Node3D) -> Array[AABB]:
	var found: Array[AABB] = []
	for body: StaticBody3D in layout.find_children("*", "StaticBody3D", true, false):
		var piece := String(body.name)
		if not (piece.begins_with("Prop") or piece.begins_with("SunkenBank") or piece.begins_with("ArchPillar")
				or piece.begins_with("ArchStub") or piece.begins_with("ArchLintel") or piece.begins_with("FountainSpire")):
			continue
		for shape: CollisionShape3D in body.find_children("*", "CollisionShape3D", false, false):
			var box := shape.shape as BoxShape3D
			if box != null:
				var at: Transform3D = layout.global_transform.affine_inverse() * shape.global_transform
				found.append(at * AABB(-box.size * 0.5, box.size))
	return found


func _on(footprints: Array[AABB], at: Vector3) -> bool:
	for box: AABB in footprints:
		var reach: AABB = box.grow(0.6)
		if at.x > reach.position.x and at.x < reach.end.x and at.z > reach.position.z and at.z < reach.end.z:
			return true
	return false


func _check_quality(label: String, art: Node3D) -> void:
	var sky: Environment = (art.get_node("ArenaEnvironment") as WorldEnvironment).environment
	var petals: MultiMesh = (art.get_node("Petals") as MultiMeshInstance3D).multimesh
	var shown: Array[int] = []
	for level: int in [AshEnvQuality.LOW, AshEnvQuality.HIGH]:
		AshEnvQuality.forced_level = level
		art._process(1.0)
		shown.append(petals.visible_instance_count)
		_check(sky.volumetric_fog_enabled == bool(AshEnvQuality.preset().volumetric_fog), "%s: fog follows level %d" % [
			label, level])
	_check(shown[0] < shown[1] and shown[1] == petals.instance_count, "%s: petals follow the effects level %s" % [label, shown])
	AshEnvQuality.forced_level = -1
