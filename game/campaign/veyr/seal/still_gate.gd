extends Node3D
## The right-hand gate of the ending: ash drifting past its mouth and one red petal. The motion is a pure
## function of `flow(seconds)`, so holding the seconds still freezes only this effect, never the game clock.

const ARCH := preload("res://game/campaign/veyr/terrain/modules/gate_arch.glb")
const FLECKS := 260
## Where the held grain and the petal stop, relative to the gate's floor centre (+x across, +z out of the gate).
const GRAIN := Vector3(-0.15, 1.55, 0.95)
const PETAL := Vector3(0.24, 1.66, 0.95)
## Out through the arch towards the court, sinking.
const DRIFT := Vector3(-0.3, -0.24, 0.5)

var grain: MeshInstance3D
var petal: MeshInstance3D
var _ash: MultiMeshInstance3D
var _home := PackedVector3Array()
var _at := PackedVector3Array() ## what is on screen; the headless renderer cannot be read back
var _shape: Array[Basis] = []
var _stop := 0.0

## `stop` is the second at which the held grain and petal reach their resting marks.
func build(stop: float) -> void:
	_stop = stop
	var arch: Node3D = ARCH.instantiate()
	arch.scale = Vector3.ONE * 0.74
	add_child(arch)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.3, 1.7)
	lamp.light_color = Color("ffc9a0")
	lamp.light_energy = 1.5
	lamp.omni_range = 5.0
	add_child(lamp)
	var flake := QuadMesh.new()
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.cull_mode = BaseMaterial3D.CULL_DISABLED
	pale.albedo_texture = _flake_texture()
	pale.albedo_color = Color("d8cacb")
	# The combat camera never turns, so the flakes are simply laid towards it.
	var towards := Basis(Vector3.RIGHT, deg_to_rad(-AshCombatCamera.PITCH_DEG))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = flake
	many.instance_count = FLECKS
	var random := RandomNumberGenerator.new()
	random.seed = 1807
	for index in FLECKS:
		_at.append(Vector3.ZERO)
		_home.append(Vector3(random.randf_range(-2.0, 2.0), random.randf_range(0.15, 3.3), random.randf_range(-1.6, 2.2)))
		var size := random.randf_range(0.03, 0.1) if index % 9 != 0 else random.randf_range(0.1, 0.14)
		_shape.append(towards * Basis(Vector3.BACK, random.randf() * TAU) * Basis.from_scale(Vector3(size, size * random.randf_range(0.45, 0.9), size)))
	_ash = MultiMeshInstance3D.new()
	_ash.multimesh = many
	_ash.material_override = pale
	_ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ash)
	grain = MeshInstance3D.new()
	grain.name = "HeldGrain"
	grain.mesh = flake
	var lit := pale.duplicate() as StandardMaterial3D
	lit.albedo_color = Color("fff0e2")
	grain.material_override = lit
	grain.basis = towards * Basis.from_scale(Vector3(0.17, 0.14, 0.17))
	add_child(grain)
	petal = MeshInstance3D.new()
	petal.name = "RedPetal"
	petal.mesh = _petal_mesh()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("d1202c")
	red.emission_enabled = true
	red.emission = Color("9c0f1c")
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	petal.material_override = red
	add_child(petal)
	flow(0.0)

func flow(seconds: float) -> void:
	var many := _ash.multimesh
	for index in FLECKS:
		var at := _home[index] + DRIFT * seconds * (0.7 + (index % 7) * 0.1)
		at.x = wrapf(at.x, -2.0, 2.0) + sin(seconds * 3.1 + index) * 0.06
		at.y = wrapf(at.y, 0.15, 3.3)
		at.z = wrapf(at.z, -1.6, 2.2)
		_at[index] = at
		many.set_instance_transform(index, Transform3D(_shape[index], at))
	var left := _stop - seconds
	grain.position = GRAIN - DRIFT * left
	petal.position = PETAL + Vector3(0.2 * left + sin(left * 4.0) * 0.12, 0.5 * left, 0.0)
	# Comes to rest turned towards the combat camera, so its shape reads.
	petal.rotation = Vector3(-0.6 + left * 3.0, 0.8 + left * 2.2, 1.15 + left * 1.7)

## A soft ash flake with a ragged, uneven rim.
static func _flake_texture() -> ImageTexture:
	const SIDE := 32
	var image := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var at := Vector2(x + 0.5, y + 0.5) / SIDE * 2.0 - Vector2.ONE
			var rim := 0.82 + 0.11 * sin(at.angle() * 3.0 + 0.8) + 0.07 * sin(at.angle() * 5.0)
			image.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(rim * 0.55, rim, at.length())))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

## One red petal, pointed at the stem and notched at the tip, about 0.37 m long.
static func _petal_mesh() -> ArrayMesh:
	var rim: Array[Vector2] = [Vector2(0.01, -0.2), Vector2(0.05, -0.13), Vector2(0.085, -0.03), Vector2(0.095, 0.07),
		Vector2(0.075, 0.14), Vector2(0.035, 0.175), Vector2(0.008, 0.145), Vector2(-0.025, 0.165), Vector2(-0.06, 0.12),
		Vector2(-0.07, 0.03), Vector2(-0.05, -0.08)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in rim.size():
		var a := rim[index]
		var b := rim[(index + 1) % rim.size()]
		for corner: Vector3 in [Vector3(0, 0, 0.025), Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0)]:
			surface.add_vertex(corner)
	surface.generate_normals()
	return surface.commit()

## Current fleck position, for the freeze check.
func fleck(index: int) -> Vector3:
	return _at[index]
