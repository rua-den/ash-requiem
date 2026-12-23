class_name AshCinderFxLib
extends RefCounted
## Shared meshes, materials and the ribbon builder of the soul and Cinder Step visuals (one ash-and-ember
## family). Everything is procedural and built once, so many live souls cost no new resources.

const PUFF_SHADER := preload("res://game/vfx/shaders/cinder_puff.gdshader")
const RIBBON_ADD_SHADER := preload("res://game/vfx/shaders/cinder_ribbon_add.gdshader")
const RIBBON_MIX_SHADER := preload("res://game/vfx/shaders/cinder_ribbon_mix.gdshader")
const TRAIL_SHADER := preload("res://game/vfx/shaders/soul_trail.gdshader")
const SLASH_SHADER := preload("res://game/vfx/shaders/cinder_slash.gdshader")
const WRAITH_SHADER := preload("res://game/vfx/shaders/cinder_wraith.gdshader")
const SOUL_SHADER := preload("res://game/vfx/shaders/soul_glow.gdshader")
const BOLT_SHADER := preload("res://game/vfx/shaders/bolt_glow.gdshader")
const BOLT_TRAIL_SHADER := preload("res://game/vfx/shaders/bolt_trail.gdshader")
const RIBBON_POINTS := 18

static var _noise: ImageTexture
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}

static func noise_texture() -> ImageTexture:
	if _noise == null:
		var gen := FastNoiseLite.new()
		gen.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		gen.frequency = 0.045
		gen.fractal_octaves = 3
		var img := gen.get_seamless_image(128, 128)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise

## Hot pinpoint with a faint wide glow: a plain linear dot saturates into a flat disc when boosted.
static func _spark_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex

static func _shader_material(key: StringName, shader: Shader, params: Dictionary = {}) -> ShaderMaterial:
	var m: ShaderMaterial = _materials.get(key)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter(&"noise_tex", noise_texture())
		for p in params:
			m.set_shader_parameter(p, params[p])
		_materials[key] = m
	return m

static func soul_material() -> ShaderMaterial:
	return _shader_material(&"soul", SOUL_SHADER)

static func soul_trail_material() -> ShaderMaterial:
	return _shader_material(&"soul_trail", TRAIL_SHADER, {&"tear": 0.25, &"hot": 0.35})

static func bolt_material() -> ShaderMaterial:
	return _shader_material(&"bolt", BOLT_SHADER)

static func bolt_trail_material() -> ShaderMaterial:
	return _shader_material(&"bolt_trail", BOLT_TRAIL_SHADER, {&"tear": 0.55, &"hot": 0.16})

static func streak_smoke_material() -> ShaderMaterial:
	return _shader_material(&"streak_smoke", RIBBON_MIX_SHADER, {&"tear": 0.75})

static func streak_glow_material() -> ShaderMaterial:
	return _shader_material(&"streak_glow", RIBBON_ADD_SHADER, {&"tear": 0.3, &"hot": 0.45})

static func slash_material() -> ShaderMaterial:
	return _shader_material(&"slash", SLASH_SHADER)

static func wraith_material() -> ShaderMaterial:
	return _shader_material(&"wraith", WRAITH_SHADER)

static func quad(size: Vector2) -> QuadMesh:
	var m: QuadMesh = _meshes.get(size)
	if m == null:
		m = QuadMesh.new()
		m.size = size
		_meshes[size] = m
	return m

## Billboard ash-smoke quad for particles; colour and fade come from the emitter's ramp.
static func puff_mesh(size: float) -> QuadMesh:
	var key := "puff%.2f" % size
	var m: QuadMesh = _meshes.get(key)
	if m == null:
		m = QuadMesh.new()
		m.size = Vector2(size, size)
		m.material = _shader_material(&"puff", PUFF_SHADER)
		_meshes[key] = m
	return m

## Soft round additive ember for particles.
static func ember_mesh(size: float) -> QuadMesh:
	var key := "ember%.2f" % size
	var m: QuadMesh = _meshes.get(key)
	if m == null:
		m = QuadMesh.new()
		m.size = Vector2(size, size)
		var mat: StandardMaterial3D = _materials.get(&"ember")
		if mat == null:
			mat = StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mat.billboard_keep_scale = true
			mat.vertex_color_use_as_albedo = true
			mat.albedo_texture = _spark_texture()
			mat.albedo_color = Color(1.6, 1.6, 1.6, 1.0)
			_materials[&"ember"] = mat
		m.material = mat
		_meshes[key] = m
	return m

## The strip every soul trail shares; its vertex shader places it (soul_trail.gdshader).
static func soul_trail_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = _meshes.get(&"soul_trail")
	if mesh == null:
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		for i in RIBBON_POINTS:
			var k := float(i) / float(RIBBON_POINTS - 1)
			for side in 2:
				verts.append(Vector3(k, float(side), 0.0))
				uvs.append(Vector2(k, float(side)))
				colors.append(Color(Color(1.0, 0.62, 0.28).lerp(Color(1.0, 0.86, 0.58), k * k), k))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
		_meshes[&"soul_trail"] = mesh
	return mesh

## The strip every bolt tail shares, deep violet at the tip to bright violet at the head (bolt_trail.gdshader).
static func bolt_trail_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = _meshes.get(&"bolt_trail")
	if mesh == null:
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		for i in RIBBON_POINTS:
			var k := float(i) / float(RIBBON_POINTS - 1)
			for side in 2:
				verts.append(Vector3(k, float(side), 0.0))
				uvs.append(Vector2(k, float(side)))
				colors.append(Color(Color(0.3, 0.06, 0.7).lerp(Color(0.72, 0.4, 1.0), k * k), minf(k * 1.5, 1.0)))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
		_meshes[&"bolt_trail"] = mesh
	return mesh

## Appends one view-facing ribbon surface to `mesh`. points run tail to head; the three arrays match in size.
static func build_ribbon(mesh: ImmediateMesh, points: PackedVector3Array, half_widths: PackedFloat32Array, colors: PackedColorArray) -> void:
	var count := points.size()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in count:
		var tangent := points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]
		tangent = tangent.normalized() if tangent.length_squared() > 0.000001 else Vector3.RIGHT
		var u := float(i) / float(count - 1)
		for side in 2:
			mesh.surface_set_color(colors[i])
			mesh.surface_set_normal(tangent)
			mesh.surface_set_uv(Vector2(u, float(side)))
			mesh.surface_set_uv2(Vector2(half_widths[i], 0.0))
			mesh.surface_add_vertex(points[i])
	mesh.surface_end()

## A mesh instance that casts no shadow. The extra cull margin covers ribbons widened in the vertex shader.
static func instance(mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.5
	return mi
