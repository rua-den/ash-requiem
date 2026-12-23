class_name AshGardenKagariPresence
extends Node3D
## What the fight shows around demon Kagari: the warning ring of a gate, her spoken lines as subtitles, and the water
## and petals that fall when she is subdued. Presentation only; it reads nothing and writes no combat state. Times count
## delta x 60, so pause and slow motion hold them.

const PETAL := Color(0.9, 0.55, 0.64)
const DROP := Color(0.62, 0.78, 0.84, 0.75)
const SPEAKER := "KAGARI"

var _ring: Node3D
var _ring_mats: Array[StandardMaterial3D] = []
var _ring_alphas: Array[float] = []
var _dashes: Node3D
var _ring_ticks := 0.0
var _layer: CanvasLayer
var _label: Label
var _line_left := 0.0
var _falls: Array[CPUParticles3D] = []

func build_ring(radius: float) -> void:
	var bright := AshGardenShape.LOOK.rim_bright
	_ring = Node3D.new()
	_ring.name = "GateRing"
	add_child(_ring)
	_ring_part(_ring, AshGardenShape.band_mesh(radius - 0.14, radius, 0.0, 360.0), Color(bright, 0.95), 0.05)
	_ring_part(_ring, AshGardenShape.band_mesh(radius - 0.24, radius - 0.14, 0.0, 360.0), Color(0.45, 0.62, 1.0, 0.85), 0.05)
	_dashes = Node3D.new()
	_ring.add_child(_dashes)
	for i in 10:
		_ring_part(_dashes, AshGardenShape.band_mesh(radius + 0.18, radius + 0.42, i * 36.0, i * 36.0 + 18.0), Color(bright, 0.8), 0.055)
	var wall := CylinderMesh.new()
	wall.top_radius = radius
	wall.bottom_radius = radius
	wall.height = 1.1
	wall.radial_segments = 40
	wall.rings = 1
	wall.cap_top = false
	wall.cap_bottom = false
	_ring_part(_ring, wall, Color(0.7, 0.82, 1.0, 0.17), 0.55)
	_ring.visible = false

func _ring_part(parent: Node3D, mesh: Mesh, color: Color, height: float) -> void:
	var mat := AshGardenShape.material(color, 5)
	_ring_mats.append(mat)
	_ring_alphas.append(color.a)
	parent.add_child(AshGardenShape.instance(mesh, mat, height))

func show_ring(on: bool) -> void:
	_ring_ticks = 0.0
	_ring.visible = on

func ring_visible() -> bool:
	return _ring != null and _ring.visible

## Shows `text` for `ticks`, replacing any line still up.
func say(text: String, ticks: float) -> void:
	if _layer == null:
		_build_label()
	_label.text = "%s: \"%s\"" % [SPEAKER, text]
	_line_left = ticks
	_layer.visible = true

## The line on screen, "" if none.
func line() -> String:
	return _label.text if _layer != null and _layer.visible else ""

func _build_label() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "Lines"
	_layer.layer = 6
	add_child(_layer)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.anchor_top = 0.7
	_label.anchor_bottom = 0.84
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override("font", AshUiTheme.serif())
	_label.add_theme_font_size_override("font_size", 34)
	_label.add_theme_color_override("font_color", AshUiTheme.INK)
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03, 0.95))
	_label.add_theme_constant_override("outline_size", 10)
	_layer.add_child(_label)

## Water and petals fall over the floor around her; none is left lying on it.
func fall(height: float, spread: float) -> void:
	_falls.append(_emitter("Petals", _petal_mesh(0.3, 0.17), PETAL, 120, height, spread, 1.6))
	var drop := BoxMesh.new()
	drop.size = Vector3(0.028, 0.3, 0.028)
	_falls.append(_emitter("Water", drop, DROP, 140, height, spread, 6.0))

## A flat pointed oval, so a falling petal does not read as a scrap of paper.
func _petal_mesh(length: float, width: float) -> ArrayMesh:
	var outline: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.18, 0.42), Vector2(-0.22, 0.5), Vector2(-0.5, 0.16),
		Vector2(-0.34, 0.0), Vector2(-0.5, -0.16), Vector2(-0.22, -0.5), Vector2(0.18, -0.42)]
	var faces := PackedVector3Array()
	for i in outline.size():
		for corner: Vector2 in [Vector2.ZERO, outline[i], outline[(i + 1) % outline.size()]]:
			faces.append(Vector3(corner.x * length, 0.0, corner.y * width))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _emitter(node_name: String, mesh: Mesh, color: Color, amount: int, height: float, spread: float, speed: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.name = node_name
	var mat := AshGardenShape.material(color, 6)
	mat.vertex_color_use_as_albedo = false
	particles.mesh = mesh
	particles.material_override = mat
	particles.amount = amount
	particles.lifetime = height / speed
	particles.one_shot = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(spread, 0.3, spread)
	particles.direction = Vector3.DOWN
	particles.spread = 6.0
	particles.gravity = Vector3.ZERO
	particles.initial_velocity_min = speed * 0.85
	particles.initial_velocity_max = speed
	particles.angle_min = 0.0
	particles.angle_max = 360.0
	particles.particle_flag_rotate_y = true
	particles.position.y = height
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles

func clear() -> void:
	show_ring(false)
	_line_left = 0.0
	if _layer != null:
		_layer.visible = false
	for particles in _falls:
		particles.queue_free()
	_falls.clear()

func _physics_process(delta: float) -> void:
	var ticks := AshGardenClock.ticks(delta)
	if _line_left > 0.0:
		_line_left -= ticks
		if _line_left <= 0.0:
			_layer.visible = false
	if ring_visible():
		_ring_ticks += ticks
		_dashes.rotation.y = _ring_ticks * 0.03
		var beat := 0.72 + 0.28 * sin(_ring_ticks * 0.3)
		for i in _ring_mats.size():
			_ring_mats[i].albedo_color.a = _ring_alphas[i] * beat
