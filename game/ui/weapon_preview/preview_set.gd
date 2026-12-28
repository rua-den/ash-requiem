class_name AshPreviewSet
extends Node3D
## The 3D setting every preview stands in: a carved stone dais whose top is at y = 0, a floor, a ring of dim
## pillars against a low horizon glow, key / rim / fill lights that follow the default view and a few embers.
## set_accent() tints the rim, the inlay and the glow for the shown weapon. Presentation only.

const DAIS_RADIUS := 1.3
const FLOOR_Y := -0.36
const PILLARS := 9
const PILLAR_RING := 9.0
## Pillars stand only behind the default view, so none ever stands between the camera and the weapon.
const PILLAR_ARC := PI * 1.15
const EMBERS := 26
const KEY_COLOR := Color(0.98, 0.98, 1.0)
const FILL_COLOR := Color(0.64, 0.77, 1.0)
const RIM_COLOR := Color(1.0, 0.74, 0.55)

const STONE_SHADER := """
shader_type spatial;
uniform vec3 tone : source_color = vec3(0.16, 0.14, 0.15);
uniform float fade_from = 100.0;
uniform float fade_to = 200.0;
varying vec3 world;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(world * 5.0) * 0.55 + noise(world * 17.0) * 0.3 + noise(world * 47.0) * 0.15;
	float radius = length(world.xz);
	float joint = smoothstep(0.0, 0.012, abs(fract(atan(world.z, world.x) * 1.90986) - 0.5) * radius);
	float shade = 1.0 - smoothstep(fade_from, fade_to, radius);
	ALBEDO = tone * (0.55 + n * 0.9) * mix(0.55, 1.0, joint) * shade;
	ROUGHNESS = 0.82;
}
"""

const SKY_SHADER := """
shader_type sky;
uniform vec3 glow : source_color = vec3(0.3, 0.12, 0.08);

void sky() {
	float height = EYEDIR.y;
	vec3 low = vec3(0.0025, 0.0018, 0.0035);
	vec3 high = vec3(0.008, 0.006, 0.013);
	vec3 base = mix(low, high, smoothstep(0.0, 0.5, height));
	float horizon = exp(-abs(height - 0.02) * 7.0);
	COLOR = base + glow * horizon * 0.08;
}
"""

var environment := Environment.new()
var _lights := Node3D.new()
var _pillars := Node3D.new()
var _rim := DirectionalLight3D.new()
var _front := DirectionalLight3D.new()
var _pool := OmniLight3D.new()
var _inlay := StandardMaterial3D.new()
var _sky := ShaderMaterial.new()
var _embers := CPUParticles3D.new()
var _ember_material := StandardMaterial3D.new()

func _init() -> void:
	name = "PreviewSet"
	var sky_shader := Shader.new()
	sky_shader.code = SKY_SHADER
	_sky.shader = sky_shader
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.36, 0.39, 0.49)
	environment.ambient_light_energy = 0.74
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.022, 0.015, 0.024)
	environment.fog_depth_begin = 7.0
	environment.fog_depth_end = 19.0
	environment.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)
	_build_stone()
	_build_lights()
	_build_embers()
	set_accent(AshUiTheme.EMBER)

## Results and portrait cards share a clear backdrop and a camera on -Z.
static func light_transparent_figure(world: Node3D) -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.41, 0.45, 0.52)
	env.ambient_light_energy = 0.88
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.name = "KeyLight"
	key.rotation_degrees = Vector3(-35, 153, 0)
	key.light_color = KEY_COLOR
	key.light_energy = 1.16
	key.light_specular = 0.28
	world.add_child(key)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.rotation_degrees = Vector3(-12, 222, 0)
	fill.light_color = FILL_COLOR
	fill.light_energy = 0.68
	fill.light_specular = 0.14
	world.add_child(fill)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.name = "RimLight"
	rim.rotation_degrees = Vector3(-22, -23, 0)
	rim.light_color = RIM_COLOR
	rim.light_energy = 1.06
	world.add_child(rim)

func _stone(tone: Color, fade_from := 100.0, fade_to := 200.0) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = STONE_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tone", tone)
	material.set_shader_parameter("fade_from", fade_from)
	material.set_shader_parameter("fade_to", fade_to)
	return material

func _cylinder(top: float, bottom: float, height: float, centre_y: float, material: Material, segments := 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = centre_y
	node.material_override = material
	add_child(node)
	return node

func _build_stone() -> void:
	var top_stone := _stone(Color(0.2, 0.175, 0.18))
	var step_stone := _stone(Color(0.14, 0.12, 0.13))
	_cylinder(DAIS_RADIUS, DAIS_RADIUS + 0.04, 0.12, -0.06, top_stone, 64)
	_cylinder(DAIS_RADIUS + 0.2, DAIS_RADIUS + 0.26, 0.12, -0.18, step_stone, 48)
	_cylinder(DAIS_RADIUS + 0.46, DAIS_RADIUS + 0.54, 0.12, -0.3, step_stone)
	_cylinder(14.0, 14.0, 0.04, FLOOR_Y - 0.02, _stone(Color(0.075, 0.062, 0.075), 2.2, 7.5), 48)
	var ring := TorusMesh.new()
	ring.inner_radius = DAIS_RADIUS - 0.2
	ring.outer_radius = DAIS_RADIUS - 0.17
	ring.rings = 72
	ring.ring_segments = 6
	var inlay := MeshInstance3D.new()
	inlay.mesh = ring
	inlay.scale.y = 0.2
	inlay.position.y = 0.002
	_inlay.albedo_color = Color(0.06, 0.04, 0.04)
	_inlay.emission_enabled = true
	inlay.material_override = _inlay
	add_child(inlay)
	var pillar_stone := _stone(Color(0.09, 0.075, 0.1))
	add_child(_pillars)
	for i in PILLARS:
		var angle := -PI * 0.5 + PILLAR_ARC * (float(i) / float(PILLARS - 1) - 0.5)
		var at := Vector3(cos(angle), 0.0, sin(angle)) * PILLAR_RING
		var height := 3.6 if i % 3 != 0 else 2.1  # every third one is broken
		for part: Array in [[0.28, 0.34, height, height * 0.5], [0.46, 0.46, 0.18, height + 0.09], [0.5, 0.56, 0.3, 0.15]]:
			var node := _cylinder(part[0], part[1], part[2], FLOOR_Y + float(part[3]), pillar_stone, 8)
			node.reparent(_pillars, false)
			node.position.x = at.x
			node.position.z = at.z

func _build_lights() -> void:
	add_child(_lights)
	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	key.light_energy = 1.0
	key.light_color = KEY_COLOR
	key.light_specular = 0.35
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 14.0
	_lights.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.rotation_degrees = Vector3(-14.0, 49.0, 0.0)
	fill.light_energy = 0.60
	fill.light_color = FILL_COLOR
	fill.light_specular = 0.25
	_lights.add_child(fill)
	_rim.name = "RimLight"
	_rim.rotation_degrees = Vector3(-18.0, 150.0, 0.0)
	_rim.light_energy = 1.04
	_lights.add_child(_rim)
	# Only for a weapon shown alone: dark plate and black steel need light from the viewer's side.
	_front.name = "FrontLight"
	_front.rotation_degrees = Vector3(-14.0, 16.0, 0.0)
	_front.light_energy = 0.72
	_front.light_color = KEY_COLOR
	_front.light_specular = 0.32
	_front.visible = false
	_lights.add_child(_front)
	_pool.position = Vector3(0.0, 0.45, 0.35)
	_pool.omni_range = 2.4
	_pool.light_energy = 0.22
	add_child(_pool)

func _build_embers() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.022, 0.022)
	_ember_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ember_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ember_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ember_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_ember_material.vertex_color_use_as_albedo = true
	quad.material = _ember_material
	_embers.mesh = quad
	_embers.amount = EMBERS
	_embers.lifetime = 5.0
	_embers.preprocess = 5.0
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(2.2, 0.1, 1.6)
	_embers.position.y = -0.1
	_embers.direction = Vector3.UP
	_embers.spread = 22.0
	_embers.gravity = Vector3(0.0, 0.03, 0.0)
	_embers.initial_velocity_min = 0.12
	_embers.initial_velocity_max = 0.45
	_embers.scale_amount_min = 0.4
	_embers.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.6, 0.3, 0.0), Color(1.0, 0.55, 0.25, 0.85), Color(0.9, 0.2, 0.05, 0.0)])
	_embers.color_ramp = ramp
	add_child(_embers)

## Lights and pillars are authored for a camera on +Z; `yaw` turns them with the default view.
func face(yaw: float) -> void:
	_lights.rotation.y = yaw
	_pillars.rotation.y = yaw
	_pool.position = Basis(Vector3.UP, yaw) * Vector3(0.0, 0.45, 0.35)

func set_showcase(on: bool) -> void:
	_front.visible = on

func set_accent(accent: Color) -> void:
	_rim.light_color = RIM_COLOR.lerp(accent, 0.24)
	_pool.light_color = accent
	_inlay.emission = accent
	_inlay.emission_energy_multiplier = 0.5
	_sky.set_shader_parameter("glow", accent.lerp(Color(0.55, 0.2, 0.14), 0.45))
