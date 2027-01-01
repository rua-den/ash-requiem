extends RefCounted
## The abyss surround is presentation on the existing road and shelter anchors.

const HeroLight := preload("res://game/campaign/garden/art/garden_hero_light.gd")
const MercyFigures := preload("res://game/campaign/azrakar/art/mercy_figures.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const Chasm := preload("res://game/campaign/azrakar/art/abyss_chasm.gd")
const Post := preload("res://game/campaign/azrakar/art/post_look.gd")
const SOIL := preload("res://game/campaign/azrakar/art/abyss_floor.gdshader")
const ROCK := preload("res://game/campaign/azrakar/art/abyss_rock.gdshader")
const STONE := &"stone"
const SHALE := Color("514851")
const CLAY := Color("766758")
const FOSSIL := Color("aa977a")
const NAME := "TheFirstAbyss"


static func dress(layout: Node3D) -> void:
	if layout.has_node(NAME):
		return
	var art := Node3D.new()
	art.name = NAME
	layout.add_child(art)
	var shared := materials()
	var sediment := shared[0]
	var rock := shared[1]
	var props := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 809
	for child: Node in layout.get_children():
		if child is StaticBody3D:
			_dress_solid(props, child as StaticBody3D, sediment, rng)
	props.commit(art, {STONE: rock})
	Chasm.dress(art, rock)
	Post.dress(art, rock)
	_mist(art, rock)
	_dust(art, "AshRising", Vector3(-2.2, 0.19, -6), Vector3(2.2, 0.17, 1.5), 22, 0.95)
	for z: float in [55.8, 38.1, 20.4, -4.4, -22.1, -39.8]:
		_dust(art, "ChasmAsh", Vector3(-10.7, -2.4, z), Vector3(1.1, 1.6, 5.3), 27, 1.48)
		_dust(art, "ChasmAsh", Vector3(11.4, -4.2, z), Vector3(2.2, 1.6, 5.3), 21, 1.48)
	_lighting(art)


## [floor sediment, cliff rock], shared by the abyss road and the slope road above it.
static func materials() -> Array[ShaderMaterial]:
	var noise := FastNoiseLite.new()
	noise.seed = 833
	noise.frequency = 0.19
	noise.fractal_octaves = 3
	var scree := ImageTexture.create_from_image(noise.get_seamless_image(128, 128))
	var sediment := ShaderMaterial.new()
	sediment.shader = SOIL
	sediment.set_shader_parameter(&"scree", scree)
	var rock := ShaderMaterial.new()
	rock.shader = ROCK
	rock.set_shader_parameter(&"terrain", true)
	rock.set_shader_parameter(&"scree", scree)
	return [sediment, rock]


static func _dress_solid(batch: RefCounted, solid: StaticBody3D, sediment: Material, rng: RandomNumberGenerator) -> void:
	var label := String(solid.name)
	var is_pillar := label.begins_with("Pillar")
	if is_pillar:
		shelter_pillar(batch, Vector3(solid.position.x, 0, solid.position.z), rng)
	for child: Node in solid.get_children():
		if child is MeshInstance3D:
			var view := child as MeshInstance3D
			if is_pillar or label in ["Cliff-1", "Cliff-1South", "Cliff1"] or label.begins_with("PostEdge"):
				view.hide()
			elif label in ["AshStone", "CrownDoor", "Rib", "Shelf"]:
				view.material_override = sediment


static func shelter_pillar(batch: RefCounted, at: Vector3, rng: RandomNumberGenerator) -> void:
	# The slope and cap fit the original cover body. Its low foot separates it from a hand silhouette.
	batch.box(STONE, at + Vector3.UP * 0.09, Vector3(0.82, 0.17, 1.16), SHALE)
	var foot := at + Vector3.UP * 0.18
	var shoulder := at + Vector3(-signf(at.x) * 0.09, 1.68, -0.10)
	batch.limb(STONE, foot, shoulder, 0.38, 0.30, CLAY, 7)
	batch.limb(STONE, foot + Vector3.UP * 0.11, foot + Vector3.UP * 0.20, 0.40, 0.37, FOSSIL.darkened(0.16), 7)
	batch.limb(STONE, shoulder - Vector3.UP * 0.31, shoulder - Vector3.UP * 0.21, 0.34, 0.33, FOSSIL.darkened(0.09), 7)
	batch.clump(STONE, shoulder + Vector3.UP * 0.15, Vector3(0.29, 0.36, 0.35), FOSSIL, rng)
	for z: float in [-0.35, 0.35]:
		var root := foot + Vector3(0, 0.02, z)
		batch.limb(STONE, root, shoulder - Vector3.UP * 0.79 + Vector3(0, 0, z * 0.43), 0.105, 0.067, FOSSIL, 5)


static func _mist(owner: Node3D, rock: ShaderMaterial) -> void:
	var basin := MeshInstance3D.new()
	basin.name = "LowMistBasin"
	var plane := PlaneMesh.new()
	plane.size = Vector2(150.0, 212.0)
	basin.mesh = plane
	basin.position = Vector3(0, -15.0, -1.0)
	var material := rock.duplicate() as ShaderMaterial
	material.set_shader_parameter(&"mist_basin", true)
	basin.material_override = material
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(basin)


static func _dust(owner: Node3D, label: String, at: Vector3, bounds: Vector3, count: int, size: float) -> void:
	var dust := CPUParticles3D.new()
	dust.name = label
	dust.amount = count
	dust.lifetime = 3.75
	dust.preprocess = 2.1
	dust.position = at
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = bounds
	dust.direction = Vector3.UP
	dust.spread = 17.0
	dust.gravity = Vector3(0.10, 0.07, 0.02)
	dust.initial_velocity_min = 0.38
	dust.initial_velocity_max = 0.77
	dust.scale_amount_min = 0.46
	dust.scale_amount_max = 1.21
	var flake := BoxMesh.new()
	flake.size = Vector3(0.037, 0.075, 0.041) * size
	var mote := StandardMaterial3D.new()
	mote.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote.albedo_color = Color("a49786") if label == "AshRising" else Color("8a8084")
	flake.material = mote
	dust.mesh = flake
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(dust, true)


static func _lighting(art: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("373747")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bfc4d5")
	env.ambient_light_energy = 0.76
	var air := WorldEnvironment.new()
	air.environment = env
	art.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -37, 0)
	sun.light_color = Color("efbc9a")
	sun.light_energy = 1.11
	sun.shadow_enabled = AshEnvQuality.level() != AshEnvQuality.LOW
	sun.directional_shadow_max_distance = 51.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	art.add_child(sun)
	HeroLight.mount(art, Color("cbd7f3"), Color("f4b694"), Vector2(0.69, 0.92))


static func dress_soldier(actor: Node3D) -> void:
	MercyFigures.soldier(actor)


static func dress_palm(model: Node3D, side: int = -1) -> void:
	MercyFigures.palm(model, side)
