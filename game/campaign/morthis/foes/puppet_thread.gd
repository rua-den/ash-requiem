extends Node3D
## The string of one body, drawn from simulation state: taut and fading upward while it stands, sagging with a knot that
## blinks before it rises, snapping in two when it ends (and the weapon drops). Camera-facing ribbons with a dark edge, so
## the thread reads on pale stone and in the dark alike. Presentation only.

const CORE := Color(1.0, 0.96, 0.84)
const EDGE := Color(0.05, 0.03, 0.08)
## Plate 0730's string: red and gold, running to a knot no blade reaches.
const FIXED_CORE := Color(1.0, 0.45, 0.2)
const KNOT := Color(1.0, 0.86, 0.35)
const SHOULDER := 1.85
const RISE := 3.2
const SNAP_SECONDS := 0.4
const BOSS_SNAP_SECONDS := 0.2
const DROP_SECONDS := 2.2

var strings: RefCounted
var _mesh := ImmediateMesh.new()
var _instance := MeshInstance3D.new()
var _snap := -1.0
var _snap_from := Vector3.ZERO
var _snap_to := Vector3.ZERO

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_fog = true
	mat.render_priority = 5
	_instance.mesh = _mesh
	_instance.material_override = mat
	_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_instance)

## Where the string leaves the body: the shoulders, or the fallen body's chest.
func body_point() -> Vector3:
	var body: Node3D = strings.body
	return body.global_position + Vector3(0.0, 0.35 if strings.slack else SHOULDER, 0.0)

func top_point() -> Vector3:
	if strings.anchor.is_valid():
		var at: Vector3 = strings.anchor.call()
		if at.is_finite():
			return at
	return strings.body.global_position + Vector3(0.0, SHOULDER + RISE, 0.0)

## A slack string hangs from its source down past the body in a loose belly.
func sag_point(t: float) -> Vector3:
	var from := body_point()
	var to := top_point()
	var out := from.lerp(to, t)
	var belly := sin(t * PI)
	out.y -= belly * 1.1
	out.x += belly * 0.55
	return out

func snap(was_slack: bool) -> void:
	var body: Node3D = strings.body
	_snap = 0.0
	_snap_from = body_point()
	_snap_to = top_point()
	if was_slack and body.has_meta(&"morthis_summon"):
		_snap_from = body.global_position + Vector3.UP * 0.35
	if body.get_parent() == null:
		return
	# Morthis' strings already split and recoil. Give that motion the cut beat.
	if not body.has_meta(&"morthis_summon"):
		AshHitSpark.spawn(body.get_parent(), _snap_from + Vector3(0, 0.25, 0), Vector3.UP, KNOT, 18, 5.0, 0.1)
		var fx := AshCombatFx.find(self)
		if fx != null:
			fx.string_snap(_snap_from.lerp(_snap_to, 0.25), _snap_to)
	_drop_weapon(body)

func reset() -> void:
	_snap = -1.0
	_mesh.clear_surfaces()

## A plain blade (or shaft) that tumbles to the floor and fades.
func _drop_weapon(body: Node3D) -> void:
	var drop := Node3D.new()
	drop.name = "DroppedWeapon"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.64, 0.7)
	mat.metallic = 0.6
	mat.roughness = 0.35
	var long: bool = body is AshLancer
	var sizes := [Vector3(0.09, 0.04, 1.9 if long else 0.95), Vector3(0.34, 0.05, 0.07)]
	for i in sizes.size():
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = sizes[i]
		mesh.mesh = box
		mesh.material_override = mat
		mesh.position.z = 0.0 if i == 0 else sizes[0].z * 0.3
		drop.add_child(mesh)
	body.get_parent().add_child(drop)
	var floor_y := float(body.get_meta(&"veyr_ground", 0.0))
	drop.global_position = body.global_position + Vector3(0.35, 1.1, 0.2)
	drop.rotation = Vector3(-1.2, float(body.get("stable_id")) * 1.7, 0.4)
	var fall := drop.create_tween()
	fall.tween_property(drop, "global_position:y", floor_y + 0.05, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.parallel().tween_property(drop, "rotation", Vector3(0.0, drop.rotation.y + 1.1, 0.0), 0.35)
	fall.tween_interval(DROP_SECONDS)
	fall.tween_callback(drop.queue_free)

func _process(delta: float) -> void:
	_mesh.clear_surfaces()
	var body: Node3D = strings.body
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or not body.visible:
		return
	var eye := camera.global_position
	if _snap >= 0.0:
		if _snap < 1.0:
			_snap = minf(_snap + delta / (BOSS_SNAP_SECONDS if body.has_meta(&"morthis_summon") else SNAP_SECONDS), 1.0)
			if _snap < 1.0:
				_draw_snap(eye)
		return
	if body.state == AshGrunt.State.DEAD:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var core := FIXED_CORE if strings.uncuttable else CORE
	var held: bool = strings.anchor.is_valid()
	if strings.slack:
		var previous := sag_point(0.0)
		for i in range(1, 11):
			var t := i / 10.0
			var next := sag_point(t)
			var alpha := 0.85 if held else 0.85 * (1.0 - t * 0.8)
			_ribbon(eye, previous, next, 0.028, Color(core, alpha * 0.75))
			previous = next
		var big: bool = strings.slack_left <= strings.TUNING.knot_blink_ticks
		if not big or fmod(strings.slack_left, 12.0) >= 6.0:
			_knot(eye, sag_point(0.14) + Vector3(0, 0.55, 0), 0.26 if big else 0.15)
	else:
		var from := body_point()
		var to := top_point()
		var taut: bool = strings.flung
		var steps := 5
		var previous := from
		for i in range(1, steps + 1):
			var t := i / float(steps)
			var next := from.lerp(to, t)
			# Held strings stay bright to their source; a free one fades out into the air.
			var alpha := (1.0 - 0.45 * sin(t * PI)) if held else 1.0 - t * t
			_ribbon(eye, previous, next, 0.06 if taut else 0.033, Color(Color(1.0, 0.3, 0.25) if taut else core, alpha))
			previous = next
		# the tie at the shoulders
		_knot(eye, from, 0.09)
	_mesh.surface_end()

func _draw_snap(eye: Vector3) -> void:
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var fade := 1.0 - _snap
	var cut := _snap_from.lerp(_snap_to, 0.25)
	# The top half whips back up and the stub falls, both lashing as they go.
	var whip := 0.55 * fade + 0.1
	_lash(eye, cut.lerp(_snap_to, _snap), _snap_to, whip, _snap * 19.0, Color(CORE, fade))
	_lash(eye, cut + Vector3(_snap * 0.6, -_snap * 2.0, 0), _snap_from + Vector3(0, -_snap * 1.4, 0), whip, -_snap * 23.0, Color(CORE, fade))
	_mesh.surface_end()

## A loose end: a wave that is widest at the free point `a` and dies toward `b`.
func _lash(eye: Vector3, a: Vector3, b: Vector3, swing: float, phase: float, color: Color) -> void:
	var side := (b - a).cross(eye - a).normalized()
	var previous := a + side * sin(phase) * swing
	for i in range(1, 9):
		var t := i / 8.0
		var next := a.lerp(b, t) + side * sin(phase - t * 9.0) * swing * (1.0 - t)
		_ribbon(eye, previous, next, 0.045, color)
		previous = next

## One segment: a dark ribbon under a bright core.
func _ribbon(eye: Vector3, a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var toward := (eye - a).normalized()
	var side := (b - a).cross(toward).normalized()
	_quad(a, b, side * width * 2.1, Color(EDGE, color.a * 0.65))
	_quad(a + toward * 0.02, b + toward * 0.02, side * width, color)

func _quad(a: Vector3, b: Vector3, side: Vector3, color: Color) -> void:
	_mesh.surface_set_color(color)
	for v: Vector3 in [a + side, b + side, b - side, a + side, b - side, a - side]:
		_mesh.surface_add_vertex(v)

## A diamond facing the camera, dark rim first.
func _knot(eye: Vector3, at: Vector3, size: float) -> void:
	var toward := (eye - at).normalized()
	var right := Vector3.UP.cross(toward).normalized()
	var up := toward.cross(right).normalized()
	for layer: Array in [[size * 1.45, EDGE, 0.03], [size, KNOT, 0.06]]:
		var s: float = layer[0]
		var centre := at + toward * float(layer[2])
		_mesh.surface_set_color(layer[1])
		for v: Vector3 in [centre + up * s, centre + right * s, centre - up * s, centre + up * s, centre - up * s, centre - right * s]:
			_mesh.surface_add_vertex(v)
