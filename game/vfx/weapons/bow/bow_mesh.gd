class_name AshBowMesh
extends RefCounted
## Ashen Longbow model: black horned recurve (swept limbs, bone claws, armoured riser, wrapped grip), ember
## nocks and a thin taut bone-pale string. Original procedural geometry, three materials.
## Local space is the weapon mount's: +X is the aim direction, limbs run along Y, the string sits behind
## the grip (-X). Swap this file to replace the bow art; BowRig only calls build(), set_pull() and set_glow().

const HALF_LENGTH := 0.84  # ~1.7 m tip to tip: about 0.9x the 1.8 m chibi character
const BELLY := 0.26
const NOCK_RISE := 0.18  # the arrow nocks this far above the grip centre, so the fist does not hide it
const STRING_WIDTH := 0.0045
const LIMB_WIDTH_RISER := 0.05  # half extents of the limb cross-section (m): across the bow plane / front to back
const LIMB_WIDTH_TIP := 0.02
const LIMB_DEPTH_MID := 0.034
const LIMB_DEPTH_TIP := 0.022
const LIMB_RINGS := 28
const LIMB_SIDES := 6
const LIMB_STEEL := Color(0.055, 0.05, 0.065)
const BONE := Color(0.95, 0.88, 0.7)
const LEATHER := Color(0.2, 0.09, 0.06)
const STRING_COLOR := Color(0.9, 0.82, 0.66)
## Bone claws and tip horns: [limb s, side of the limb plane (+1 forward / -1 back), reach x, reach y, base radius].
## Mirrored top/bottom. Curved spikes in the bow plane, so they read in profile.
const CLAWS := [[0.3, 1.0, 0.27, 0.16, 0.04], [0.54, 1.0, 0.2, 0.12, 0.032], [0.42, -1.0, -0.14, 0.14, 0.024]]
const HORN_REACH := Vector2(0.16, 0.2)
const ARROW_LENGTH := 0.85
const ARROW_RADIUS := 0.016

var root := Node3D.new()
var string_mesh := ImmediateMesh.new()
var _string_node := MeshInstance3D.new()
var _string_material: StandardMaterial3D
var _nock_material: StandardMaterial3D
var _pull := -1.0
## Arrow nocked on the string while drawing; points along +X (the aim) with its tail on the nock.
var arrow: Node3D  # set by build(); a default Node3D here would be built and leaked on every AshBowMesh.new()

static func build() -> AshBowMesh:
	var bow := AshBowMesh.new()
	bow.root.name = "BowModel"
	bow.root.add_child(_body())
	bow.root.add_child(_claws())
	bow.root.add_child(_grip_wrap())
	for sign_y in [1.0, -1.0]:
		var gem := MeshInstance3D.new()
		gem.name = "Gem"
		var gem_mesh := SphereMesh.new()
		gem_mesh.radius = 0.02
		gem_mesh.height = 0.04
		gem_mesh.radial_segments = 6
		gem_mesh.rings = 3
		gem.mesh = gem_mesh
		gem.set_surface_override_material(0, AshWeaponModel.make_material(&"gem", _spec(), 0.0, 1.0))
		gem.position = Vector3(0.062, 0.12 * float(sign_y), 0.0)
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bow.root.add_child(gem)
	bow._nock_material = StandardMaterial3D.new()
	bow._nock_material.albedo_color = Color(1.0, 0.5, 0.12)
	bow._nock_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bow._nock_material.emission_enabled = true
	bow._nock_material.emission = Color(1.0, 0.4, 0.08)
	bow._nock_material.emission_energy_multiplier = 2.0
	for sign_y in [1.0, -1.0]:
		var nock := MeshInstance3D.new()
		nock.name = "Nock"
		var sphere := SphereMesh.new()
		sphere.radius = 0.026
		sphere.height = 0.052
		sphere.radial_segments = 8
		sphere.rings = 4
		nock.mesh = sphere
		nock.material_override = bow._nock_material
		nock.position = _limb_point(float(sign_y))
		bow.root.add_child(nock)
	bow._string_material = StandardMaterial3D.new()
	bow._string_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bow._string_material.albedo_color = STRING_COLOR
	bow._string_material.emission_enabled = true
	bow._string_material.emission = Color(1.0, 0.62, 0.3)
	bow._string_material.emission_energy_multiplier = 0.5
	bow._string_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	bow._string_node.name = "String"
	bow._string_node.mesh = bow.string_mesh
	bow._string_node.material_override = bow._string_material
	bow._string_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bow.root.add_child(bow._string_node)
	bow.arrow = _nocked_arrow()
	bow.root.add_child(bow.arrow)
	bow.set_pull(0.0)
	bow.arrow.visible = false
	return bow

static func _nocked_arrow() -> Node3D:
	var holder := Node3D.new()
	holder.name = "NockedArrow"
	var shaft := AshArrowVisual.model_node()
	# The shared model points down -Z with its centre at the origin; turn it to +X, tail on the nock.
	var scale_to := ARROW_LENGTH / AshArrowVisual.SHAFT_LENGTH
	shaft.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3.ONE * scale_to), Vector3(ARROW_LENGTH * 0.5, 0.0, 0.0))
	holder.add_child(shaft)
	return holder

static func _spec() -> Dictionary:
	return {"steel": LIMB_STEEL, "edge_dark": 0.3, "metallic": 0.55, "rim": Color(1.0, 0.45, 0.12), "rim_strength": 0.85, "rim_power": 2.0,
		"wood": LEATHER, "gem_heat": 1.4}

## Black recurve body (original geometry): the swept limb along the centreline the string anchors to
## (_limb_point), an armoured riser plate on the front and tip horns hooking forward.
static func _body() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Limbs"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: Array[int] = [0]
	var limb: Array[Vector3] = []
	var rx: Array[float] = []
	var rz: Array[float] = []
	for r in LIMB_RINGS + 1:
		var s := lerpf(-1.0, 1.0, float(r) / float(LIMB_RINGS))
		var radii := _limb_radii(s)
		var cap := 0.3 if (r == 0 or r == LIMB_RINGS) else 1.0
		limb.append(_limb_point(s))
		rx.append(radii.x * cap)
		rz.append(radii.y * cap)
	_sweep(st, count, limb, rx, rz, LIMB_SIDES)
	# Armoured riser plate on the enemy-facing side of the grip, tapering to points top and bottom.
	var plate: Array[Vector3] = []
	var plate_rx: Array[float] = []
	var plate_rz: Array[float] = []
	for i in 9:
		var t := float(i) / 8.0
		var y := lerpf(-0.27, 0.27, t)
		var bulge := sin(t * PI)
		plate.append(Vector3(0.03 + 0.03 * bulge, y, 0.0))
		plate_rx.append(0.012 + 0.03 * bulge)
		plate_rz.append(0.01 + 0.036 * bulge)
	_sweep(st, count, plate, plate_rx, plate_rz, 6)
	for sign_y in [1.0, -1.0]:
		var tip := _limb_point(float(sign_y))
		_spike(st, count, tip, tip + Vector3(-0.02, 0.09 * float(sign_y), 0.0), tip + Vector3(HORN_REACH.x, HORN_REACH.y * float(sign_y), 0.0), 0.02)
	st.generate_normals()
	node.mesh = st.commit()
	node.set_surface_override_material(0, AshWeaponModel.make_material(&"steel", _spec(), 0.0, 1.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Bone claws jutting from the limbs, mirrored top and bottom.
static func _claws() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Claws"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: Array[int] = [0]
	for claw: Array in CLAWS:
		for sign_y in [1.0, -1.0]:
			var base := _limb_point(float(claw[0]) * float(sign_y))
			var reach := Vector3(float(claw[2]), float(claw[3]) * float(sign_y), 0.0)
			var control := base + Vector3(reach.x * 0.9, reach.y * 0.2, 0.0)
			_spike(st, count, base, control, base + reach, float(claw[4]))
	st.generate_normals()
	node.mesh = st.commit()
	node.set_surface_override_material(0, AshWeaponModel.make_material(&"wood", {"wood": BONE}, 0.0, 1.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Cross-section half extents (in the bow plane, across the bow) at s in [-1, 1] along the limb.
static func _limb_radii(s: float) -> Vector2:
	var t := absf(s)
	var riser := 1.0 - smoothstep(0.1, 0.3, t)
	var taper := smoothstep(0.1, 1.0, t)
	return Vector2(lerpf(LIMB_WIDTH_RISER, LIMB_WIDTH_TIP, taper), lerpf(LIMB_DEPTH_MID, LIMB_DEPTH_TIP, taper)) * (1.0 + 0.3 * riser)

## Curved tapering spike in the bow plane (quadratic bezier base -> tip), 5 segments, 5 sides.
static func _spike(st: SurfaceTool, count: Array[int], base: Vector3, control: Vector3, tip: Vector3, radius: float) -> void:
	var points: Array[Vector3] = []
	var rx: Array[float] = []
	var rz: Array[float] = []
	var segments := 5
	for i in segments + 1:
		var t := float(i) / float(segments)
		points.append(base.lerp(control, t).lerp(control.lerp(tip, t), t))
		var r := radius * pow(1.0 - t, 0.9)
		rx.append(r)
		rz.append(r * 0.8)
	_sweep(st, count, points, rx, rz, 5)

## Sweeps an elliptical ring (rx in the bow plane, rz across it) along `points`, appending indexed triangles.
static func _sweep(st: SurfaceTool, count: Array[int], points: Array[Vector3], rx: Array[float], rz: Array[float], sides: int) -> void:
	var rows := points.size()
	var first := count[0]
	for r in rows:
		var before := points[maxi(r - 1, 0)]
		var after := points[mini(r + 1, rows - 1)]
		var tangent := (after - before).normalized()
		var across := Vector3(tangent.y, -tangent.x, 0.0).normalized()
		for k in sides:
			var a := TAU * float(k) / float(sides)
			st.set_uv(Vector2(float(k) / float(sides), float(r) / float(rows - 1)))
			st.add_vertex(points[r] + across * cos(a) * rx[r] + Vector3.BACK * sin(a) * rz[r])
	for r in rows - 1:
		for k in sides:
			var n := (k + 1) % sides
			var i0 := first + r * sides + k
			var i1 := first + r * sides + n
			var i2 := first + (r + 1) * sides + k
			var i3 := first + (r + 1) * sides + n
			for index in [i0, i2, i1, i1, i2, i3]:
				st.add_index(index)
	count[0] = first + rows * sides

## Leather wrap over the riser (ribbed so it reads as bound strips) plus a dark pommel ring either end.
static func _grip_wrap() -> MeshInstance3D:
	var grip := MeshInstance3D.new()
	grip.name = "Grip"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: Array[int] = [0]
	var points: Array[Vector3] = []
	var rx: Array[float] = []
	var rz: Array[float] = []
	var bands := 12
	for i in bands + 1:
		points.append(Vector3(0.0, lerpf(-0.09, 0.09, float(i) / float(bands)), 0.0))
		var r := 0.034 if i % 2 == 0 else 0.039
		if i == 0 or i == bands:
			r = 0.041
		rx.append(r)
		rz.append(r)
	_sweep(st, count, points, rx, rz, 8)
	st.generate_normals()
	grip.mesh = st.commit()
	grip.set_surface_override_material(0, AshWeaponModel.make_material(&"wood", _spec(), 0.0, 1.0))
	grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return grip

## Point on the limb centreline for s in [-1, 1] (0 = grip).
static func _limb_point(s: float) -> Vector3:
	return Vector3(-BELLY * s * s, HALF_LENGTH * s, 0.0)

## Pulls the string back by `pull` metres (0 = rest). Rebuilds only when the value changes.
func set_pull(pull: float) -> void:
	if is_equal_approx(pull, _pull):
		return
	_pull = pull
	var top := _limb_point(1.0)
	var bottom := _limb_point(-1.0)
	var nock := Vector3(top.x - pull, NOCK_RISE, 0.0)
	arrow.position = nock
	arrow.visible = pull > 0.03
	string_mesh.clear_surfaces()
	for axis in [Vector3.BACK, Vector3.RIGHT]:
		var offset: Vector3 = axis * STRING_WIDTH
		string_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for point in [top, nock, bottom]:
			string_mesh.surface_add_vertex(point + offset)
			string_mesh.surface_add_vertex(point - offset)
		string_mesh.surface_end()

## Where an arrow nocks at the current pull, in the model's local space.
func nock_position() -> Vector3:
	return Vector3(_limb_point(1.0).x - maxf(_pull, 0.0), NOCK_RISE, 0.0)

## Emissive strength of nocks and string (charge build-up, hit flash).
func set_glow(mult: float) -> void:
	AshWeaponModel.set_energy(root, mult)
	_nock_material.emission_energy_multiplier = 2.0 * mult
	_string_material.emission_energy_multiplier = 0.5 * mult
