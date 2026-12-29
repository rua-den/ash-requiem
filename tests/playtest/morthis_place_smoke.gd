extends "res://tests/playtest/garden_terrain_smoke.gd"
## Morthis (map 5): every marker and fight floor of the plan, both-way walks with the real player motor, jumps and
## dodges at the edges, and the dressing: no collider, nothing solid between the camera and a floor except the great
## bridge, which thins; few meshes; dressing twice is safe. The walking and edge checks are the Garden's.

const Morthis := preload("res://game/campaign/morthis/terrain/layout.gd")
const Art := preload("res://game/campaign/morthis/art/morthis_art.gd")
const Table := preload("res://game/campaign/morthis/logic/encounter_data.tres")
const MARKERS: Array[String] = ["map_entry", "M5_ENTRY", "M5_WELL", "M5_COURT", "10z_center", "10z_string_1",
	"10z_string_2", "10z_string_3", "10z_string_4", "two_at_well", "plate_688", "plate_702", "small_bell", "last_plate",
	"well", "kagari_start", "arrow_from"]
## Every how many edge samples are jumped and dodged from: the whole map would take half a minute.
const EDGE_STRIDE := 6
## Meshes the dressing may add; the Garden's map 3 draws with about thirty.
const MESH_BUDGET := 48


func _run() -> void:
	var player: Node3D = PLAYER_SCENE.instantiate()
	_motor = player.get_node("Motor")
	player.remove_child(_motor)
	player.free()
	root.add_child(_motor)
	_motor.collision_mask |= Layout.PLAYER_FENCE_LAYER
	_layout = Morthis.new()
	root.add_child(_layout)
	_layout.build(5)
	await _frames(3)
	_check_plan()
	_check_floors("morthis")
	_check_sight("morthis", ["road", "well"])
	for id: String in ["road", "well"]:
		await _walk_route("morthis", id)
	await _check_edges("morthis", 25)
	await _check_dressing()
	_finish("morthis_place_smoke")


func _check_plan() -> void:
	var required: Array[String] = MARKERS.duplicate()
	for group: String in Table.groups_on_map(5):
		required.append(group)
		var entry: Vector3 = _layout.point(group)
		var floor_box: AABB = _layout.area(group)
		_check(floor_box.has_surface(), "fight floor for " + group)
		var actors: Array[Dictionary] = Table.actor_list(group)
		for actor: Dictionary in actors:
			required.append(actor.id)
			var spawn: Vector3 = _layout.point(actor.id)
			_check(spawn.z < entry.z and spawn.distance_to(entry) <= SPAWN_REACH and _inside(floor_box, spawn, 0.5),
				"%s stands on its floor, ahead of the line and within 11 m (%.1f)" % [actor.id, spawn.distance_to(entry)])
		_check(not _layout.point("Morthis.%s.%02d" % [group, actors.size() + 1]).is_finite(), group + " has no spare marker")
	for id: String in required:
		_check(_layout.point(id).is_finite(), "marker " + id)
	for id: String in _layout.points:
		var point: Vector3 = _layout.point(id)
		var hit: Dictionary = _ray(point + Vector3.UP * 0.35, point - Vector3.UP * 0.35)
		_check(not hit.is_empty() and (hit.position as Vector3).distance_to(point) < 0.05, id + " rests on the floor")
		_check(not _blocked(point), id + " has room for a body")
	var court: AABB = _layout.area("10z")
	_check(court.size.x >= 18.0 and court.size.z >= 18.0, "the bell court is at least 18 x 18 m")
	var south := -INF
	var north := INF
	var lowest := INF
	var highest := -INF
	for deck: Dictionary in _layout.decks:
		south = maxf(south, deck.z0)
		north = minf(north, deck.z1)
		lowest = minf(lowest, minf(deck.y0, deck.y1))
		highest = maxf(highest, maxf(deck.y0, deck.y1))
	_check(south - north <= 115.0 and lowest == 0.0 and highest == 6.0, "115 m at most, from +6 m down to 0 m")


func _edge_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = super()
	var some: Array[Vector3] = []
	for index: int in range(0, spots.size(), EDGE_STRIDE):
		some.append(spots[index])
	return some


func _check_dressing() -> void:
	var colliders: int = _layout.find_children("*", "CollisionShape3D", true, false).size()
	var before: String = str(_layout.points) + str(_layout.decks)
	var started: int = Time.get_ticks_msec()
	var art: Node3D = Art.dress(_layout, 5)
	var took: int = Time.get_ticks_msec() - started
	await _frames(2)
	print("morthis dressed in ", took, " ms")
	_check(took < 3000, "dressing takes under 3 s (%d ms)" % took)
	_check(art.find_children("*", "CollisionObject3D", true, false).is_empty()
		and _layout.find_children("*", "CollisionShape3D", true, false).size() == colliders
		and str(_layout.points) + str(_layout.decks) == before, "the art changes no collider, marker or deck")
	_check(_layout.get_node("Geometry").find_children("*", "MeshInstance3D", true, false).all(
		func(mesh: MeshInstance3D) -> bool: return not mesh.visible), "no grey box is left showing")
	var meshes: int = art.find_children("*", "MeshInstance3D", true, false).size()
	print("morthis art meshes=", meshes, " lamps=", art.find_children("*", "OmniLight3D", true, false).size(),
		" left out=", art.scenery.left_out)
	_check(meshes <= MESH_BUDGET, "the art is a few merged meshes (%d)" % meshes)
	_check(art.scenery.memorials == ["Mourner", "Hand", "FallenBell", "CourtBell", "CourtBell"],
		"all memorials fit outside the walkable area and camera sight lines %s" % [art.scenery.memorials])
	_check_hiding(art)
	_check_masonry(art)

	var stand_in := Node3D.new()
	root.add_child(stand_in)
	art.hero.follow(stand_in)
	var under: Vector3 = Vector3(0, 4.0, -13.5)
	var covered: Array[String] = []
	for id: String in _layout.points:
		if id.begins_with("Morthis.") and art.bridge_hides(_layout.point(id)):
			covered.append(id)
	_check(art.bridge_hides(under) and covered.is_empty() and not art.bridge_hides(_layout.point("10z_center")),
		"the bridge is in the way on the stair and over no spawn: %s" % [covered])
	stand_in.position = under + Vector3.UP * AshPlayerAerial.STAND_HEIGHT
	art._process(1.0)
	_check(is_equal_approx(art.bridge_solid, Art.BRIDGE_THIN)
		and is_equal_approx(art._bridge_material.get_shader_parameter(&"solid"), Art.BRIDGE_THIN),
		"the bridge material thins while it covers Kane")
	stand_in.position = _layout.point("10z_center") + Vector3.UP * AshPlayerAerial.STAND_HEIGHT
	art._process(1.0)
	_check(is_equal_approx(art.bridge_solid, 1.0), "and is whole again once it does not")
	stand_in.queue_free()

	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var again: Node3D = Art.dress(_layout, 5)
	await _frames(3)
	_check(again != art and _layout.find_children("MorthisArt*", "", false, false).size() == 1
		and int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) <= nodes, "dressing again replaces the old art")


func _check_masonry(art: Node3D) -> void:
	var masonry := 0
	for batch: Node in art.get_children():
		if batch is MeshInstance3D and (batch.name.begins_with("Stone") or batch.name.begins_with("Base")):
			masonry += 1
			var material: ShaderMaterial = batch.material_override
			var shadow_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if batch.name.begins_with("Stone") \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_check(material.shader == Art.STONE and batch.cast_shadow == shadow_mode,
				"%s uses opaque stone with its customary shadow mode" % batch.name)
	_check(masonry > 0, "permanent masonry batches are present")
	var bridge_meshes: Array[Node] = art.bridge.find_children("*", "MeshInstance3D", true, false)
	_check(not bridge_meshes.is_empty() and bridge_meshes.all(func(mesh: MeshInstance3D) -> bool:
		return (mesh.material_override == art._bridge_material
			and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	), "the bridge alone uses the non-shadow-casting fade material")
	_check(Art.STONE != Art.BRIDGE_STONE and art._bridge_material.shader == Art.BRIDGE_STONE,
		"the bridge fade and opaque stone have separate shaders")


## Every few vertices of the solid scenery: none may cover a floor from the gameplay camera. The great bridge thins
## instead, and threads and shafts of light are see-through.
func _check_hiding(art: Node3D) -> void:
	var yaw := deg_to_rad(AshCombatCamera.BASE_YAW_DEG)
	var pitch := deg_to_rad(AshCombatCamera.PITCH_DEG)
	var to_camera := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var tested := 0
	var hidden: Array[Vector3] = []
	for mesh: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
		var label := String(mesh.name)
		if not mesh.mesh is ArrayMesh or label.begins_with("Glass") or label == "Shafts" or mesh.get_parent() == art.bridge:
			continue
		var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for index: int in range(0, vertices.size(), 7):
			var point: Vector3 = vertices[index]
			tested += 1
			for deck: Dictionary in _layout.decks:
				if point.y <= maxf(deck.y0, deck.y1) + 1.2:
					continue
				var spot: Vector3 = point - to_camera * ((point.y - minf(deck.y0, deck.y1) - 0.9) / to_camera.y)
				if spot.x > deck.x0 + 0.1 and spot.x < deck.x1 - 0.1 and spot.z < deck.z0 - 0.1 and spot.z > deck.z1 + 0.1:
					hidden.append(point)
					break
	_check(tested > 2000, "there is scenery to test (%d points)" % tested)
	_check(hidden.is_empty(), "%d art points hide a floor from the camera, first %s" % [hidden.size(), str(hidden.slice(0, 5))])
