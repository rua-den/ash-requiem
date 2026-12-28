extends RefCounted
## Static scenery collected into a few vertex-coloured meshes (one per material and stretch of map), so a dressed map
## costs a handful of draw calls instead of one per stone. Positions are layout-local metres. No colliders.

const CHUNK_M := 32.0
const BINS: Array[StringName] = [&"floor", &"stone", &"base", &"hedge", &"foliage", &"glow", &"glass", &"winch", &"bank"]
## Bins that throw a moon shadow.
const CASTERS: Array[StringName] = [&"stone", &"hedge", &"winch"]


class Surface:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


var _surfaces: Dictionary[Vector2i, Surface] = {}
var _sources: Dictionary = {}


## One surface's arrays, moved by `xform` and painted `color`.
func add(bin: StringName, arrays: Array, xform: Transform3D, color: Color) -> void:
	var vertices: PackedVector3Array = xform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if xform.basis != Basis.IDENTITY:
		var turn: Basis = xform.basis.inverse().transposed()
		normals = normals.duplicate()
		for index: int in normals.size():
			normals[index] = (turn * normals[index]).normalized()
	var indices := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		indices = arrays[Mesh.ARRAY_INDEX]
	_put(bin, vertices, normals, color, indices)


## A whole module scene. `tint` maps a surface's material to the colour it wears here.
func module(bin: StringName, scene: PackedScene, xform: Transform3D, tint: Callable) -> void:
	if not _sources.has(scene):
		var parts: Array = []
		var root: Node3D = scene.instantiate()
		for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var local := Transform3D.IDENTITY
			var at: Node = mesh
			while at != root:
				local = (at as Node3D).transform * local
				at = at.get_parent()
			for surface: int in mesh.mesh.get_surface_count():
				parts.append([mesh.mesh.surface_get_arrays(surface), local, mesh.mesh.surface_get_material(surface)])
		root.free()
		_sources[scene] = parts
	for part: Array in _sources[scene]:
		add(bin, part[0], xform * (part[1] as Transform3D), tint.call(part[2]))


func box(bin: StringName, center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	var half := size * 0.5
	var corners := PackedVector3Array()
	for y: float in [half.y, -half.y]:
		for corner: Vector2 in [Vector2(-half.x, half.z), Vector2(half.x, half.z), Vector2(half.x, -half.z), Vector2(-half.x, -half.z)]:
			corners.append(Vector3(corner.x, y, corner.y))
	prism(bin, Transform3D(Basis(Vector3.UP, yaw), center) * corners, color)


## Eight corners: the top face (south-west, south-east, north-east, north-west), then the same four below.
func prism(bin: StringName, corners: PackedVector3Array, color: Color) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for face: Vector4i in [Vector4i(0, 3, 2, 1), Vector4i(4, 5, 6, 7), Vector4i(0, 1, 5, 4),
			Vector4i(1, 2, 6, 5), Vector4i(2, 3, 7, 6), Vector4i(3, 0, 4, 7)]:
		# Godot's front faces wind clockwise.
		var normal: Vector3 = (corners[face.z] - corners[face.x]).cross(corners[face.y] - corners[face.x]).normalized()
		for index: int in [face.x, face.y, face.z, face.x, face.z, face.w]:
			vertices.append(corners[index])
			normals.append(normal)
	_put(bin, vertices, normals, color)


## A tapered limb from `from` to `to`.
func limb(bin: StringName, from: Vector3, to: Vector3, radius_from: float, radius_to: float, color: Color, sides := 6) -> void:
	var along := (to - from).normalized()
	var side := along.cross(Vector3.FORWARD if absf(along.y) > 0.9 else Vector3.UP).normalized()
	var surface := _surface(bin, from.z)
	for index: int in sides:
		var a := side.rotated(along, TAU * index / sides)
		var b := side.rotated(along, TAU * (index + 1) / sides)
		var normal := (a + b).normalized()
		var base: int = surface.vertices.size()
		surface.vertices.append(from + a * radius_from)
		surface.vertices.append(to + a * radius_to)
		surface.vertices.append(to + b * radius_to)
		surface.vertices.append(from + b * radius_from)
		for corner: int in 4:
			surface.normals.append(normal)
			surface.colors.append(color)
		for corner: int in [0, 2, 1, 0, 3, 2]:
			surface.indices.append(base + corner)


## A flat-shaded low-poly clump: hedges, stones, blossom cores.
func clump(bin: StringName, center: Vector3, radius: Vector3, color: Color, rng: RandomNumberGenerator) -> void:
	var points := PackedVector3Array()
	for ring: int in 4:
		var lat: float = PI * (ring / 3.0 - 0.5)
		for spoke: int in 6:
			var lon: float = TAU * (spoke + 0.5 * (ring % 2)) / 6.0
			var wobble: float = 1.0 + rng.randf_range(-0.22, 0.22)
			points.append(center + Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)) * radius * wobble)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for ring: int in 3:
		for spoke: int in 6:
			var next: int = (spoke + 1) % 6
			var a: int = ring * 6 + spoke
			var b: int = a + 6
			var c: int = (ring + 1) * 6 + next
			var d: int = ring * 6 + next
			for triangle: Vector3i in [Vector3i(a, b, c), Vector3i(a, c, d)]:
				var first: Vector3 = points[triangle.x]
				var second: Vector3 = points[triangle.y]
				var third: Vector3 = points[triangle.z]
				var normal: Vector3 = (third - first).cross(second - first).normalized()
				if normal.dot((first + second + third) / 3.0 - center) < 0.0:
					normal = -normal
					var swap := second
					second = third
					third = swap
				vertices.append(first)
				vertices.append(second)
				vertices.append(third)
				for corner: int in 3:
					normals.append(normal)
	_put(bin, vertices, normals, color)


## A single pointed leaf, lit from the side `facing` looks to.
func leaf(bin: StringName, at: Vector3, facing: Vector3, up: Vector3, length: float, color: Color) -> void:
	var normal := facing.normalized()
	var long := (up - normal * up.dot(normal)).normalized() * length * 0.5
	var wide := long.cross(normal) * 0.55
	var surface := _surface(bin, at.z)
	var base: int = surface.vertices.size()
	surface.vertices.append(at + long)
	surface.vertices.append(at + wide)
	surface.vertices.append(at - long)
	surface.vertices.append(at - wide)
	for corner: int in 4:
		surface.normals.append(normal)
		surface.colors.append(color)
	surface.indices.append(base)
	surface.indices.append(base + 1)
	surface.indices.append(base + 2)
	surface.indices.append(base)
	surface.indices.append(base + 2)
	surface.indices.append(base + 3)


func commit(parent: Node3D, materials: Dictionary) -> void:
	for key: Vector2i in _surfaces:
		var bin: StringName = BINS[key.x]
		var surface: Surface = _surfaces[key]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surface.vertices
		arrays[Mesh.ARRAY_NORMAL] = surface.normals
		arrays[Mesh.ARRAY_COLOR] = surface.colors
		arrays[Mesh.ARRAY_INDEX] = surface.indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var instance := MeshInstance3D.new()
		instance.name = "%s%d" % [String(bin).capitalize(), key.y]
		instance.mesh = mesh
		instance.material_override = materials[bin]
		if not CASTERS.has(bin):
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance, true)
	_surfaces.clear()
	_sources.clear()


func _surface(bin: StringName, z: float) -> Surface:
	var key := Vector2i(BINS.find(bin), floori(z / CHUNK_M))
	var found: Surface = _surfaces.get(key)
	if found == null:
		found = Surface.new()
		_surfaces[key] = found
	return found


## Layout-space triangles. Without `indices` every three vertices are one.
func _put(bin: StringName, vertices: PackedVector3Array, normals: PackedVector3Array, color: Color,
		indices := PackedInt32Array()) -> void:
	var surface := _surface(bin, vertices[0].z)
	var base: int = surface.vertices.size()
	surface.vertices.append_array(vertices)
	surface.normals.append_array(normals)
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	colors.fill(color)
	surface.colors.append_array(colors)
	if indices.is_empty():
		for index: int in vertices.size():
			surface.indices.append(base + index)
	else:
		for index: int in indices:
			surface.indices.append(base + index)
