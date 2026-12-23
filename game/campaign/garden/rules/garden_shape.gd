class_name AshGardenShape
extends RefCounted
## Ground geometry shared by the hit tests and the pictures: whatever decides a hit also builds the mesh, from the same
## numbers. Sector angles are measured from the facing (-Z of the drawing node), positive toward its right (+X).

const LOOK: AshGardenTellLook = preload("res://game/campaign/garden/rules/tell_look.tres")
const ARC_STEP_DEG := 3.0

static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

static func flat_dir(v: Vector3) -> Vector3:
	var planar := Vector3(v.x, 0.0, v.z)
	return planar.normalized() if planar.length_squared() > 0.000001 else Vector3.FORWARD

## Yaw that turns a node's -Z onto `dir`.
static func yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)

# ---- hit tests ---------------------------------------------------------------

## Annular sector on the ground: inside `inner` is safe, past `outer` is safe.
static func sector_contains(point: Vector3, origin: Vector3, facing: Vector3, inner: float, outer: float, half_deg: float) -> bool:
	var to := flat(point - origin)
	var distance := to.length()
	if distance < inner or distance > outer:
		return false
	var front := flat(flat_dir(facing))
	return distance < 0.0001 or absf(front.angle_to(to)) <= deg_to_rad(half_deg) + 0.00001

static func distance_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var length_squared := ab.length_squared()
	var t := clampf((point - a).dot(ab) / length_squared, 0.0, 1.0) if length_squared > 0.0000001 else 0.0
	return point.distance_to(a + ab * t)

## Fraction 0..1 of the step from -> to at which it first touches the circle, or -1. Swept, so a step longer than the
## whole circle is still caught at the near side.
static func first_circle_crossing(from: Vector2, to: Vector2, center: Vector2, radius: float) -> float:
	var d := to - from
	var f := from - center
	var a := d.length_squared()
	if a < 0.0000001:
		return -1.0
	var b := 2.0 * f.dot(d)
	var disc := b * b - 4.0 * a * (f.length_squared() - radius * radius)
	if disc < 0.0:
		return -1.0
	var root := sqrt(disc)
	var enter := (-b - root) / (2.0 * a)
	# A step that starts on the circle heading in still enters it, whatever the last decimal says.
	if b < 0.0 and enter >= -0.0001 and enter <= 1.0:
		return maxf(enter, 0.0)
	for t: float in [enter, (-b + root) / (2.0 * a)]:
		if t > 0.000001 and t <= 1.0:
			return t
	return -1.0

# ---- meshes ------------------------------------------------------------------

static func point_on(radius: float, angle_deg: float) -> Vector3:
	var a := deg_to_rad(angle_deg)
	return Vector3(sin(a) * radius, 0.0, -cos(a) * radius)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(v)

static func add_band(st: SurfaceTool, inner: float, outer: float, from_deg: float, to_deg: float) -> void:
	var steps := maxi(ceili(absf(to_deg - from_deg) / ARC_STEP_DEG), 1)
	for i in steps:
		var a := lerpf(from_deg, to_deg, float(i) / float(steps))
		var b := lerpf(from_deg, to_deg, float(i + 1) / float(steps))
		_quad(st, point_on(inner, a), point_on(outer, a), point_on(outer, b), point_on(inner, b))

static func band_mesh(inner: float, outer: float, from_deg: float, to_deg: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_band(st, inner, outer, from_deg, to_deg)
	return st.commit()

## Border of an annular sector, drawn inward so it never claims more ground than the hit test.
static func sector_outline_mesh(inner: float, outer: float, half_deg: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_band(st, outer - width, outer, -half_deg, half_deg)
	if half_deg >= 180.0 and inner <= 0.0:
		return st.commit()  # a full disc has one edge: no seam, no dot in the middle
	add_band(st, inner, inner + width, -half_deg, half_deg)
	for side: float in [-1.0, 1.0]:
		var edge := half_deg * side
		var inward := Basis(Vector3.UP, -deg_to_rad(edge)) * Vector3(-side * width, 0.0, 0.0)
		_quad(st, point_on(inner, edge), point_on(outer, edge), point_on(outer, edge) + inward, point_on(inner, edge) + inward)
	return st.commit()

static func material(color: Color, priority := 0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.disable_fog = true
	m.albedo_color = color
	m.render_priority = priority
	return m

static func instance(mesh: Mesh, mat: Material, height := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position.y = height
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## A flight lane toward -Z: every ground point within `half_width` of the segment, the exact test an arrow uses.
## Children "Body" (unit length, scaled by set_lane_length), "Near" and "Far" caps share one material.
static func lane(length: float, half_width: float, mat: Material) -> Node3D:
	var root := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, Vector3(-half_width, 0, 0), Vector3(half_width, 0, 0), Vector3(half_width, 0, -1), Vector3(-half_width, 0, -1))
	var body := instance(st.commit(), mat)
	body.name = "Body"
	root.add_child(body)
	var near := instance(band_mesh(0.0, half_width, 90.0, 270.0), mat)
	near.name = "Near"
	root.add_child(near)
	var far := instance(band_mesh(0.0, half_width, -90.0, 90.0), mat)
	far.name = "Far"
	root.add_child(far)
	set_lane_length(root, length)
	return root

## A border `width` wide just inside the edge of a lane() (both sides and both caps). It hangs under the lane's parts,
## so set_lane_length moves it with them.
static func add_lane_border(lane_node: Node3D, half_width: float, width: float, mat: Material, node_name: String, height: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := half_width - width
	for side: float in [-1.0, 1.0]:
		var a := side * inner
		var b := side * half_width
		_quad(st, Vector3(a, 0, 0), Vector3(b, 0, 0), Vector3(b, 0, -1), Vector3(a, 0, -1))
	var meshes := {"Body": st.commit(), "Near": band_mesh(inner, half_width, 90.0, 270.0), "Far": band_mesh(inner, half_width, -90.0, 90.0)}
	for part: String in meshes:
		var mi := instance(meshes[part], mat, height)
		mi.name = node_name
		lane_node.get_node(part).add_child(mi)

static func set_lane_length(lane_node: Node3D, length: float) -> void:
	(lane_node.get_node("Body") as Node3D).scale.z = maxf(length, 0.001)
	(lane_node.get_node("Far") as Node3D).position.z = -maxf(length, 0.0)
