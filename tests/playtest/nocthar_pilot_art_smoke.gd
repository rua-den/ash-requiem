extends SmokeBase
## Physical legibility proxies on existing Nocthar art. No new truth cue.
## Actual native frames and human recognition are separate acceptance gates.
const Floor := preload("res://game/campaign/nocthar/route/vault_floor.gd")
const Vault := preload("res://game/campaign/nocthar/art/vault_look.gd")
const Archive := preload("res://game/campaign/nocthar/art/archive_kit.gd")
const Counter := preload("res://game/campaign/nocthar/art/petition_counter.gd")


func _run() -> void:
	var layout := Floor.new()
	root.add_child(layout)
	layout.build()
	var docket := Counter.make(layout)
	await process_frame
	_lamps(layout)
	_columns(layout)
	_docket(docket)
	_case(layout)
	layout.free()
	_finish("NOCTHAR_PILOT_ART")


func _luma(c: Color) -> float:
	return Vector3(c.r, c.g, c.b).dot(Vector3(0.2126, 0.7152, 0.0722))


func _lamps(layout: Node3D) -> void:
	var vault := layout.get_node("VaultOfAsh") as Node3D
	var decor := layout.get_node("RecessedDispatchArchive") as Node3D
	var lamps: Array = vault.get_meta(Vault.LAMPS)
	var shutters: Array = layout.get("shutters")
	var anchors: Array[Vector3] = [
		Vector3(-1.2, 1.5, -6), Vector3(-4.6, 1.5, -18), Vector3(4.5, 1.5, -32),
		Vector3(-4.9, 1.5, -44), Vector3(4.9, 1.5, -44)]
	_check(lamps.size() == 5 and shutters.size() == 5 and Vault.LAMP_ENERGY == 2.12,
		"the original five live lamp anchors and energy retained")
	_check(vault.find_children("*", "Light3D", true, false).size() == 8
		and decor.find_children("*", "Light3D", true, false).is_empty(),
		"no additional scene light or static flame")
	_check(vault.find_children("*", "CollisionObject3D", true, false).is_empty()
		and decor.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"existing dressing remains collision-free")
	if lamps.size() != 5 or shutters.size() != 5:
		return
	for i: int in 5:
		var pane := shutters[i] as MeshInstance3D
		var lamp := lamps[i] as OmniLight3D
		var shape := pane.mesh as CylinderMesh
		var mat := pane.get_active_material(0) as StandardMaterial3D
		_check(pane.position.is_equal_approx(anchors[i])
			and lamp.global_position.is_equal_approx(pane.global_position + Vector3.UP * 0.15),
			"actual fixed pane and light anchor %d" % i)
		_check(shape != null and is_equal_approx(shape.height, 0.56)
			and is_equal_approx(shape.top_radius, 0.238) and is_equal_approx(shape.bottom_radius, 0.205)
			and mat != null and mat.emission_enabled and is_equal_approx(mat.emission_energy_multiplier, 0.55),
			"original glass shape and existing emission only %d" % i)
		if mat != null:
			_aperture(decor, pane.position, _luma(mat.albedo_color), i)
	var paving := vault.get_meta(&"paving") as ShaderMaterial
	for fraction: float in [1.0, 0.5, 0.08, 0.0, 1.0]:
		layout.call("light", fraction)
		var agrees: bool = is_equal_approx(paving.get_shader_parameter(&"shutter_gain"), fraction)
		for i: int in 5:
			agrees = agrees and is_equal_approx((lamps[i] as OmniLight3D).light_energy, fraction * 2.12) \
				and (shutters[i] as MeshInstance3D).scale.is_equal_approx(Vector3(1, clampf(fraction, 0.08, 1.0), 1))
		_check(agrees, "physical panes and five actual lights follow original fraction %.2f" % fraction)


func _aperture(decor: Node3D, center: Vector3, pane_luma: float, index: int) -> void:
	var count: int = 0
	var brightest: float = 0.0
	var non_emissive: bool = true
	for part: Node in decor.find_children("*", "MeshInstance3D", true, false):
		var view := part as MeshInstance3D
		if not String(view.name).begins_with("Winch"):
			continue
		for surface: int in view.mesh.get_surface_count():
			var arrays: Array = view.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i: int in points.size():
				var p: Vector3 = view.to_global(points[i]) - center
				var radius: float = Vector2(p.x, p.z).length()
				if absf(p.y) > 0.32 or radius < 0.15 or radius > 0.46:
					continue
				count += 1
				brightest = maxf(brightest, _luma(colors[i]))
				var material := view.get_active_material(surface) as StandardMaterial3D
				non_emissive = non_emissive and material != null and not material.emission_enabled
	print("PILOT_LAMP index=%d pane=%.3f frame_max=%.3f separation=%.3f vertices=%d" %
		[index, pane_luma, brightest, pane_luma - brightest, count])
	_check(count >= 40 and non_emissive and pane_luma - brightest >= 0.30,
		"existing non-emissive aperture reads separately from amber glass %d" % index)


func _columns(layout: Node3D) -> void:
	var vault := layout.get_node("VaultOfAsh") as Node3D
	var pier_count: int = 0
	for child: Node in layout.get_children():
		if not child is StaticBody3D or not String(child.name).begins_with("Pier"):
			continue
		pier_count += 1
		var pier := child as StaticBody3D
		var vertices: int = 0
		for part: Node in vault.get_children():
			if not part is MeshInstance3D:
				continue
			var view := part as MeshInstance3D
			for surface: int in view.mesh.get_surface_count():
				var points: PackedVector3Array = view.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for point: Vector3 in points:
					var local: Vector3 = pier.to_local(view.to_global(point))
					if absf(local.x) <= 0.36 and absf(local.y) <= 1.41 and absf(local.z) <= 0.435:
						vertices += 1
		_check(vertices > 40, "actual decorative column follows physical pier at %s" % pier.position)
	_check(pier_count == 10, "ten original physical piers, no extra casing collision")


func _docket(docket: Node3D) -> void:
	_check(docket.position.is_equal_approx(Vector3(-7.84, 0, -23.60)) and Counter.READ_REACH == 2.15
		and docket.find_children("*", "CollisionObject3D", true, false).is_empty()
		and docket.find_children("*", "Light3D", true, false).is_empty(),
		"same optional chart, position, reach, and no collider or light")
	var stroke: float = 0.0
	var left: int = 0
	var right: int = 0
	var beginning: int = 0
	var convergence: int = 0
	var bounds_ok: bool = true
	for part: Node in docket.find_children("*", "MeshInstance3D", true, false):
		var view := part as MeshInstance3D
		for surface: int in view.mesh.get_surface_count():
			var arrays: Array = view.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i: int in points.size():
				var c: Color = colors[i]
				if absf(c.r - Archive.INK.r) > 0.005 or absf(c.g - Archive.INK.g) > 0.005 \
					or absf(c.b - Archive.INK.b) > 0.005:
					continue
				var p: Vector3 = docket.to_local(view.to_global(points[i]))
				bounds_ok = bounds_ok and absf(p.y - 1.72) < 0.435 and absf(p.z) < 0.95
				if absf(p.z) < 0.65:
					stroke = maxf(stroke, absf(p.x - 0.113))
					left += int(p.y < 1.52)
					right += int(p.y > 1.92)
				beginning += int(Vector2(p.y - 1.72, p.z - 0.75).length() < 0.08)
				convergence += int(Vector2(p.y - 1.72, p.z + 0.74).length() < 0.08)
	print("PILOT_DOCKET ink_radius=%.3f left=%d right=%d shared_start=%d shared_end=%d" %
		[stroke, left, right, beginning, convergence])
	_check(bounds_ok and left >= 6 and right >= 6 and beginning >= 6 and convergence >= 6,
		"actual ink follows two routes with both original shared endpoints within vellum")
	_check(stroke >= 0.05 and stroke <= 0.06, "existing ink legible as wider bounded physical stroke")


func _case(layout: Node3D) -> void:
	var papers: Node3D = layout.get("papers")
	var lid: Node3D = layout.get("lid")
	_check(not papers.visible and is_zero_approx(lid.rotation.x), "closed case conceals the same letters")
	layout.call("open_case")
	_check(papers.visible and lid.rotation.x < -1.0 and papers.get_child_count() == 3
		and papers.find_children("*", "CollisionObject3D", true, false).is_empty()
		and papers.find_children("*", "Light3D", true, false).is_empty(),
		"original lid reveals exactly three non-target sealed petitions without another light")
	for child: Node in papers.get_children():
		var packet := child as Node3D
		var wax_radius: float = 0.0
		var wax_luma_max: float = 0.0
		var wax_count: int = 0
		var paper_luma: float = 0.0
		var flap_radius: float = 0.0
		for part: Node in packet.find_children("*", "MeshInstance3D", true, false):
			var view := part as MeshInstance3D
			var wax: bool = String(view.name).begins_with("Glass")
			for surface: int in view.mesh.get_surface_count():
				var arrays: Array = view.mesh.surface_get_arrays(surface)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
				for i: int in points.size():
					var p: Vector3 = packet.to_local(view.to_global(points[i]))
					var luma: float = _luma(colors[i])
					if wax:
						wax_radius = maxf(wax_radius, Vector2(p.x, p.z - 0.02).length())
						wax_luma_max = maxf(wax_luma_max, luma)
						wax_count += 1
					else:
						paper_luma = maxf(paper_luma, luma)
						if p.y >= 0.033 and p.y <= 0.082 and p.z < 0.10 and absf(p.x) > 0.05 and luma < 0.36:
							flap_radius = maxf(flap_radius, absf(p.y - 0.056))
		print("PILOT_CASE %s wax_radius=%.3f flap_radius=%.3f paper_wax_contrast=%.3f wax_vertices=%d" %
			[packet.name, wax_radius, flap_radius, paper_luma - wax_luma_max, wax_count])
		_check(wax_count > 40 and wax_radius >= 0.166 and wax_radius <= 0.18
			and paper_luma - wax_luma_max >= 0.32,
			"intact round wax disc reads distinctly on the existing paper")
		_check(flap_radius >= 0.019 and flap_radius <= 0.025,
			"actual closed-flap edges more readable without opening packet")
