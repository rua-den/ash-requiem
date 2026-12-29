extends RefCounted
## Collision for an authored ribbon. Clockwise triangles describe the real top, underside,
## and exposed skirts. Adjacent cells share vertices; no bevel or vertical transverse face
## exists between them to intercept a ground ray, a sliding body, or a dash.


static func surface(faces: PackedVector3Array, sw: Vector3, se: Vector3, ne: Vector3, nw: Vector3, depth: float) -> void:
	var below := Vector3.DOWN * depth
	faces.append_array(PackedVector3Array([sw, nw, ne, sw, ne, se,
		sw + below, se + below, ne + below, sw + below, ne + below, nw + below]))


## a→b follows SW→SE→NE→NW→SW, traversing the outside of a top face.
static func skirt(faces: PackedVector3Array, a: Vector3, b: Vector3, depth: float) -> void:
	var below := Vector3.DOWN * depth
	faces.append_array(PackedVector3Array([a, b, b + below, a, b + below, a + below]))


static func install(parent: Node3D, faces: PackedVector3Array, label: String) -> void:
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(collider)
	parent.add_child(body)
