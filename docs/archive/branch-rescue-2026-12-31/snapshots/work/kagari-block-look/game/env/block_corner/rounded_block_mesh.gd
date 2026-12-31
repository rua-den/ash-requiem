extends RefCounted
## Small rounded edge strips around six flat faces. Project samples onto a
## rounded box so adjacent faces share both the edge position and normal.

static func build(size: Vector3, edge_radius: float) -> ArrayMesh:
	var half: Vector3 = size * 0.5
	var radius: float = minf(edge_radius, half[half.min_axis_index()] * 0.9)
	var core: Vector3 = half - Vector3.ONE * radius
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index: int = 0
	for axis in 3:
		var u: int = (axis + 1) % 3
		var v: int = (axis + 2) % 3
		for direction: float in [-1.0, 1.0]:
			var cols: PackedFloat32Array = _samples(half[u], radius)
			var rows: PackedFloat32Array = _samples(half[v], radius)
			_point_face(surface, axis, u, v, direction, half, core, radius, cols, rows)
			for row in rows.size() - 1:
				for col in cols.size() - 1:
					var a: int = index + row * cols.size() + col
					var b: int = a + 1
					var c: int = a + cols.size()
					var d: int = c + 1
					var indices: Array = [a, c, b, b, c, d] if direction > 0.0 else [a, b, c, b, d, c]
					for vertex: int in indices:
						surface.add_index(vertex)
			index += cols.size() * rows.size()
	return surface.commit()


static func _samples(half: float, radius: float) -> PackedFloat32Array:
	return PackedFloat32Array([-half, -half + radius * 0.5, -half + radius,
		half - radius, half - radius * 0.5, half])


static func _point_face(surface: SurfaceTool, axis: int, u: int, v: int, direction: float, half: Vector3,
		core: Vector3, radius: float, cols: PackedFloat32Array, rows: PackedFloat32Array) -> void:
	for y: float in rows:
		for x: float in cols:
			var sample := Vector3.ZERO
			sample[axis] = direction * half[axis]
			sample[u] = x
			sample[v] = y
			var nearest: Vector3 = sample.clamp(-core, core)
			var normal: Vector3 = (sample - nearest).normalized()
			surface.set_normal(normal)
			surface.add_vertex(nearest + normal * radius)
