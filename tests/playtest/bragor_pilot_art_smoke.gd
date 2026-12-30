extends SmokeBase
## Measurable, shape-based readability proxies on the real batched Foundry meshes.
## Native 720p/1080p camera evidence remains a separate visual gate.
const Floor := preload("res://game/campaign/bragor/route/foundry_floor.gd")
const Witness := preload("res://game/campaign/bragor/art/forge_witness.gd")


func _run() -> void:
	var layout := Floor.new()
	root.add_child(layout)
	layout.build()
	var tray := Witness.make(layout)
	var dressing := layout.get_node("FoundryDressing") as Node3D
	await process_frame

	_check(tray == Witness.make(layout) and tray.position == Vector3(-5.95, 0.0, -29.45)
		and Witness.REACH == 2.15, "original tray and read reach retained")
	for kind: String in ["CollisionObject3D", "Light3D", "Label3D"]:
		_check(tray.find_children("*", kind, true, false).is_empty(),
			"tray adds no %s" % kind)
	_check(dressing.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"dressing does not own simulation bodies")
	_check(dressing.find_children("*", "MeshInstance3D", true, false).size() <= 10,
		"existing scenery batching budget retained")
	_check(dressing.find_children("*", "Light3D", true, false).size() == 3,
		"preserve original directional and two hero lights")

	_tray_geometry(tray)
	_zone_palette(layout, dressing)
	_cradle_readability(layout, dressing)
	layout.free()
	_finish("BRAGOR_PILOT_ART")


func _luma(rgb: Vector3) -> float:
	return rgb.dot(Vector3(0.2126, 0.7152, 0.0722))


func _tray_geometry(tray: Node3D) -> void:
	var good := Vector3.ZERO
	var reject := Vector3.ZERO
	var good_count: int = 0
	var reject_count: int = 0
	var good_hi: float = -INF
	var good_lo: float = INF
	var reject_hi: float = -INF
	var split_left: float = -INF
	var split_right: float = INF
	var bounds_ok: bool = true
	for part: Node in tray.find_children("*", "MeshInstance3D", true, false):
		var view := part as MeshInstance3D
		for surface: int in view.mesh.get_surface_count():
			var arrays: Array = view.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i: int in points.size():
				var world: Vector3 = view.to_global(points[i])
				var p: Vector3 = tray.to_local(world)
				bounds_ok = bounds_ok and world.x >= -6.68 and world.x <= -5.15 \
					and world.z >= -29.95 and world.z <= -29.0 and world.y >= 1.41 and world.y <= 1.82
				# Interior top only: do not let the tray edge or base inflate the contrast.
				if p.y < 1.529 or absf(p.z) > 0.34:
					continue
				var c := Vector3(colors[i].r, colors[i].g, colors[i].b)
				if p.x >= -0.531 and p.x <= -0.119:
					good += c
					good_count += 1
					good_hi = maxf(good_hi, p.y)
					good_lo = minf(good_lo, p.y)
				elif p.x >= 0.014 and p.x <= 0.661:
					reject += c
					reject_count += 1
					reject_hi = maxf(reject_hi, p.y)
					if p.x <= 0.365:
						split_left = maxf(split_left, p.x)
					else:
						split_right = minf(split_right, p.x)
	_check(bounds_ok, "all actual tray vertices remain within original bounds")
	_check(good_count > 0 and reject_count > 0, "actual matched and torn plate meshes exist")
	if good_count == 0 or reject_count == 0:
		return
	var good_luma: float = _luma(good / good_count)
	var reject_luma: float = _luma(reject / reject_count)
	var gap: float = split_right - split_left
	print("PILOT_TRAY good_luma=%.3f reject_luma=%.3f contrast=%.3f gap=%.3f curl=%.3f" %
		[good_luma, reject_luma, good_luma - reject_luma, gap, reject_hi - good_hi])
	_check(good_luma - reject_luma >= 0.18, "flat blanks and reject differ by at least .18 sRGB luma")
	_check(good_hi - good_lo <= 0.012 and reject_hi - good_hi >= 0.22,
		"matched blanks flat; warped lip rises above them")
	_check(is_finite(split_left) and is_finite(split_right) and gap >= 0.10,
		"two separated fracture pieces read as a physical split")


func _zone_palette(layout: Node3D, dressing: Node3D) -> void:
	var hues: Array[Color] = []
	for bank_name: String in ["StampBank", "QuenchBank"]:
		var bank := layout.get_node(bank_name) as Node3D
		for child: Node in bank.get_children():
			if child is MeshInstance3D:
				var material := (child as MeshInstance3D).get_active_material(0) as StandardMaterial3D
				if material != null:
					hues.append(material.albedo_color)
	_check(hues.size() == 2, "both existing workbench faces carry actual material")
	if hues.size() == 2:
		print("PILOT_BANKS press=", hues[0], " quench=", hues[1])
		_check(hues[0].r - hues[0].b >= 0.11 and hues[1].b - hues[1].r >= 0.12,
			"muted warm press and cool quench faces visibly separate")
	# Original low near-side runners: actual vertices only, outside playable x<=8.
	var sums: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var counts: Array[int] = [0, 0, 0]
	for part: Node in dressing.find_children("*", "MeshInstance3D", true, false):
		var view := part as MeshInstance3D
		for surface: int in view.mesh.get_surface_count():
			var arrays: Array = view.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i: int in points.size():
				var p: Vector3 = view.to_global(points[i])
				if p.x < 8.65 or p.x > 9.69 or p.y < 0.0 or p.y > 0.25:
					continue
				for index: int in 3:
					if absf(p.z - [-4.6, -16.6, -29.4][index]) <= 1.30:
						sums[index] += Vector3(colors[i].r, colors[i].g, colors[i].b)
						counts[index] += 1
	_check(counts[0] > 0 and counts[1] > 0 and counts[2] > 0,
		"all three stock runners retain low outer-rail geometry")
	if counts[0] > 0 and counts[1] > 0 and counts[2] > 0:
		var cold: Vector3 = sums[0] / counts[0]
		var press: Vector3 = sums[1] / counts[1]
		var quench: Vector3 = sums[2] / counts[2]
		print("PILOT_STOCK cold=", cold, " press=", press, " quench=", quench)
		_check(cold.z - cold.x >= 0.04 and press.x - press.z >= 0.08
			and quench.z - quench.x >= 0.06 and _luma(quench) - _luma(cold) >= 0.12,
			"cold raw, muted warm stamp and brighter cool finished stock distinguish existing spaces")


## The cradle remains the exact one-piece physical divider. Added dressing is
## matte face detail, not a second hull or a visually misleading ledge.
func _cradle_readability(layout: Node3D, dressing: Node3D) -> void:
	var cradle := layout.get_node_or_null("PilotBilletCradle") as StaticBody3D
	_check(cradle != null, "actual pilot cradle present")
	if cradle == null:
		return
	var meshes := cradle.find_children("*", "MeshInstance3D", false, false)
	var shapes := cradle.find_children("*", "CollisionShape3D", false, false)
	_check(meshes.size() == 1 and shapes.size() == 1, "no second mesh or collision child on cradle")
	if meshes.size() != 1 or shapes.size() != 1:
		return
	var mesh := meshes[0] as MeshInstance3D
	var collision := shapes[0] as CollisionShape3D
	_check(mesh.mesh is BoxMesh and collision.shape is BoxShape3D, "actual matched box hull retained")
	if not mesh.mesh is BoxMesh or not collision.shape is BoxShape3D:
		return
	var size: Vector3 = (collision.shape as BoxShape3D).size
	_check(size.is_equal_approx(Vector3(1.8, 0.84, 4.2))
		and (mesh.mesh as BoxMesh).size.is_equal_approx(size)
		and cradle.position.is_equal_approx(Vector3(0.0, 0.42, -19.7)),
		"identical approved world-space hull")
	var material := mesh.get_active_material(0) as StandardMaterial3D
	_check(material != null and not material.emission_enabled, "no emissive cradle cue")
	if material != null:
		var rgb := Vector3(material.albedo_color.r, material.albedo_color.g, material.albedo_color.b)
		print("PILOT_CRADLE hull_luma=%.3f" % _luma(rgb))
		_check(_luma(rgb) <= 0.29, "cradle hull reads dark iron rather than plain pale block")

	var half: Vector3 = size * 0.5
	var count: int = 0
	var side_count: int = 0
	var warm_top: int = 0
	var cool_left: int = 0
	var cool_right: int = 0
	var low_z: float = INF
	var high_z: float = -INF
	var protrusion: float = 0.0
	for part: Node in dressing.find_children("*", "MeshInstance3D", true, false):
		var view := part as MeshInstance3D
		for surface: int in view.mesh.get_surface_count():
			var arrays: Array = view.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i: int in points.size():
				var q: Vector3 = cradle.to_local(view.to_global(points[i]))
				# Existing nearby press, rails and strike plates are well outside
				# this narrow guard band around the approved hull.
				if absf(q.x) > half.x + 0.08 or absf(q.z) > half.z + 0.08 or absf(q.y) > half.y + 0.08:
					continue
				count += 1
				protrusion = maxf(protrusion, maxf(absf(q.x) - half.x,
					maxf(absf(q.y) - half.y, absf(q.z) - half.z)))
				if absf(q.x) >= half.x and absf(q.y) < half.y - 0.05:
					side_count += 1
				if q.y < half.y + 0.0005:
					continue
				var c: Color = colors[i]
				if c.r - c.b >= 0.04:
					warm_top += 1
				if c.b - c.r >= 0.04:
					cool_left += int(q.x < -0.10)
					cool_right += int(q.x > 0.10)
					low_z = minf(low_z, q.z)
					high_z = maxf(high_z, q.z)
	print("PILOT_CRADLE detail_vertices=%d side=%d warm_top=%d cool_left=%d cool_right=%d protrusion=%.4f" %
		[count, side_count, warm_top, cool_left, cool_right, protrusion])
	_check(count > 0 and protrusion <= 0.0101, "real detail vertices stay flush to actual collision")
	_check(warm_top >= 12 and cool_left >= 12 and cool_right >= 12 and high_z - low_z >= size.z * 0.70,
		"muted frame and two long cold stock shapes are actual top detail")
	_check(side_count >= 12, "visible iron edge bands remain on the solid face")
