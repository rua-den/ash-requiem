class_name AshUltimateFx
extends Node3D
## Presentation of the Ultimate, a child of the player: the reach drawn on the floor and embers drawn into the
## blade during the windup, then one ring, flash and burst on the strike. It reads the runner and never writes
## combat state. The power shows on the weapon and around it; the body does not change.

const ACTION_ID := &"ultimate_heavy_spin"
const EMBER := Color(1.0, 0.45, 0.14)
const CRIMSON := Color(0.86, 0.09, 0.1)
const BURST_SECONDS := 0.45

var _player: Node
var _reach: MeshInstance3D
var _ring: MeshInstance3D
var _floor: MeshInstance3D
var _gather: CPUParticles3D
var _light: OmniLight3D
var _burst_left := 0.0
var _instance := 0
var _struck := false
var _radius := 4.0

func _ready() -> void:
	_player = get_parent()
	top_level = true
	_radius = AshDemonTuning.shared().radius_m
	_reach = _mesh(_torus(_radius - 0.07, _radius))
	_ring = _mesh(_torus(0.82, 1.0))
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	disc.radial_segments = 48
	disc.rings = 1
	_floor = _mesh(disc)
	_gather = _embers()
	add_child(_gather)
	_light = OmniLight3D.new()
	_light.light_color = EMBER
	_light.omni_range = 7.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)

func _torus(inner: float, outer: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 64
	torus.ring_segments = 4
	return torus

func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node

## Embers that start on a shell around the blade and fall into it.
func _embers() -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.amount = 60
	particles.lifetime = 0.3
	particles.local_coords = true
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	particles.emission_sphere_radius = 1.2
	particles.gravity = Vector3.ZERO
	particles.radial_accel_min = -30.0
	particles.radial_accel_max = -22.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	quad.material = material
	particles.mesh = quad
	var ramp := Gradient.new()
	ramp.set_color(0, Color(EMBER, 0.3))
	ramp.set_color(1, Color(1.0, 0.86, 0.5, 1.0))
	particles.color_ramp = ramp
	return particles

func _paint(node: MeshInstance3D, color: Color, alpha: float) -> void:
	(node.material_override as StandardMaterial3D).albedo_color = Color(color, alpha * minf(GameSettings.effects_scale(), 1.0))

func _process(delta: float) -> void:
	var motor := _player.get_node_or_null("Motor") as Node3D
	if motor == null:
		return
	var runner: ActionRunner = _player.get("action_runner")
	var running := runner != null and runner.current_action_id == ACTION_ID and not bool(_player.call("is_dead"))
	var feet := motor.global_position + Vector3(0.0, -0.84, 0.0)
	if running:
		var tuning := AshDemonTuning.shared()
		if runner.instance_id != _instance:
			_instance = runner.instance_id
			_struck = false
			_cue(&"issen_draw")
		var windup := clampf(float(runner.elapsed_ticks) / maxf(tuning.startup_ticks, 1.0), 0.0, 1.0)
		_reach.visible = not _struck
		_reach.global_position = feet
		_paint(_reach, EMBER, 0.25 + 0.6 * windup)
		var blade := _blade(motor)
		_gather.global_position = blade
		_gather.emitting = not _struck
		_light.visible = true
		_light.global_position = blade
		if not _struck:
			_light.light_energy = 3.0 * windup
			if runner.elapsed_ticks >= tuning.startup_ticks:
				_strike(motor)
	else:
		_reach.visible = false
		_gather.emitting = false
		_instance = 0
	if _burst_left > 0.0:
		_burst_left = maxf(_burst_left - delta, 0.0)
		var t := 1.0 - _burst_left / BURST_SECONDS
		var grow := 1.0 - pow(1.0 - minf(t * 2.5, 1.0), 3.0) # reaches the hit radius almost at once, then fades
		var size := lerpf(0.6, _radius, grow)
		_ring.scale = Vector3(size, 1.0 + 3.0 * (1.0 - t), size)
		_floor.scale = Vector3(size, 1.0, size)
		_paint(_ring, Color(1.0, 0.78, 0.4).lerp(CRIMSON, t), 1.0 - t * t)
		_paint(_floor, CRIMSON, 0.45 * (1.0 - t))
		_light.visible = true
		_light.light_energy = 6.0 * (1.0 - t)
		_ring.visible = _burst_left > 0.0
		_floor.visible = _burst_left > 0.0
	elif not running:
		_light.visible = false

## The equipped weapon when its rig can be found, else chest height in front.
func _blade(motor: Node3D) -> Vector3:
	var sword := _player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	return sword.global_position if sword != null else motor.global_position

func _strike(motor: Node3D) -> void:
	_struck = true
	_burst_left = BURST_SECONDS
	var feet := motor.global_position + Vector3(0.0, -0.82, 0.0)
	_ring.global_position = feet + Vector3(0.0, 0.06, 0.0)
	_floor.global_position = feet
	_light.global_position = motor.global_position + Vector3(0.0, 0.8, 0.0)
	AshCombatCamera.request_shake(1.0)
	for i in 8:
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		AshHitSpark.spawn(_player.get_parent(), motor.global_position + out * 1.4, out, EMBER, 10, 13.0, 0.07)
	_cue(&"issen_ring")

func _cue(sfx: StringName) -> void:
	var audio := get_node_or_null("/root/AudioDirector")
	if audio != null:
		audio.call("play", String(sfx))
