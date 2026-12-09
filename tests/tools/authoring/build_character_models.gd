extends SceneTree
## Authoring tool: builds the primitive character body scenes and saves them as PackedScenes.
##   godot --headless --path . --script res://tests/tools/authoring/build_character_models.gd
## Models face -Z, feet at y = -0.85, shoulder line at y = 0.5 (same frame as the ronin Body).

const RIM_SHADER := "res://game/vfx/shaders/character_rim.gdshader"
const ANIM_SCRIPT := "res://game/characters/models/character_body_anim.gd"
const OUT_DIR := "res://game/characters/models/"

var _shader: Shader
var _root: Node3D

func _initialize() -> void:
	_shader = load(RIM_SHADER) as Shader
	_save(_build_kagari(), "kagari_body")
	_save(_build_nokori(), "nokori_body")
	quit(0)

# ------------------------------------------------------------------ helpers

func _new_root() -> Node3D:
	_root = Node3D.new()
	_root.name = "Model"
	_root.set_script(load(ANIM_SCRIPT))
	return _root

func _save(root: Node3D, file: String) -> void:
	_own(root, root)
	var scene := PackedScene.new()
	var err := scene.pack(root)
	if err != OK:
		push_error("pack failed %s %d" % [file, err])
		return
	err = ResourceSaver.save(scene, OUT_DIR + file + ".tscn")
	print("SAVED ", file, " err=", err)
	root.free()

func _own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		_own(child, root)

func _rim(albedo: Color, rim: Color, rim_strength := 1.1, fill := 0.25, rim_power := 2.2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("rim_strength", rim_strength)
	m.set_shader_parameter("fill", fill)
	m.set_shader_parameter("rim_power", rim_power)
	m.set_shader_parameter("roughness", 0.7)
	return m

func _glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m

func _pivot(parent: Node, node_name: String, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	n.rotation_degrees = rot_deg
	parent.add_child(n)
	return n

func _mesh(parent: Node, node_name: String, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _cyl(top: float, bottom: float, height: float, segments := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segments
	c.rings = 1
	return c

func _sphere(radius: float, segments := 16) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segments
	s.rings = segments / 2
	return s

func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 20
	t.ring_segments = 8
	return t

# ------------------------------------------------------------------ Kagari

func _build_kagari() -> Node3D:
	var root := _new_root()
	var rim := Color(1.0, 0.85, 0.65)
	var ivory := _rim(Color(0.6, 0.56, 0.48), rim, 0.45, 0.16)
	var cream := _rim(Color(0.5, 0.45, 0.38), rim, 0.45, 0.14)
	var crimson := _rim(Color(0.55, 0.05, 0.08), Color(1.0, 0.5, 0.42), 0.6, 0.2)
	var dark_red := _rim(Color(0.3, 0.03, 0.06), Color(1.0, 0.45, 0.4), 0.6, 0.15)
	var gold := _rim(Color(0.78, 0.56, 0.16), Color(1.0, 0.95, 0.7), 0.7, 0.3)
	var ink := _rim(Color(0.035, 0.03, 0.05), Color(0.6, 0.65, 0.95), 0.8, 0.08, 2.6)
	var skin := _rim(Color(0.7, 0.55, 0.46), Color(1.0, 0.9, 0.8), 0.4, 0.2)
	var wood := _rim(Color(0.25, 0.1, 0.08), Color(1.0, 0.6, 0.4), 0.5, 0.15)
	var paper := _glow(Color(0.98, 0.93, 0.8))
	var seal := _glow(Color(0.9, 0.12, 0.1))

	# Legs and feet (swing under the skirt).
	for side in ["L", "R"]:
		var sx := -0.11 if side == "L" else 0.11
		var leg := _pivot(root, "Leg" + side, Vector3(sx, -0.38, 0.0))
		_mesh(leg, "Shin", _cyl(0.045, 0.05, 0.3, 10), cream, Vector3(0, -0.17, 0))
		_mesh(leg, "Tabi", _box(Vector3(0.11, 0.07, 0.26)), ivory, Vector3(0, -0.44, -0.05))
		_mesh(leg, "Geta", _box(Vector3(0.13, 0.04, 0.24)), wood, Vector3(0, -0.485, -0.03))

	var breathe := _pivot(root, "Breathe")
	# Hakama: wide crimson skirt with a gold hem line and a dark pleat band.
	_mesh(breathe, "Hakama", _cyl(0.2, 0.52, 0.64, 24), crimson, Vector3(0, -0.4, 0), Vector3.ZERO, Vector3(1, 1, 0.9))
	_mesh(breathe, "HakamaHem", _cyl(0.515, 0.525, 0.045, 24), dark_red, Vector3(0, -0.7, 0), Vector3.ZERO, Vector3(1, 1, 0.9))
	_mesh(breathe, "HakamaTrim", _cyl(0.5, 0.505, 0.025, 24), gold, Vector3(0, -0.655, 0), Vector3.ZERO, Vector3(1, 1, 0.9))
	_mesh(breathe, "HakamaPleat", _box(Vector3(0.035, 0.55, 0.03)), dark_red, Vector3(0, -0.42, -0.24))
	_mesh(breathe, "HakamaPleatL", _box(Vector3(0.03, 0.5, 0.03)), dark_red, Vector3(-0.17, -0.42, -0.21), Vector3(0, 28, 0))
	_mesh(breathe, "HakamaPleatR", _box(Vector3(0.03, 0.5, 0.03)), dark_red, Vector3(0.17, -0.42, -0.21), Vector3(0, -28, 0))
	# White kosode torso and shoulders.
	_mesh(breathe, "Torso", _cyl(0.2, 0.26, 0.6, 22), ivory, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1, 1, 0.78))
	_mesh(breathe, "Shoulders", _box(Vector3(0.64, 0.12, 0.3)), ivory, Vector3(0, 0.5, 0))
	_mesh(breathe, "Collar", _box(Vector3(0.3, 0.08, 0.04)), crimson, Vector3(-0.07, 0.52, -0.16), Vector3(-18, 0, -24))
	_mesh(breathe, "CollarR", _box(Vector3(0.3, 0.08, 0.04)), crimson, Vector3(0.07, 0.52, -0.16), Vector3(-18, 0, 24))
	_mesh(breathe, "Obi", _cyl(0.275, 0.285, 0.13, 22), crimson, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 1, 0.82))
	_mesh(breathe, "ObiTrim", _cyl(0.287, 0.287, 0.02, 22), gold, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.82))
	# Big back bow with two long tails.
	_mesh(breathe, "BowL", _box(Vector3(0.3, 0.22, 0.06)), crimson, Vector3(-0.15, 0.06, 0.26), Vector3(0, -12, 24))
	_mesh(breathe, "BowR", _box(Vector3(0.3, 0.22, 0.06)), crimson, Vector3(0.15, 0.06, 0.26), Vector3(0, 12, -24))
	_mesh(breathe, "BowKnot", _box(Vector3(0.1, 0.12, 0.09)), dark_red, Vector3(0, 0.06, 0.27))
	for side in [-1.0, 1.0]:
		var tail := _pivot(breathe, "SwayBowTail" + ("L" if side < 0.0 else "R"), Vector3(side * 0.07, 0.0, 0.3))
		_mesh(tail, "Tail", _box(Vector3(0.1, 0.6, 0.02)), crimson, Vector3(0, -0.3, 0.01), Vector3(0, 0, 0))
		_mesh(tail, "TailEnd", _box(Vector3(0.1, 0.05, 0.022)), gold, Vector3(0, -0.57, 0.01))
	# Detached furisode sleeves: a tapered upper panel, a nested swaying hem layer (own Sway pivot so
	# it lags the shoulder), crimson lining and trim. Wide in Z, thin in X, flaring toward the hem.
	for side in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		var sleeve := _pivot(breathe, "SwaySleeve" + tag, Vector3(side * 0.34, 0.47, 0.0), Vector3(0, 0, -side * 12))
		_mesh(sleeve, "Sleeve", _cyl(0.07, 0.15, 0.34, 14), ivory, Vector3(side * 0.05, -0.17, 0.03), Vector3(0, 0, side * 3), Vector3(0.55, 1.0, 1.25))
		_mesh(sleeve, "SleeveEdge", _cyl(0.012, 0.03, 0.33, 6), crimson, Vector3(side * 0.095, -0.17, 0.03), Vector3(0, 0, side * 3), Vector3(0.7, 1.0, 2.6))
		var hem := _pivot(sleeve, "SwaySleeveHem" + tag, Vector3(side * 0.05, -0.33, 0.03), Vector3(0, 0, side * 4))
		_mesh(hem, "SleeveLayer", _cyl(0.15, 0.2, 0.3, 14), cream, Vector3(side * 0.005, -0.15, 0.0), Vector3(0, 0, -side * 2), Vector3(0.5, 1.0, 1.3))
		_mesh(hem, "SleeveLining", _cyl(0.17, 0.215, 0.07, 14), crimson, Vector3(side * 0.005, -0.285, 0.0), Vector3(0, 0, -side * 2), Vector3(0.5, 1.0, 1.3))
		_mesh(hem, "SleeveTrim", _cyl(0.205, 0.21, 0.02, 14), gold, Vector3(side * 0.005, -0.31, 0.0), Vector3(0, 0, -side * 2), Vector3(0.5, 1.0, 1.3))
	_mesh(breathe, "HandL", _sphere(0.05, 10), skin, Vector3(-0.37, -0.08, -0.14))
	# Head, long hair, ribbons, bells.
	_mesh(breathe, "Neck", _cyl(0.06, 0.07, 0.12, 10), skin, Vector3(0, 0.6, 0))
	_mesh(breathe, "Head", _sphere(0.13, 18), skin, Vector3(0, 0.7, -0.01), Vector3.ZERO, Vector3(0.95, 1.05, 0.95))
	_mesh(breathe, "Fringe", _sphere(0.14, 16), ink, Vector3(0, 0.755, 0.0), Vector3.ZERO, Vector3(1.05, 0.62, 1.08))
	_mesh(breathe, "HairBack", _sphere(0.17, 16), ink, Vector3(0, 0.69, 0.05), Vector3.ZERO, Vector3(1.05, 1.0, 1.0))
	_mesh(breathe, "SideLockL", _box(Vector3(0.045, 0.3, 0.045)), ink, Vector3(-0.135, 0.6, -0.05))
	_mesh(breathe, "SideLockR", _box(Vector3(0.045, 0.3, 0.045)), ink, Vector3(0.135, 0.6, -0.05))
	var hair := _pivot(breathe, "SwayHair", Vector3(0, 0.66, 0.12))
	_mesh(hair, "Hair", _box(Vector3(0.28, 1.0, 0.09)), ink, Vector3(0, -0.5, 0.02))
	_mesh(hair, "HairTie", _box(Vector3(0.24, 0.06, 0.1)), crimson, Vector3(0, -0.56, 0.02))
	_mesh(hair, "HairTip", _box(Vector3(0.17, 0.14, 0.06)), ink, Vector3(0, -1.04, 0.02))
	_mesh(breathe, "HairRibbon", _box(Vector3(0.22, 0.07, 0.1)), crimson, Vector3(0, 0.64, 0.14))
	_mesh(breathe, "BowTopL", _box(Vector3(0.17, 0.045, 0.08)), crimson, Vector3(-0.1, 0.91, 0.03), Vector3(0, 0, 28))
	_mesh(breathe, "BowTopR", _box(Vector3(0.17, 0.045, 0.08)), crimson, Vector3(0.1, 0.91, 0.03), Vector3(0, 0, -28))
	_mesh(breathe, "BowTopKnot", _sphere(0.04, 8), dark_red, Vector3(0, 0.89, 0.03))
	_mesh(breathe, "Tiara", _box(Vector3(0.27, 0.035, 0.11)), gold, Vector3(0, 0.8, -0.08), Vector3(-18, 0, 0))
	for i in 3:
		var bell := _pivot(breathe, "BobBell%d" % i, Vector3(0.12 + float(i) * 0.03, 0.82 - float(i) * 0.07, -0.06))
		_mesh(bell, "Bell", _sphere(0.032, 8), gold)
	# Floating ofuda tags orbiting the body.
	var orbit := _pivot(root, "OrbitTags", Vector3(0, 0.15, 0))
	for i in 5:
		var a := TAU * float(i) / 5.0
		var holder := _pivot(orbit, "BobTag%d" % i, Vector3(cos(a) * 0.78, 0.05 + 0.14 * float(i % 2), sin(a) * 0.78), Vector3(0, rad_to_deg(PI * 0.5 - a), 0))
		_mesh(holder, "Paper", _box(Vector3(0.22, 0.52, 0.012)), paper, Vector3.ZERO)
		_mesh(holder, "Mark", _box(Vector3(0.07, 0.3, 0.014)), seal, Vector3(0, -0.02, -0.004))
		_mesh(holder, "Cap", _box(Vector3(0.22, 0.045, 0.014)), seal, Vector3(0, 0.24, 0))
	return root

# ------------------------------------------------------------------ Nokori

func _build_nokori() -> Node3D:
	var root := _new_root()
	var rim := Color(1.0, 0.55, 0.35)
	var charcoal := _rim(Color(0.14, 0.13, 0.17), rim, 0.45, 0.1, 2.6)
	var deep := _rim(Color(0.07, 0.07, 0.09), rim, 0.5, 0.08, 2.6)
	var ash := _rim(Color(0.36, 0.34, 0.37), Color(1.0, 0.7, 0.5), 0.5, 0.15)
	var bone := _rim(Color(0.72, 0.69, 0.62), Color(1.0, 0.8, 0.6), 0.5, 0.2)
	var crimson := _rim(Color(0.45, 0.04, 0.07), Color(1.0, 0.4, 0.3), 0.6, 0.18)
	var ember := _glow(Color(1.0, 0.45, 0.12))
	var red_eye := _glow(Color(1.0, 0.12, 0.1))

	for side in ["L", "R"]:
		var sx := -0.1 if side == "L" else 0.1
		var leg := _pivot(root, "Leg" + side, Vector3(sx, -0.36, 0.0))
		_mesh(leg, "Thigh", _cyl(0.075, 0.052, 0.48, 10), charcoal, Vector3(0, -0.2, 0))
		_mesh(leg, "Wrap", _cyl(0.058, 0.058, 0.07, 10), ash, Vector3(0, -0.34, 0))
		_mesh(leg, "AnkleEmber", _torus(0.05, 0.068), ember, Vector3(0, -0.4, 0))
		_mesh(leg, "Foot", _box(Vector3(0.1, 0.07, 0.3)), deep, Vector3(0, -0.46, -0.07))

	var breathe := _pivot(root, "Breathe")
	_mesh(breathe, "Hips", _cyl(0.2, 0.17, 0.2, 14), charcoal, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	_mesh(breathe, "Torso", _cyl(0.17, 0.2, 0.6, 18), charcoal, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1, 1, 0.75))
	for i in 3:
		_mesh(breathe, "Wrap%d" % i, _torus(0.175, 0.205), ash, Vector3(0, 0.08 + 0.15 * float(i), 0), Vector3(0, 0, 10.0 * (1.0 if i % 2 == 0 else -1.0)), Vector3(1, 1, 0.78))
	_mesh(breathe, "Belt", _cyl(0.215, 0.215, 0.07, 16), crimson, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	_mesh(breathe, "Shoulders", _box(Vector3(0.5, 0.1, 0.26)), charcoal, Vector3(0, 0.5, 0))
	# Waist rags.
	for i in 3:
		var rag := _pivot(breathe, "SwayRag%d" % i, Vector3(-0.14 + 0.14 * float(i), -0.06, 0.12 + 0.02 * float(i)))
		_mesh(rag, "Rag", _box(Vector3(0.09, 0.5 + 0.12 * float(i % 2), 0.015)), crimson if i != 1 else charcoal, Vector3(0, -0.27, 0))
	# Tattered mantle off the left shoulder, trailing behind.
	_mesh(breathe, "MantleShoulder", _box(Vector3(0.36, 0.1, 0.36)), charcoal, Vector3(-0.22, 0.55, 0.02), Vector3(0, 0, 14))
	_mesh(breathe, "MantleEdge", _box(Vector3(0.38, 0.03, 0.38)), ash, Vector3(-0.23, 0.5, 0.02), Vector3(0, 0, 14))
	var cape := _pivot(breathe, "SwayCape", Vector3(0, 0.5, 0.15))
	_mesh(cape, "CapeTop", _box(Vector3(0.5, 0.34, 0.04)), charcoal, Vector3(0, -0.17, 0.02))
	_mesh(cape, "CapeTrim", _box(Vector3(0.5, 0.035, 0.05)), crimson, Vector3(0, -0.01, 0.02))
	for i in 7:
		var u := float(i) / 6.0 - 0.5
		var strip := _pivot(cape, "SwayStrip%d" % i, Vector3(u * 0.5, -0.34, 0.02 + absf(u) * 0.12), Vector3(0, -u * 50.0, 0))
		var strip_len := 0.35 + 0.42 * float((i * 5) % 7) / 6.0
		_mesh(strip, "Strip", _box(Vector3(0.085, strip_len, 0.03)), charcoal if i % 3 != 1 else ash, Vector3(0, -strip_len * 0.5, 0), Vector3(0, 0, u * 6.0))
		_mesh(strip, "BurntHem", _box(Vector3(0.085, 0.03, 0.034)), ember, Vector3(0, -strip_len, 0))
	# Spiked right pauldron.
	_mesh(breathe, "Pauldron", _box(Vector3(0.24, 0.06, 0.3)), ash, Vector3(0.3, 0.57, 0.0), Vector3(0, 0, -16))
	_mesh(breathe, "PauldronSpike", _cyl(0.0, 0.045, 0.2, 6), bone, Vector3(0.36, 0.67, 0.0), Vector3(0, 0, -22))
	_mesh(breathe, "PauldronSpike2", _cyl(0.0, 0.035, 0.15, 6), bone, Vector3(0.27, 0.66, 0.08), Vector3(14, 0, -10))
	# Left arm (thin, bandaged, ember bracer).
	_mesh(breathe, "UpperArmL", _box(Vector3(0.1, 0.34, 0.1)), charcoal, Vector3(-0.32, 0.33, -0.02), Vector3(0, 0, 10))
	_mesh(breathe, "ForearmL", _box(Vector3(0.09, 0.3, 0.09)), ash, Vector3(-0.38, 0.12, -0.12), Vector3(-22, 0, 8))
	_mesh(breathe, "BracerEmber", _torus(0.04, 0.062), ember, Vector3(-0.385, 0.18, -0.1), Vector3(-22, 0, 8))
	_mesh(breathe, "HandL", _box(Vector3(0.09, 0.09, 0.09)), deep, Vector3(-0.41, -0.02, -0.2))
	# Hood, mask, horn.
	_mesh(breathe, "Neck", _cyl(0.06, 0.07, 0.12, 10), deep, Vector3(0, 0.6, 0))
	_mesh(breathe, "Hood", _sphere(0.165, 18), charcoal, Vector3(0, 0.71, 0.02), Vector3.ZERO, Vector3(0.95, 1.05, 1.0))
	_mesh(breathe, "HoodPeak", _cyl(0.0, 0.13, 0.3, 12), charcoal, Vector3(0, 0.92, 0.08), Vector3(24, 0, 0))
	_mesh(breathe, "HoodRim", _torus(0.12, 0.15), deep, Vector3(0, 0.68, -0.09), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.1))
	_mesh(breathe, "Mask", _sphere(0.115, 16), bone, Vector3(0, 0.695, -0.095), Vector3.ZERO, Vector3(0.95, 1.15, 0.55))
	_mesh(breathe, "MaskCrack", _box(Vector3(0.014, 0.12, 0.01)), deep, Vector3(0.025, 0.72, -0.15), Vector3(0, 0, 12))
	_mesh(breathe, "EyeL", _box(Vector3(0.06, 0.016, 0.012)), red_eye, Vector3(-0.04, 0.715, -0.15), Vector3(0, 0, -22))
	_mesh(breathe, "EyeR", _box(Vector3(0.06, 0.016, 0.012)), red_eye, Vector3(0.04, 0.715, -0.15), Vector3(0, 0, 22))
	_mesh(breathe, "Mouth", _box(Vector3(0.05, 0.012, 0.01)), deep, Vector3(0, 0.645, -0.148))
	_mesh(breathe, "Horn", _cyl(0.0, 0.032, 0.17, 8), bone, Vector3(0.075, 0.83, -0.1), Vector3(-30, 0, -22))
	# Long ragged scarf streaming behind.
	for i in 2:
		var scarf := _pivot(breathe, "SwayScarf%d" % i, Vector3(0.03 * (1.0 if i == 0 else -1.0), 0.56, 0.08))
		_mesh(scarf, "Scarf", _box(Vector3(0.1 - 0.02 * float(i), 0.025, 0.85 - 0.25 * float(i))), ash, Vector3(0, 0, 0.42 - 0.12 * float(i)))
		_mesh(scarf, "ScarfTip", _box(Vector3(0.07, 0.026, 0.1)), ember, Vector3(0, 0, 0.88 - 0.25 * float(i)))
	# Drifting embers.
	var orbit := _pivot(root, "OrbitEmbers", Vector3(0, -0.2, 0))
	for i in 5:
		var a := TAU * float(i) / 5.0
		var ember_holder := _pivot(orbit, "BobEmber%d" % i, Vector3(cos(a) * 0.55, 0.12 + 0.3 * float(i % 3), sin(a) * 0.55))
		_mesh(ember_holder, "Ember", _sphere(0.03 + 0.008 * float(i % 2), 6), ember)
	return root
