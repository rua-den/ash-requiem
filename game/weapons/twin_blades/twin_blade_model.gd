class_name TwinBladeModel
extends RefCounted
## Procedural curved, serrated falchion for the Ember & Rime twin blades: convex serrated edge, ridged
## shoulders, glowing inlay, upswept quillon, wrapped grip and a jewelled orb pommel. One ArrayMesh with
## four surfaces (steel / accent / wood / gem), recoloured by AshWeaponModel.make_material so the usual
## energy flare keeps working. Built with its long axis on mesh +Y (heat gradient axis) and turned onto the
## rig's +X, grip at the origin, tip exactly on the rig axis (hit reach = spec.length). Presentation only.
##
## spec keys: length, teeth, bulge (edge belly, m), guard_bias (+1 long quillon toward the edge, -1 toward the spine),
## plus the AshWeaponModel colour keys (steel / rim / heat / accent / wood, rim_power, edge_dark, metallic, ...).

const BLADE_START := 0.15
const GUARD_Y := 0.135
const POMMEL_Y := -0.075
const GRIP_SIDES := 6
const SURF_STEEL := 0
const SURF_ACCENT := 1
const SURF_WOOD := 2
const SURF_GEM := 3

## Returns a Node3D "Model" with a MeshInstance3D "Mesh" and a Marker3D "Tip" at the blade tip.
static func build(spec: Dictionary) -> Node3D:
	var length := float(spec.get("length", 0.55))
	var root := Node3D.new()
	root.name = "Model"
	var node := MeshInstance3D.new()
	node.name = "Mesh"
	node.mesh = _build_mesh(spec, length)
	# Rz(-90 deg) turns the mesh +Y onto the rig +X; mesh +X (edge side) points down.
	node.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(spec.get("roll", 0.0)))) * Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO)
	var kinds: Array[StringName] = [&"steel", &"accent", &"wood", &"gem"]
	for i in kinds.size():
		node.set_surface_override_material(i, AshWeaponModel.make_material(kinds[i], spec, BLADE_START, length))
	root.add_child(node)
	var tip := Marker3D.new()
	tip.name = AshWeaponModel.TIP_NAME
	tip.position = Vector3(length, 0.0, 0.0)
	root.add_child(tip)
	return root

static func _build_mesh(spec: Dictionary, length: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var teeth := int(spec.get("teeth", 6))
	var bulge := float(spec.get("bulge", 0.05))
	var bias := float(spec.get("guard_bias", 1.0))
	var steel := _surface()
	var inlay := _surface()
	_blade(steel, inlay, length, teeth, bulge)
	steel.commit(mesh)
	var accent := _surface()
	_guard(accent, bias)
	_lathe(accent, [POMMEL_Y + 0.012, POMMEL_Y - 0.004], [0.026, 0.02], 8, true)
	_lathe(accent, [0.118, 0.128], [0.02, 0.026], 6, true)
	accent.commit(mesh)
	var wood := _surface()
	var ys: Array[float] = []
	var rs: Array[float] = []
	for i in 9:
		ys.append(lerpf(0.108, POMMEL_Y + 0.012, float(i) / 8.0))
		rs.append(0.0225 if i % 2 == 0 else 0.0185)
	_lathe(wood, ys, rs, GRIP_SIDES, false)
	wood.commit(mesh)
	var gem := _surface()
	var orb_y := POMMEL_Y - 0.022
	_lathe(gem, [orb_y + 0.03, orb_y + 0.018, orb_y, orb_y - 0.02, orb_y - 0.03], [0.012, 0.03, 0.036, 0.026, 0.008], 8, true)
	gem.append_from(inlay.commit(), 0, Transform3D.IDENTITY)
	gem.commit(mesh)
	return mesh

static func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st

## Triangle wound so its normal points away from `inside`.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.0000000001:
		return
	var centroid := (a + b + c) / 3.0
	if n.dot(centroid - inside) < 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3) -> void:
	_tri(st, a, b, c, inside)
	_tri(st, a, c, d, inside)

## Rings of vertices joined into a closed tube; `inside` per ring pair is the ring-centre average.
static func _skin(st: SurfaceTool, rings: Array, centers: Array[Vector3]) -> void:
	for i in rings.size() - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var inside := (centers[i] + centers[i + 1]) * 0.5
		for k in r0.size():
			var k2 := (k + 1) % r0.size()
			_quad(st, r0[k], r0[k2], r1[k2], r1[k], inside)

static func _lathe(st: SurfaceTool, ys: Array, radii: Array, sides: int, capped: bool) -> void:
	var rings: Array = []
	var centers: Array[Vector3] = []
	for i in ys.size():
		var ring: Array = []
		for k in sides:
			var a := TAU * float(k) / float(sides)
			ring.append(Vector3(cos(a) * float(radii[i]), float(ys[i]), sin(a) * float(radii[i])))
		rings.append(ring)
		centers.append(Vector3(0.0, float(ys[i]), 0.0))
	_skin(st, rings, centers)
	if not capped:
		return
	for end in [0, ys.size() - 1]:
		var c := centers[end]
		var ring: Array = rings[end]
		var out := centers[1 if end == 0 else ys.size() - 2]
		for k in sides:
			_tri(st, c, ring[k], ring[(k + 1) % sides], out)

## Quillon: a bar along mesh X that sweeps up toward the tip, longer on the `bias` side.
static func _guard(st: SurfaceTool, bias: float) -> void:
	var xs: Array[float] = [-(0.075 - 0.02 * bias), -0.04, 0.0, 0.04, 0.075 + 0.02 * bias]
	var rings: Array = []
	var centers: Array[Vector3] = []
	for i in xs.size():
		var f := absf(xs[i]) / 0.1
		var y := GUARD_Y + 0.06 * f * f
		var hy := lerpf(0.016, 0.005, f)
		var hz := lerpf(0.026, 0.008, f)
		rings.append([Vector3(xs[i], y + hy, hz), Vector3(xs[i], y + hy, -hz), Vector3(xs[i], y - hy, -hz), Vector3(xs[i], y - hy, hz)])
		centers.append(Vector3(xs[i], y, 0.0))
	_skin(st, rings, centers)
	for end in [0, xs.size() - 1]:
		var ring: Array = rings[end]
		var out := centers[1 if end == 0 else xs.size() - 2]
		_quad(st, ring[0], ring[1], ring[2], ring[3], out)

static func _blade(steel: SurfaceTool, inlay: SurfaceTool, length: float, teeth: int, bulge: float) -> void:
	var span := length - BLADE_START
	var us: Array[float] = [0.0, 0.07]
	var tooth: Array[float] = [0.0, 0.0]
	var t0 := 0.16
	var t1 := 0.9
	var step := (t1 - t0) / float(teeth)
	for i in teeth:
		var ua := t0 + step * i
		us.append(ua)
		tooth.append(0.0)
		us.append(ua + step * 0.82)
		tooth.append(1.0)
	us.append(t1)
	tooth.append(0.0)
	us.append(1.0)
	tooth.append(0.0)
	var rings: Array = []
	var centers: Array[Vector3] = []
	var stripe_l: Array = []
	var stripe_r: Array = []
	for i in us.size():
		var u := us[i]
		var y := BLADE_START + span * u
		var xc := bulge * 4.0 * u * (1.0 - u)
		var belly := smoothstep(0.0, 0.5, u)
		var taper := 1.0 - smoothstep(0.78, 1.0, u)
		var we := (0.016 + 0.026 * belly) * taper + 0.013 * tooth[i] * taper * smoothstep(0.1, 0.3, u)
		var ws := 0.011 * (1.0 - smoothstep(0.7, 1.0, u))
		var th := 0.0105 * (1.0 - smoothstep(0.8, 1.0, u))
		rings.append([
			Vector3(xc + we, y, 0.0),
			Vector3(xc + we * 0.4, y, th),
			Vector3(xc - ws, y, th * 0.8),
			Vector3(xc - ws, y, -th * 0.8),
			Vector3(xc + we * 0.4, y, -th),
		])
		centers.append(Vector3(xc, y, 0.0))
		if u > 0.04 and u < 0.82:
			var sx := xc + we * 0.08
			stripe_l.append([Vector3(sx + 0.005, y, th * 1.02), Vector3(sx - 0.005, y, th * 1.02)])
			stripe_r.append([Vector3(sx + 0.005, y, -th * 1.02), Vector3(sx - 0.005, y, -th * 1.02)])
	_skin(steel, rings, centers)
	var base: Array = rings[0]
	_tri(steel, base[0], base[1], base[4], centers[0] + Vector3(0, 0.1, 0))
	_quad(steel, base[1], base[2], base[3], base[4], centers[0] + Vector3(0, 0.1, 0))
	# Inlay: a thin glowing line along each flat, drawn as a ribbon just above the shoulder faces.
	for side in [stripe_l, stripe_r]:
		var z_out: float = 1.0 if side == stripe_l else -1.0
		for i in side.size() - 1:
			var a: Array = side[i]
			var b: Array = side[i + 1]
			_quad(inlay, a[0], a[1], b[1], b[0], Vector3(a[0].x, a[0].y, 0.0) - Vector3(0, 0, -z_out) * 0.1)
