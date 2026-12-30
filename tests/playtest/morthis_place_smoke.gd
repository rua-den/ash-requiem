extends "res://tests/playtest/garden_terrain_smoke.gd"
## Morthis (map 5): every marker and fight floor of the plan, both-way walks with the real player motor, jumps and
## dodges at the edges, and the dressing: no collider, nothing solid between the camera and a floor except the great
## bridge, which thins; few meshes; dressing twice is safe. The walking and edge checks are the Garden's.

const GroundSheet := preload("res://game/campaign/surfaces/ground_sheet.png")
const Ground := preload("res://game/campaign/veyr/ground.gd")
const Field := preload("res://game/campaign/morthis/route/morthis_field.gd")
const Morthis := preload("res://game/campaign/morthis/terrain/layout.gd")
const Art := preload("res://game/campaign/morthis/art/morthis_art.gd")
const Relics := preload("res://game/campaign/morthis/art/morthis_relics.gd")
const Table := preload("res://game/campaign/morthis/logic/encounter_data.tres")
const MARKERS: Array[String] = ["map_entry", "M5_ENTRY", "M5_WELL", "M5_COURT", "10z_center", "10z_string_1",
	"10z_string_2", "10z_string_3", "10z_string_4", "two_at_well", "plate_688", "plate_702", "small_bell", "last_plate",
	"well", "kagari_start", "arrow_from"]
## Every how many edge samples are jumped and dodged from: the whole map would take half a minute.
const EDGE_STRIDE := 6
## Meshes the dressing may add; the Garden's map 3 draws with about thirty.
const MESH_BUDGET := 48
## ArrayMesh packs vertex colors into bytes.
const COLOR_STEP := 1.0 / 255.0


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
	_check_joints()
	_check_caster_coping()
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

	_check(_layout.point("M5_WELL").y - _layout.point("two_at_well").y >= 2.4, "well spur descends")
	_check(_layout.point("10e").y - _layout.point("10d").y >= 2.4, "belfry road climbs")
	# A formerly straight route is void. A new projected court wing is real ground.
	for at: Vector3 in [Vector3(0, 3.5, -20), Vector3(0, 2.5, -55), Vector3(4, 4, -65)]:
		_check(_ray(at + Vector3.UP * 8, at - Vector3.UP * 12).is_empty(), "nothing walkable at " + str(at))
	var wing: Dictionary = _ray(Vector3(15, 4, -100), Vector3(15, 1, -100))
	_check(not wing.is_empty() and absf(wing.position.y - 3.0) < 0.01, "east bay projects over the abyss")


## Query precisely on every internal stitch, not just near the join or at a
## waypoint. A convex end wall can report floor height but a horizontal normal.
func _check_joints() -> void:
	var samples := 0
	var misses := 0
	var worst := ""
	for south: Dictionary in _layout.decks:
		for north: Dictionary in _layout.decks:
			if not is_equal_approx(south.z1, north.z0) or not is_equal_approx(south.y1, north.y0):
				continue
			var west := maxf(south.north.x, north.south.x) + 0.65
			var east := minf(south.north.y, north.south.y) - 0.65
			for i: int in maxi(0, floori((east - west) / 0.21) + 1):
				var at := Vector3(west + i * 0.21, south.y1, south.z1)
				var hit := _ray(at + Vector3.UP * 0.35, at - Vector3.UP * 0.35)
				samples += 1
				if hit.is_empty() or hit.normal.y < 0.7 or absf(hit.position.y - at.y) > 0.025:
					misses += 1
					worst = "%s → %s at %s" % [south.name, north.name, at]
	_check(samples > 500 and misses == 0, "exact joint normals and heights: %d/%d valid %s" % [samples - misses, samples, worst])


## The well caster's recorded retreat under the north-west coping. Tangent
## motion from inside the wall's side must not accept the lower surface.
func _check_caster_coping() -> void:
	var actor := Node3D.new()
	root.add_child(actor)
	actor.set_meta(&"veyr_ground", 0.0)
	actor.global_position = Vector3(-22.285, 0, -61.855)
	var from := actor.global_position
	var step := Vector3(0.06, 0, 0)
	var overhead: Dictionary = _ray(from + Vector3.UP * 1.05, from - Vector3.UP * 0.5)
	_check(not overhead.is_empty() and absf(overhead.position.y - 0.9) < 0.01, "caster corner reproduces the oblique 0.9 m coping")
	var ordinary: Vector3 = Ground.step(actor, step, 0)
	_check(ordinary.distance_to(from + step) < 0.001, "unconfigured planar actors keep their existing probe behavior")
	actor.set_meta(Ground.PROBE_HEIGHT, Field.COPING_PROBE_M)
	_check(Ground.step(actor, step, 0).distance_to(from) < 0.001, "Morthis caster cannot move underneath the coping")
	actor.global_position = Vector3(-17, 0, -59)
	_check(Ground.step(actor, step, 0).distance_to(actor.global_position + step) < 0.001, "Morthis caster still retreats on open well ground")
	actor.free()


## Sample the actual oblique edges, not the old rectangle enclosing them.
func _edge_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var index := 0
	for deck: Dictionary in _layout.decks:
		var sw := Vector3(deck.south.x, deck.y0, deck.z0)
		var se := Vector3(deck.south.y, deck.y0, deck.z0)
		var nw := Vector3(deck.north.x, deck.y1, deck.z1)
		var ne := Vector3(deck.north.y, deck.y1, deck.z1)
		var inside := (sw + se + nw + ne) * 0.25
		for ends: Array in [[sw, se], [se, ne], [ne, nw], [nw, sw]]:
			var a: Vector3 = ends[0]
			var b: Vector3 = ends[1]
			var outward := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized()
			if outward.dot(inside - a) > 0.0:
				outward = -outward
			var count: int = ceili(a.distance_to(b) / 1.8)
			for i: int in count:
				var edge: Vector3 = a.lerp(b, (i + 0.5) / count)
				var past: Vector3 = edge + outward * 0.8
				if not _ray(past + Vector3.UP * 0.5, past - Vector3.UP * 0.5).is_empty():
					continue
				var spot: Vector3 = edge - outward * 0.58
				spot.y = _deck_height(deck, spot.z)
				if not _blocked(spot):
					if index % EDGE_STRIDE == 0:
						spots.append(spot)
					index += 1
	return spots


func _on_deck(body: Vector3) -> bool:
	for deck: Dictionary in _layout.decks:
		if body.z > deck.z0 or body.z < deck.z1:
			continue
		var span: Vector2 = Morthis.span_at(deck, body.z)
		if body.x >= span.x and body.x <= span.y and absf(body.y - CENTER - _deck_height(deck, body.z)) < 0.2:
			return true
	return false


func _check_props_low(label: String) -> void:
	var high: Array[Vector3] = []
	for deck: Dictionary in _layout.decks:
		for n: int in 16:
			var t: float = n / 15.0
			var z: float = lerpf(deck.z0, deck.z1, t)
			var span: Vector2 = Morthis.span_at(deck, z)
			for probe: Vector3 in [Vector3(span.y, _deck_height(deck, z), z),
					Vector3(lerpf(deck.south.x, deck.south.y, t), deck.y0, deck.z0)]:
				for inset: Vector3 in [Vector3.ZERO, Vector3(-0.3, 0, -0.3)]:
					var at: Vector3 = probe + inset
					var hit: Dictionary = _ray(at + Vector3.UP * 7, at - Vector3.UP * 0.3)
					if not hit.is_empty() and (hit.position as Vector3).y - at.y >= 1.2:
						high.append(hit.position)
	_check(high.is_empty(), "%s: near-side rails stay low, first %s" % [label, high.slice(0, 3)])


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
	_check(art.scenery.memorials == ["Mourner", "Hand", "FallenBell", "CourtBell", "CourtBell", "WellSentinel"],
		"all memorials fit outside the walkable area and camera sight lines %s" % [art.scenery.memorials])
	_check_hiding(art)
	_check_monuments(art)
	_check_masonry(art)
	_check_relic_finishes(art)
	_check_surface_kinds(art)
	_check_atmosphere(art)
	var silhouette: Dictionary = _scenery_signature(art)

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
	_check(silhouette == _scenery_signature(again), "rebuilding Morthis yields the same geometry and colors")


func _check_monuments(art: Node3D) -> void:
	var right := Vector3(1, 0, -1).normalized()
	var pitch := deg_to_rad(AshCombatCamera.PITCH_DEG)
	var up := Vector3(-sin(pitch) / sqrt(2.0), cos(pitch), -sin(pitch) / sqrt(2.0))
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var carved := 0
	var shape := AABB()
	for mesh: MeshInstance3D in art.find_children("Stone*", "MeshInstance3D", false, false):
		var arrays: Array = mesh.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for index: int in vertices.size():
			var point: Vector3 = vertices[index]
			if point.z < -25.0 or point.z > -15.0 or point.x > 0.7 or point.y < 1.0:
				continue
			var tint: Color = colors[index]
			if tint.is_equal_approx(Relics.MOURNER_SURFACE) or tint.is_equal_approx(Color(Relics.RIND, 0.0)) \
					or tint.is_equal_approx(Color(Relics.VEIL, 0.0)):
				shape = shape.expand(point) if shape.has_surface() else AABB(point, Vector3.ONE * 0.001)
			if tint.is_equal_approx(Relics.MOURNER_SURFACE):
				var projected := Vector2(point.dot(right), point.dot(up))
				low = low.min(projected)
				high = high.max(projected)
				carved += 1
	var size: Vector2 = high - low
	_check(carved > 2000 and size.x > 5.7 and size.y > 4.6,
		"the carved face reaches the merged stone at a readable camera scale (%d vertices, %s m)" % [carved, size])
	_check(art.scenery.bridge_boxes.all(func(bounds: AABB) -> bool: return not shape.intersects(bounds)),
		"the mourner's stone clears the separate bridge fade volume")
	var spans: Array[AABB] = art.scenery.ruined_spans
	_check(spans.size() == 3 and spans.all(func(bounds: AABB) -> bool:
		return maxf(bounds.size.x, bounds.size.z) > 9.0 and not art.scenery.hides_floor(bounds)
	), "both well arcades and the belfry arch reach their intended scale and clear the camera")


func _check_atmosphere(art: Node3D) -> void:
	var mist: MeshInstance3D = art.get_node("Mist")
	var shafts: MeshInstance3D = art.get_node("Shafts")
	var contact: MeshInstance3D = art.get_node("CopingShadow")
	for effect: MeshInstance3D in [mist, shafts, contact]:
		var material := effect.material_override as ShaderMaterial
		_check(effect.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and material != null and material.get_shader_parameter("grain_map") == art.grain,
			str(effect.name) + " is textured and casts no shadow")
	_check(mist.position.y < 0.0, "the windblown mist is below every walking surface")
	art.scenery.apply_quality(0)
	_check(not mist.visible and not shafts.visible and contact.visible, "minimum effects retains static coping shadows")
	art.scenery.apply_quality(1)
	_check(mist.visible and shafts.visible, "atmosphere is present above minimum effects")


func _scenery_signature(art: Node3D) -> Dictionary:
	var signature: Dictionary = {}
	for mesh: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh is ArrayMesh:
			signature[art.get_path_to(mesh)] = hash(mesh.mesh.surface_get_arrays(0))
	return signature


func _check_masonry(art: Node3D) -> void:
	var masonry := 0
	var fracture_vertices := 0
	var shale_vertices := 0
	for batch: Node in art.get_children():
		if batch is MeshInstance3D and (batch.name.begins_with("Stone") or batch.name.begins_with("Base")):
			masonry += 1
			var material: ShaderMaterial = batch.material_override
			var shadow_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if batch.name.begins_with("Stone") \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_check(material.shader == Art.STONE and batch.cast_shadow == shadow_mode,
				"%s uses opaque stone with its customary shadow mode" % batch.name)
			if batch.name.begins_with("Base"):
				var colors: PackedColorArray = batch.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				for color: Color in colors:
					if color.a < 0.24:
						fracture_vertices += 1
					if absf(color.a - Art.Dressing.SLATE_EDGE) <= COLOR_STEP:
						shale_vertices += 1
	_check(masonry > 0, "permanent masonry batches are present")
	_check(fracture_vertices > 1000, "the fractured rims and cliff rubble use the uncut stone profile")
	_check(shale_vertices > 1000, "the exposed shale ledges reach the merged foundation mesh (%d vertices)" % shale_vertices)
	var bridge_meshes: Array[Node] = art.bridge.find_children("*", "MeshInstance3D", true, false)
	_check(not bridge_meshes.is_empty() and bridge_meshes.all(func(mesh: MeshInstance3D) -> bool:
		return (mesh.material_override == art._bridge_material
			and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	), "the bridge alone uses the non-shadow-casting fade material")
	_check(Art.STONE != Art.BRIDGE_STONE and art._bridge_material.shader == Art.BRIDGE_STONE,
		"the bridge fade and opaque stone have separate shaders")


func _check_relic_finishes(art: Node3D) -> void:
	var coping := 0
	var highest := 0.0
	for mesh: MeshInstance3D in art.find_children("Stone*", "MeshInstance3D", false, false):
		var arrays: Array = mesh.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i: int in vertices.size():
			if absf(colors[i].a - Art.Dressing.SLATE_EDGE) > COLOR_STEP:
				continue
			var offset: Vector3 = vertices[i] - Morthis.WELL_AT
			if Vector2(offset.x, offset.z).length_squared() <= 1.22 * 1.22 and offset.y >= 0.0:
				coping += 1
				highest = maxf(highest, offset.y)
	_check(coping >= 13 * 2 * 36 and highest <= 0.95,
		"well coping has two courses and stays below a standing actor (%d vertices, %.2f m)" % [coping, highest])

	var bands := 0
	for mesh: MeshInstance3D in art.find_children("Winch*", "MeshInstance3D", false, false):
		var colors: PackedColorArray = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for tint: Color in colors:
			if absf(tint.a - 0.41) <= COLOR_STEP:
				bands += 1
	_check(bands > 200, "the bells retain raised bronze bands in their merged metal meshes (%d vertices)" % bands)


## The room-specific finish must reach the merged mesh and still share the opaque floor shader.
func _check_surface_kinds(art: Node3D) -> void:
	var kinds: Dictionary = {}
	for mesh: MeshInstance3D in art.find_children("Floor*", "MeshInstance3D", false, false):
		var material := mesh.material_override as ShaderMaterial
		_check(material != null and material.shader == Art.FLOOR
			and material.get_shader_parameter("ground_sheet") == GroundSheet
			and material.get_shader_parameter("grain_map") == art.grain,
			str(mesh.name) + " binds the ground sheet and seeded grain to the Morthis floor shader")
		var colors: PackedColorArray = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for color: Color in colors:
			kinds[roundi(color.a * 8.0)] = true
	for kind: int in [2, 4, 5, 6, 7]:
		_check(kinds.has(kind), "floor batches contain surface kind %d" % kind)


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
		# The street's large mourner sits beside a turn. Check its entire stone batch.
		var stride: int = 1 if label == "Stone-1" else 7
		for index: int in range(0, vertices.size(), stride):
			var point: Vector3 = vertices[index]
			tested += 1
			for deck: Dictionary in _layout.decks:
				if point.y <= maxf(deck.y0, deck.y1) + 1.2:
					continue
				# Intersect the camera ray with the *sloping* chest-height plane, then
				# with the actual tapered edges, rather than the R02 rectangle.
				var slope: float = (deck.y1 - deck.y0) / (deck.z1 - deck.z0)
				var plane_y: float = deck.y0 + (point.z - deck.z0) * slope
				var t: float = (point.y - plane_y - 0.9) / (to_camera.y - to_camera.z * slope)
				var spot: Vector3 = point - to_camera * t
				var span: Vector2 = Morthis.span_at(deck, spot.z)
				if t > 0 and spot.x > span.x + 0.1 and spot.x < span.y - 0.1 and spot.z < deck.z0 - 0.1 and spot.z > deck.z1 + 0.1:
					hidden.append(point)
					break
	_check(tested > 2000, "there is scenery to test (%d points)" % tested)
	_check(hidden.is_empty(), "%d art points hide a floor from the camera, first %s" % [hidden.size(), str(hidden.slice(0, 5))])
