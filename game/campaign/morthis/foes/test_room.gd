extends Node3D
## A grey room for the strung dead (run this scene with F6): a flat floor, Kane with the chapter loadout, the combat
## camera, one attack turn and whatever is spawned into it. It touches no save and no encounter.

const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const SCENES := {
	"puppet": preload("res://game/campaign/morthis/foes/puppet_grunt.tscn"),
	"pike": preload("res://game/campaign/morthis/foes/puppet_lancer.tscn"),
	"holder": preload("res://game/campaign/morthis/foes/holder.tscn"),
	"grunt": preload("res://game/enemy/grunt.tscn"),
	"caster": preload("res://game/enemy/caster/caster.tscn"),
}
const HALF := 12.0
const ENEMY_LIMIT := 11.0

## Grey level of the floor; negative wears the arena's stone.
@export var floor_grey := 0.35
## What stands in the room when the scene is run by itself.
@export var demo := true

var player: Node3D
var camera_rig: AshCombatCamera
var selector: AshTargetSelector
var director: AshGruntDirector
var pool: AshEnemyPool
var floor_mesh: MeshInstance3D
var enemies: Array[Node] = []
## One line per thing that happens, in order: the smoke's determinism log.
var log: PackedStringArray = []
var ticks := 0
var _next_id := 100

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
	director = AshGruntDirector.new()
	add_child(director)
	pool = AshEnemyPool.new(self)
	player = PLAYER.instantiate() as Node3D
	add_child(player)
	camera_rig.bind_anchors(player.motor, null, 0.0)
	player.set_loadout(VeyrChapter.loadout())
	CharacterRegistry.apply_to(player, VeyrChapter.FIGHTER_ID, VeyrChapter.skin())
	player.configure_targeting(selector, camera_rig, enemies)
	if demo and get_tree().current_scene == self:
		var held := spawn("holder", Vector3(0.0, 0.0, -7.0))
		for x: float in [-3.0, 3.0]:
			spawn("puppet", Vector3(x, 0.0, -4.0)).set_holder(held)

func _physics_process(_delta: float) -> void:
	ticks += 1

## A pooled body of `kind`, placed, targeted and logged.
func spawn(kind: String, at: Vector3) -> Node3D:
	var body := pool.acquire(SCENES[kind]) as Node3D
	_next_id += 1
	body.setup(player, director, _next_id, ENEMY_LIMIT)
	body.unpark(at)
	if not body.died.is_connected(_on_died):
		body.died.connect(_on_died)
		for name: StringName in [&"went_slack", &"rose", &"cut"]:
			if body.has_signal(name):
				body.connect(name, _on_string.bind(String(name)))
	enemies.append(body)
	note("spawn %s %d" % [kind, _next_id])
	player.set_target_candidates(enemies)
	return body

func note(line: String) -> void:
	log.append("%d %s" % [ticks, line])

func _on_string(body: Node, what: String) -> void:
	note("%s %d" % [what, body.stable_id])

func _on_died(body: Node) -> void:
	note("died %d%s" % [body.stable_id, " quiet" if body.has_meta(AshBurster.SELF_BURST) else ""])
	if selector != null and enemies.has(body):
		selector.note_target_defeated(body.stable_id)
	enemies.erase(body)
	player.set_target_candidates(enemies)

## Back to an empty room with Kane as new.
func clear() -> void:
	for body: Node in enemies.duplicate():
		if is_instance_valid(body):
			(body.get("recycler") as Callable).call(body)
	enemies.clear()
	for child: Node in get_children():
		if child is AshCasterBolt:
			child.queue_free()
	player.set_target_candidates(enemies)
	player.reset_player()
	director = _fresh_director()
	log.clear()
	ticks = 0
	_next_id = 100

func _fresh_director() -> AshGruntDirector:
	director.queue_free()
	var next := AshGruntDirector.new()
	add_child(next)
	return next

## Stand Kane on the floor at `at`, looking along `facing`.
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
