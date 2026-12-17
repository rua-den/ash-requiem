class_name AshWeaponGeo
extends RefCounted
## Tiny procedural-mesh toolkit for the hand-built weapon art (katana, whip head). One SurfaceTool per material
## kind (steel | edge | dark | wood | accent | gem); triangles are wound automatically so they face away from
## an "inside" point, which keeps every call site free of winding maths. Presentation only.

const KINDS: Array[StringName] = [&"steel", &"edge", &"dark", &"wood", &"accent", &"gem"]

static func new_set() -> Dictionary:
	var set := {}
	for kind in KINDS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		set[kind] = st
	return set

## Godot front faces are clockwise: cross(b - a, c - a) must point INTO the part.
static func tri(set: Dictionary, kind: StringName, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	var st := set[kind] as SurfaceTool
	var n := (b - a).cross(c - a)
	if n.dot((a + b + c) / 3.0 - inside) > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func centroid(pts: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for p in pts:
		sum += p
	return sum / maxf(float(pts.size()), 1.0)

## Oval ring of n points in the XZ plane at height y (mesh space).
static func oval(n: int, rx: float, rz: float, y: float, x_off := 0.0, phase := 0.0) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in n:
		var a := TAU * float(i) / float(n) + phase
		ring.append(Vector3(x_off + cos(a) * rx, y, sin(a) * rz))
	return ring

## Skins consecutive equal-size rings. kinds: one kind for every segment, or one per ring point (segment j -> j..j+1).
static func loft(set: Dictionary, kinds: Array, rings: Array) -> void:
	for r in range(rings.size() - 1):
		var a: PackedVector3Array = rings[r]
		var b: PackedVector3Array = rings[r + 1]
		var n := a.size()
		var inside := (centroid(a) + centroid(b)) * 0.5
		for j in n:
			var k := (j + 1) % n
			var kind: StringName = kinds[j % kinds.size()]
			tri(set, kind, a[j], a[k], b[j], inside)
			tri(set, kind, a[k], b[k], b[j], inside)

static func cap(set: Dictionary, kind: StringName, ring: PackedVector3Array, inside: Vector3) -> void:
	var c := centroid(ring)
	for j in ring.size():
		tri(set, kind, ring[j], ring[(j + 1) % ring.size()], c, inside)

static func fan(set: Dictionary, kind: StringName, ring: PackedVector3Array, apex: Vector3) -> void:
	var inside := (centroid(ring) + apex) * 0.5
	for j in ring.size():
		tri(set, kind, ring[j], ring[(j + 1) % ring.size()], apex, inside)

## Cone / spike: a small ring of `sides` points around `axis` at `base`, converging on `apex`.
static func spike(set: Dictionary, kind: StringName, base: Vector3, apex: Vector3, radius: float, sides := 4) -> void:
	var axis := (apex - base).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := axis.cross(side)
	var ring := PackedVector3Array()
	for i in sides:
		var a := TAU * float(i) / float(sides)
		ring.append(base + side * cos(a) * radius + up * sin(a) * radius)
	fan(set, kind, ring, apex)
	cap(set, kind, ring, apex)

## Flat plate from an outline of (x, y_offset, z) points (star-shaped about the origin), thickness h along Y.
static func plate(set: Dictionary, kind: StringName, outline: PackedVector3Array, y: float, h: float) -> void:
	var top := PackedVector3Array()
	var bottom := PackedVector3Array()
	for p in outline:
		top.append(Vector3(p.x, y + p.y + h * 0.5, p.z))
		bottom.append(Vector3(p.x, y + p.y - h * 0.5, p.z))
	var mid := Vector3(0.0, y, 0.0)
	cap(set, kind, top, mid)
	cap(set, kind, bottom, mid)
	loft(set, [kind], [top, bottom])

static func octa(set: Dictionary, kind: StringName, center: Vector3, r: Vector3) -> void:
	var ring := PackedVector3Array([center + Vector3(r.x, 0, 0), center + Vector3(0, 0, r.z), center - Vector3(r.x, 0, 0), center - Vector3(0, 0, r.z)])
	fan(set, kind, ring, center + Vector3(0, r.y, 0))
	fan(set, kind, ring, center - Vector3(0, r.y, 0))

## Commits every non-empty surface; returns {mesh, kinds} with kinds[i] the kind of surface i.
static func finish(set: Dictionary) -> Dictionary:
	var mesh := ArrayMesh.new()
	var kinds: Array[StringName] = []
	for kind in KINDS:
		var st := set[kind] as SurfaceTool
		st.generate_normals()
		var tmp := st.commit()
		if tmp.get_surface_count() == 0:
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tmp.surface_get_arrays(0))
		kinds.append(kind)
	return {"mesh": mesh, "kinds": kinds}

## Mesh-space +Y -> rig +X (the weapon rig convention), same turn AshWeaponModel uses.
static func rig_basis() -> Basis:
	return Basis(Vector3.BACK, -PI * 0.5)
