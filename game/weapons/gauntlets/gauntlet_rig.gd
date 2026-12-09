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

func _ready() -> void:
	_glows = RigGlow.collect(self)
	for node in find_children("*Halo", "MeshInstance3D", true, false):
		var halo := node as MeshInstance3D
		_halos.append(halo)
		if halo.name == &"Halo":
			_sparks.append(_make_sparks(halo))

func on_equipped(_player: Node) -> void:
	visible = true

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
