class_name AshGardenKagariPresence
extends Node3D
## What the fight shows around demon Kagari: the warning ring of a gate, her spoken lines as subtitles, the dust of a
## hop, the teeth and filling core of the point-blank burst, the arrowheads of a returning sweep, and the water and petals that fall when she is subdued. Presentation only; it reads nothing and writes no combat state. Times count
## delta x 60, so pause and slow motion hold them.

const PETAL := Color(0.9, 0.55, 0.64)
const DROP := Color(0.62, 0.78, 0.84, 0.75)
const SPEAKER := "KAGARI"
## The subtitle's two bands, as shares of the screen height: the usual one, and the one right under the Campaign
## flash for when she stands where the usual one would lie over her.
const LINE_TOP := 0.77
const LINE_BOTTOM := 0.84
const UPPER_TOP := 0.125
const UPPER_BOTTOM := 0.19
## Her on screen, in metres from the floor under her: a metre under her feet (her shadow and a little air) to the top of her health bar.
const BODY_LOW_M := -1.0
const BODY_HIGH_M := 2.3
const DUST := Color(0.74, 0.62, 0.52, 0.6)
const DUST_TICKS := 18.0
const RETURN_MARK := &"ReturnMark"
const BURST_CORE := &"BurstCore"
const BURST_TEETH := 12

var _ring: Node3D
var _ring_mats: Array[StandardMaterial3D] = []
var _ring_alphas: Array[float] = []
var _dashes: Node3D
var _ring_ticks := 0.0
var _layer: CanvasLayer
var _label: Label
var _line_left := 0.0
var _falls: Array[CPUParticles3D] = []
## {node, material, left} of each dust ring still spreading.
var _puffs: Array[Dictionary] = []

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

## A faint, small ring of floor dust where she takes off or comes down; small and dull so it is not read as a marker.
func dust(parent: Node, at: Vector3) -> void:
	var mat := AshGardenShape.material(DUST, 5)
	var ring := AshGardenShape.instance(AshGardenShape.band_mesh(0.2, 0.42, 0.0, 360.0), mat)
	ring.name = "HopDust"
	parent.add_child(ring)
	ring.global_position = at + Vector3.UP * 0.05
	ring.reset_physics_interpolation()
	_puffs.append({"node": ring, "material": mat, "left": DUST_TICKS})

## The burst's own look inside its disc, so it reads as neither sweep nor zone: teeth pointing out from the rim, and a
## core that fills to the rim as the warning runs out. Both go with the disc.
func mark_burst(disc: AshGardenLowArc, def: AshGardenLowArcDef) -> void:
	var red := AshGardenShape.LOOK.damage
	var radius := def.outer_radius_m
	var core := AshGardenShape.instance(AshGardenShape.band_mesh(0.0, radius, -180.0, 180.0), AshGardenShape.material(Color(red, 0.45), 3), 0.04)
	core.name = BURST_CORE
	core.scale = Vector3(0.001, 1.0, 0.001)
	disc.add_child(core)
	var faces := PackedVector3Array()
	for i in BURST_TEETH:
		var a := TAU * i / BURST_TEETH
		var half := TAU / BURST_TEETH * 0.36
		for spot: Vector2 in [Vector2(a - half, radius * 0.7), Vector2(a + half, radius * 0.7), Vector2(a, radius - 0.05)]:
			faces.append(Vector3(sin(spot.x), 0.0, -cos(spot.x)) * spot.y)
	var teeth := AshGardenShape.instance(_flat_mesh(faces), AshGardenShape.material(Color(red, 0.95), 4), 0.05)
	disc.add_child(teeth)

func fill_burst(disc: AshGardenLowArc, share: float) -> void:
	var core := disc.get_node_or_null(NodePath(BURST_CORE)) as Node3D
	if core != null:
		var size := clampf(share, 0.001, 1.0)
		core.scale = Vector3(size, 1.0, size)

static func _flat_mesh(faces: PackedVector3Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## Arrowheads on the returning sweep, pointing the way it will travel (from Kagari's left to her right). Drawn inside the
## fan, so they say nothing about where it hits; they go with the arc.
func mark_return(arc: AshGardenLowArc, def: AshGardenLowArcDef) -> void:
	var mark := Node3D.new()
	mark.name = RETURN_MARK
	var mat := AshGardenShape.material(AshGardenShape.LOOK.rim_bright, 6)
	var radius := def.outer_radius_m - 0.75
	var faces := PackedVector3Array()
	for degrees: float in [-42.0, -14.0, 14.0, 42.0]:
		var a := deg_to_rad(degrees)
		var out := Vector3(sin(a), 0.0, -cos(a))
		var along := Vector3(cos(a), 0.0, sin(a))
		var centre := out * radius
		var tip := centre + along * 0.42
		for wing: float in [1.0, -1.0]:
			var end := centre - along * 0.18 + out * 0.45 * wing
			var thick := along * -0.24
			faces.append_array(PackedVector3Array([tip, end, end + thick, tip, end + thick, tip + thick]))
	mark.add_child(AshGardenShape.instance(_flat_mesh(faces), mat, 0.06))
	arc.add_child(mark)

func clear_return_mark(arc: AshGardenLowArc) -> void:
	var mark := arc.get_node_or_null(NodePath(RETURN_MARK)) as Node3D
	if mark != null:
		mark.hide()

## Shows `text` for `ticks`, replacing any line still up.
func say(text: String, ticks: float) -> void:
	if _layer == null:
		_build_label()
	_label.text = "%s: \"%s\"" % [SPEAKER, text]
	_line_left = ticks
	_layer.visible = true
	_place_line()  # once per line: it never hops while it is read

## Takes the upper band when she and her bar reach into the lower one as the line starts.
func _place_line() -> void:
	var upper := false
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var height := get_viewport().get_visible_rect().size.y
		upper = camera.unproject_position(global_position + Vector3.UP * BODY_LOW_M).y > LINE_TOP * height \
			and camera.unproject_position(global_position + Vector3.UP * BODY_HIGH_M).y < LINE_BOTTOM * height
	# The bottom first, pushing the top along: an anchor cannot pass the opposite one.
	_label.set_anchor(SIDE_BOTTOM, UPPER_BOTTOM if upper else LINE_BOTTOM, true, true)
	_label.set_anchor(SIDE_TOP, UPPER_TOP if upper else LINE_TOP, true)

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
	# A subtitle: below Kane (always mid-screen), the still zone around Kane and the absorb prompt, above the
	# controls hint. Higher up it lay over her and her health bar; _place_line() moves it when she is down there.
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override("font", AshUiTheme.serif())
	_label.add_theme_font_size_override("font_size", 28)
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
	return _flat_mesh(faces)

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
	for puff in _puffs:
		_drop(puff)
	_puffs.clear()

func _drop(puff: Dictionary) -> void:
	if is_instance_valid(puff.node):
		(puff.node as Node).queue_free()

## The puffs are the room's children (she moves on), so they leave with her.
func _exit_tree() -> void:
	for puff in _puffs:
		_drop(puff)
	_puffs.clear()

func _physics_process(delta: float) -> void:
	var ticks := AshGardenClock.ticks(delta)
	for puff in _puffs.duplicate():
		puff.left -= ticks
		var share := 1.0 - clampf(float(puff.left) / DUST_TICKS, 0.0, 1.0)
		if puff.left <= 0.0 or not is_instance_valid(puff.node):
			_drop(puff)
			_puffs.erase(puff)
			continue
		(puff.node as Node3D).scale = Vector3(1.0 + share * 1.6, 1.0, 1.0 + share * 1.6)
		(puff.material as StandardMaterial3D).albedo_color.a = DUST.a * (1.0 - share)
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
