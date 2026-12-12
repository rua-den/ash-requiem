class_name GauntletRig
extends WeaponRig
## Radiant Fists rig (used for the right-hand fist under Sword and for the offhand fist + greaves
## under OffhandMount). Glow swells while a heavy is charging and flares on hit / issen.

const FLARE_DECAY := 5.0

var _glows: Array = []
var _charge := 0.0
var _flare := 0.0
var _time := 0.0
var _level := 0
var _halos: Array[MeshInstance3D] = []
var _sparks: Array[CPUParticles3D] = []

## Per charge level: halo tint, halo scale, extra energy. Level 0 warm gold, 1 ember orange, 2 white-hot.
const LEVEL_TINT := [Color(1.0, 0.85, 0.45), Color(1.0, 0.58, 0.18), Color(1.0, 0.97, 0.86)]
const LEVEL_SCALE := [1.0, 1.35, 1.8]
const LEVEL_ENERGY := [0.0, 0.25, 0.7]

## Armored fist built around the hand bone: no CC0 gauntlet exists in the approved packs, so it is composed
## from primitives (flared vambrace, rounded back-of-hand shell, knuckle plate, ember studs) in the same
## dark-steel shader as the CC0 blades. Greaves keep their nodes (the clips drive them) and get the same steel.
const FIST_SPEC := {
	"steel": Color(0.3, 0.32, 0.4),
	"edge_dark": 0.6,
	"metallic": 0.35,
	"rim": Color(1.0, 0.55, 0.18),
	"accent": Color(0.42, 0.22, 0.08),
	"wood": Color(0.1, 0.06, 0.05),
}
const HAND_PARTS := ["Vambrace", "VambraceTrim", "Cuff", "Fist", "Knuckles", "Spike0", "Spike1", "Spike2", "WingL", "WingR"]
const STEEL_PARTS := ["Shin", "Knee", "Boot"]
const TRIM_PARTS := ["ShinTrim", "ToeSpike"]
const HALO_RADIUS := 0.12
const GREAVE_GLOW_SCALE := 0.55
const FIST_CENTER := Vector3(0.26, 0.0, 0.0)
const FIST_SCALE := 1.4

func _ready() -> void:
	_restyle()
	_glows = RigGlow.collect(self)
	for node in find_children("*Halo", "MeshInstance3D", true, false):
		var halo := node as MeshInstance3D
		_halos.append(halo)
		if halo.name == &"Halo":
			_sparks.append(_make_sparks(halo))

func on_equipped(_player: Node) -> void:
	visible = true

func _restyle() -> void:
	var steel := AshWeaponModel.make_material(&"steel", FIST_SPEC, 0.0, 1.0)
	var trim := AshWeaponModel.make_material(&"accent", FIST_SPEC, 0.0, 1.0)
	var studs := AshWeaponModel.make_material(&"gem", FIST_SPEC, 0.0, 1.0)
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var part := String(mesh_node.name)
		if STEEL_PARTS.has(part):
			mesh_node.material_override = steel
		elif TRIM_PARTS.has(part):
			mesh_node.material_override = trim
	for glow in find_children("FootGlow", "MeshInstance3D", true, false):
		(glow as Node3D).scale = Vector3.ONE * GREAVE_GLOW_SCALE
	for glow in find_children("GreaveHalo", "MeshInstance3D", true, false):
		var shell := (glow as MeshInstance3D).mesh as SphereMesh
		if shell != null:
			shell.radius *= GREAVE_GLOW_SCALE
			shell.height *= GREAVE_GLOW_SCALE
	for host in find_children("Halo", "MeshInstance3D", true, false):
		var halo := host as MeshInstance3D
		var sphere := SphereMesh.new()
		sphere.radius = HALO_RADIUS
		sphere.height = HALO_RADIUS * 2.0
		sphere.radial_segments = 12
		sphere.rings = 6
		halo.mesh = sphere
		halo.position = FIST_CENTER
		var fist := Node3D.new()
		fist.name = "FistModel"
		fist.scale = Vector3.ONE * FIST_SCALE
		fist.position = Vector3(0.06, 0.0, 0.0)
		halo.get_parent().add_child(fist)
		for old in HAND_PARTS:
			var gone := halo.get_parent().get_node_or_null(old)
			if gone != null:
				halo.get_parent().remove_child(gone)
				gone.queue_free()
		_build_fist(fist, steel, trim, studs)

func _build_fist(root: Node3D, steel: Material, trim: Material, _studs: Material) -> void:
	# A clenched glove: a vambrace that tapers to the wrist, a flat back-of-hand shell and a row of four rounded
	# knuckles, so it reads as a fist and not as a lantern on a stick (metres before FIST_SCALE).
	_add(root, "Vambrace", _cylinder(0.056, 0.045, 0.17, 12), Vector3(-0.085, 0.0, 0.0), Vector3(0, 0, PI * 0.5), steel)
	_add(root, "Cuff", _cylinder(0.062, 0.062, 0.03, 12), Vector3(0.012, 0.0, 0.0), Vector3(0, 0, PI * 0.5), trim)
	var shell := SphereMesh.new()
	shell.radius = 0.058
	shell.height = 0.116
	shell.radial_segments = 12
	shell.rings = 6
	_add(root, "Shell", shell, Vector3(0.075, 0.0, 0.0), Vector3.ZERO, steel, Vector3(1.25, 0.8, 1.0))
	var knuckle := SphereMesh.new()
	knuckle.radius = 0.021
	knuckle.height = 0.042
	knuckle.radial_segments = 8
	knuckle.rings = 4
	for i in 4:
		var z := (float(i) - 1.5) * 0.034
		_add(root, "Knuckle%d" % i, knuckle, Vector3(0.145, 0.012, z), Vector3.ZERO, trim, Vector3(1.1, 1.0, 1.0))
	_add(root, "KnucklePlate", _cylinder(0.026, 0.026, 0.13, 8), Vector3(0.132, -0.006, 0.0), Vector3(PI * 0.5, 0, 0), steel)

func _cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	c.rings = 1
	return c

func _add(parent: Node3D, node_name: String, mesh: Mesh, pos: Vector3, rot: Vector3, material: Material, scl := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.material_override = material
	parent.add_child(mi)

## Gold-white motes that only emit at max charge.
func _make_sparks(halo: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "ChargeSparks"
	p.emitting = false
	p.amount = 18
	p.lifetime = 0.55
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := SphereMesh.new()
	quad.radius = 0.03
	quad.height = 0.06
	quad.radial_segments = 6
	quad.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.85, 0.5)
	quad.material = m
	p.mesh = quad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28
	p.direction = Vector3.UP
	p.spread = 70.0
	p.gravity = Vector3(0, 1.8, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 0.5, 0.1, 0))
	p.color_ramp = ramp
	halo.add_child(p)
	return p

func on_unequipped() -> void:
	_level = 0
	_apply_level(0.0)
	_charge = 0.0
	_flare = 0.0
	RigGlow.set_mult(_glows, 1.0)

func on_charge(level: int, ratio: float) -> void:
	_level = clampi(level, 0, 2)
	_charge = 0.0 if ratio <= 0.0 else clampf(ratio, 0.0, 1.0) * 0.5 + LEVEL_ENERGY[_level]

func _apply_level(ratio: float) -> void:
	var tint: Color = LEVEL_TINT[_level]
	var scl: float = LEVEL_SCALE[_level] * (1.0 + ratio * 0.08)
	for halo in _halos:
		halo.scale = Vector3.ONE * (scl if halo.name == &"Halo" else lerpf(1.0, scl, 0.5))
		if halo.name == &"Halo":
			# The fist halo is a ball of light: only while charging or flaring, never at rest (it read as a lantern).
			halo.visible = _charge > 0.05 or _flare > 0.15 or _level > 0
		var mat := halo.material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("color", tint)
	for p in _sparks:
		p.emitting = _level >= 2

func on_action(action_id: StringName, phase: String, _elapsed: float) -> void:
	if phase == "active":
		_flare = maxf(_flare, 0.6)
	if String(action_id).begins_with("gauntlets_heavy") and phase != "neutral":
		_flare = maxf(_flare, 0.4)
	if phase == "neutral" or action_id == &"":
		_charge = 0.0
		if _level != 0:
			_level = 0
			_apply_level(0.0)

func on_hit(_event: Dictionary) -> void:
	_flare = 1.4

func on_issen(_kind: String) -> void:
	_flare = 2.5

func _process(delta: float) -> void:
	_time += delta
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	_apply_level(_charge)
	RigGlow.set_mult(_glows, 1.0 + _charge + _flare + 0.08 * sin(_time * 5.0))
