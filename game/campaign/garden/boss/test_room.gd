extends Node3D
## One room for the Garden prototype (run this scene with F6): a 24 m floor under the arena's sky and moon, Kane with
## his chapter loadout, the combat camera and demon Kagari. It touches no save and no encounter.

const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
const HALF := 12.0
const ENEMY_LIMIT := 11.0

## Grey level of the floor; negative wears the arena's stone.
@export var floor_grey := -1.0
@export var with_boss := true

var player: Node3D
var camera_rig: AshCombatCamera
var boss: AshGardenKagari
var selector: AshTargetSelector
var floor_mesh: MeshInstance3D
var enemies: Array[Node] = []

func _ready() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	AshArenaEnvironment.build(self)
	floor_mesh = _box("Floor", Vector3(HALF * 2.0, 1.0, HALF * 2.0), Vector3(0.0, -0.5, 0.0), true)
	set_floor(floor_grey)
	var walls: Array[RID] = []
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var size := Vector3(1.0, 10.0, HALF * 2.0) if side.x != 0.0 else Vector3(HALF * 2.0, 10.0, 1.0)
		walls.append((_box("Wall", size, side * (HALF + 0.3) + Vector3.UP * 5.0, false).get_parent() as StaticBody3D).get_rid())
	camera_rig = CAMERA.instantiate() as AshCombatCamera
	add_child(camera_rig)
	camera_rig.occlusion_excludes.append_array(walls)
	selector = AshTargetSelector.new()
	add_child(selector)
	player = PLAYER.instantiate() as Node3D
	add_child(player)
	camera_rig.bind_anchors(player.motor, null, 0.0)
	player.set_loadout(VeyrChapter.loadout())
	CharacterRegistry.apply_to(player, VeyrChapter.FIGHTER_ID, VeyrChapter.skin())
	if with_boss:
		boss = KAGARI.instantiate() as AshGardenKagari
		boss.setup(player, null, 900, ENEMY_LIMIT)
		add_child(boss)
		boss.global_position = Vector3(2.0, 0.0, -4.0)
		enemies.append(boss)
	player.configure_targeting(selector, camera_rig, enemies)

## Stand Kane on the floor at `at`, looking along `facing` (smokes and pictures).
func place_player(at: Vector3, facing: Vector3 = Vector3.FORWARD) -> void:
	player.motor.global_position = Vector3(at.x, AshPlayerAerial.STAND_HEIGHT, at.z)
	player.motor.velocity = Vector3.ZERO
	player.motor.facing = AshGardenShape.flat_dir(facing)
	player.motor.reset_physics_interpolation()

func set_floor(grey: float) -> void:
	if grey < 0.0:
		floor_mesh.material_override = AshArenaEnvironment.make_stone("floor")
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(grey, grey, grey)
	mat.roughness = 0.95
	floor_mesh.material_override = mat

func _box(node_name: String, size: Vector3, at: Vector3, drawn: bool) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.visible = drawn
	body.add_child(mesh)
	add_child(body)
	return mesh
