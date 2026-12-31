class_name AshTrailRibbon
extends MeshInstance3D
## One trail drawn by vfx/shaders/blade_trail.gdshader: a ring of samples plus a static strip mesh the shader bends
## onto them. Callers push a sample when the blade, limb or arrow moves and call draw() every render frame.
## Used selectively by Mars and Jupiter. Presentation only.

const SHADER := preload("res://game/vfx/shaders/blade_trail.gdshader")
const STRANDS_PATH := "res://game/vfx/textures/trails/xsxb_strands.png"
const NOISE_PATH := "res://game/vfx/textures/trails/xsxb_noise.png"
const MAX_POINTS := 24
## Strip columns by Effects level (Low, Normal, High).
const COLUMNS: Array[int] = [28, 48, 64]
## Faster frames overwrite the newest sample, so the ring always covers the whole stroke.
const MIN_SAMPLE_SECONDS := 0.012
const MIN_SAMPLE_DELTA := 0.004

var material: ShaderMaterial
var count := 0
## Metres the sampled tip has travelled since begin().
var dist := 0.0
## Seconds a sample lives.
var life := 0.14
var _points := PackedVector4Array()
var _axes := PackedVector4Array()
var _head := 0
static var _meshes: Dictionary = {}
static var _strands: Texture2D
static var _noise: Texture2D

func _init() -> void:
	_points.resize(MAX_POINTS)
	_axes.resize(MAX_POINTS)
	material = make_material()
	material_override = material
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

## A trail material with the shared textures (one per ribbon; also what the VFX warmup compiles).
static func make_material() -> ShaderMaterial:
	# Runtime cache: on a fresh editor import the PNG loaders are initialized
	# after global script classes. Avoid script parse failures before that import.
	if _strands == null:
		_strands = load(STRANDS_PATH) as Texture2D
	if _noise == null:
		_noise = load(NOISE_PATH) as Texture2D
	var made := ShaderMaterial.new()
	made.shader = SHADER
	made.set_shader_parameter(&"strand_tex", _strands)
	made.set_shader_parameter(&"noise_tex", _noise)
	return made

## Static strip: UV.x runs along the trail, UV.y across it; the shader places the vertices.
static func _strip(columns: int) -> ArrayMesh:
	if _meshes.has(columns):
		return _meshes[columns]
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in columns + 1:
		var u := float(i) / float(columns)
		for v: float in [0.0, 1.0]:
			vertices.append(Vector3(u, v, 0.0))
			uvs.append(Vector2(u, v))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_meshes[columns] = made
	return made

## Forgets the samples and hides.
func _ready() -> void:
	global_transform = Transform3D.IDENTITY

func clear() -> void:
	count = 0
	dist = 0.0
	_head = 0
	visible = false

## Starts a new stroke. The caller sets the look uniforms on `material`.
func begin(seconds: float) -> void:
	clear()
	life = maxf(seconds, 0.04)
	mesh = _strip(COLUMNS[GameSettings.effects_level()])
	material.set_shader_parameter(&"life", life)

## Records the newest sample: `tip` is the path point, `base` the other end of the blade (= tip for path ribbons).
func push(tip: Vector3, base: Vector3, time: float) -> void:
	var step := 0.0
	if count > 0:
		var last := _points[_head]
		step = Vector3(last.x, last.y, last.z).distance_to(tip)
		if step < MIN_SAMPLE_DELTA:
			return
	# A sample that came too soon moves the newest one instead of adding one.
	if count < 2 or time - _birth(1) >= MIN_SAMPLE_SECONDS:
		_head = (_head + MAX_POINTS - 1) % MAX_POINTS
		count = mini(count + 1, MAX_POINTS)
	dist += step
	var axis := tip - base
	if axis.length_squared() < 0.0001:
		axis = Vector3.UP * 0.01
	_points[_head] = Vector4(tip.x, tip.y, tip.z, time)
	_axes[_head] = Vector4(axis.x, axis.y, axis.z, dist)
	material.set_shader_parameter(&"points", _points)
	material.set_shader_parameter(&"axes", _axes)
	var bounds := AABB(tip, Vector3.ZERO)
	for age_index: int in range(count):
		var point := _points[(_head + age_index) % MAX_POINTS]
		bounds = bounds.expand(Vector3(point.x, point.y, point.z))
	# Catmull-Rom may overshoot the control points; leave a metre for width/curve.
	custom_aabb = bounds.grow(1.0)

## Drops expired samples and pushes the per-frame uniforms. `finish` 0..1: how far the ended stroke's nose has broken
## up. Returns true while something is drawn.
func draw(now: float, finish: float) -> bool:
	while count > 0 and now - _birth(count - 1) > life:
		count -= 1
	if count < 2:
		visible = false
		return false
	material.set_shader_parameter(&"head", _head)
	material.set_shader_parameter(&"count", count)
	material.set_shader_parameter(&"now", now)
	material.set_shader_parameter(&"finish", finish)
	material.set_shader_parameter(&"head_dist", dist)
	material.set_shader_parameter(&"oldest", clampf((now - _birth(count - 1)) / life, 0.0, 1.0))
	visible = true
	return true

func _birth(age_index: int) -> float:
	return _points[(_head + age_index) % MAX_POINTS].w
