extends Node3D
## One room for the Garden boss (run this scene with F6): a 24 m floor under the arena's sky and moon, or with `court`
## the fountain court she fights in, plus Kane with his chapter loadout, the combat camera and demon Kagari. It touches
## no save and no encounter.

const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
const FOUNTAIN := preload("res://game/campaign/garden/terrain/fountain.gd")
const HALF := 12.0
const ENEMY_LIMIT := 11.0

## Grey level of the floor; negative wears the arena's stone.
@export var floor_grey := -1.0
@export var with_boss := true
## True: the real arena (campaign rules, its own light) instead of the flat test floor.
@export var court := false

## The middle of the floor: the origin, or the court's "09_center".
var center := Vector3.ZERO
var layout: Node3D
var player: Node3D
var camera_rig: AshCombatCamera
var boss: AshGardenKagari
var selector: AshTargetSelector
var floor_mesh: MeshInstance3D
var enemies: Array[Node] = []

func _ready() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN if court else PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	var walls: Array[RID] = []
	if court:
		layout = FOUNTAIN.new()
		add_child(layout)
		layout.build(4)
		center = layout.point("09_center")
	else:
		AshArenaEnvironment.build(self)
		floor_mesh = _box("Floor", Vector3(HALF * 2.0, 1.0, HALF * 2.0), Vector3(0.0, -0.5, 0.0), true)
		set_floor(floor_grey)
		for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var size := Vector3(1.0, 10.0, HALF * 2.0) if side.x != 0.0 else Vector3(HALF * 2.0, 10.0, 1.0)
			walls.append((_box("Wall", size, side * (HALF + 0.3) + Vector3.UP * 5.0, false).get_parent() as StaticBody3D).get_rid())
	camera_rig = CAMERA.instantiate() as AshCombatCamera
	add_child(camera_rig)
	camera_rig.occlusion_excludes.append_array(walls)
	selector = AshTargetSelector.new()
	add_child(selector)
	player = PLAYER.instantiate() as Node3D
	if court:
		player.position = center + Vector3(0.0, AshPlayerAerial.STAND_HEIGHT, 8.0)
	add_child(player)
	if court:
		player.motor.collision_mask |= layout.PLAYER_FENCE_LAYER
	camera_rig.bind_anchors(player.motor, null, center.y)
	player.set_loadout(VeyrChapter.loadout())
	CharacterRegistry.apply_to(player, VeyrChapter.FIGHTER_ID, VeyrChapter.skin())
	if with_boss:
		add_boss()
	player.configure_targeting(selector, camera_rig, enemies)

## A fresh demon Kagari, the way the route sets her up.
func add_boss() -> AshGardenKagari:
	boss = KAGARI.instantiate() as AshGardenKagari
	boss.setup(player, null, 900 + enemies.size(), 0.0 if court else ENEMY_LIMIT, center)
	add_child(boss)
	boss.global_position = layout.point("Garden.09.01") if court else Vector3(2.0, 0.0, -4.0)
	if court:
		boss.set_meta(&"veyr_ground", center.y)
	enemies.append(boss)
	return boss

## Stand Kane on the floor at `at`, looking along `facing` (smokes and pictures).
func place_player(at: Vector3, facing: Vector3 = Vector3.FORWARD) -> void:
	player.motor.global_position = Vector3(at.x, center.y + AshPlayerAerial.STAND_HEIGHT, at.z)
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
