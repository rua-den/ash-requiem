extends Node
## Kagari's room, for smokes and pictures: the real arena (player, camera, pool, director, souls, style, HUD) with its
## waves switched off, a raised floor, and the companion driven the way a route drives her. Add it to the tree, then
## await ready_room. It touches no save.

signal ready_room

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
## The raised floor: top surface at PLATFORM_Y.
const PLATFORM := Rect2(2.0, -11.5, 9.0, 8.0)
const PLATFORM_Y := 2.0

var arena: Node3D
var player: Node3D
var companion: AshCompanionKagari
var last_outcome := ""
var arrows_landed: Array[Vector3] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	arena = ARENA.instantiate() as Node3D
	add_child(arena)
	await get_tree().physics_frame
	arena.ready_ok = false  # no waves, no clock: only what the room spawns
	arena.director.max_attackers = 2
	player = arena.player
	_platform()
	companion = AshCompanionKagari.spawn(arena, Vector3(-2.0, 0.0, 1.0))
	companion.arrow_landed.connect(func(at: Vector3) -> void: arrows_landed.append(at))
	arena.souls.offer_to(companion)
	var stepper := Stepper.new()
	stepper.room = self
	stepper.process_physics_priority = -5  # where a route steps her: ahead of the bodies and their shots
	add_child(stepper)
	ready_room.emit()

## What the route does each tick.
class Stepper extends Node:
	var room: Node
	func _physics_process(delta: float) -> void:
		var companion: AshCompanionKagari = room.companion
		if companion.take_press():
			room.last_outcome = companion.command()
		companion.step(delta)

## Kane on the floor under `at` (its y is the floor), facing `facing`.
func place(at: Vector3, facing := Vector3.FORWARD) -> void:
	player.motor.global_position = at + Vector3.UP * AshPlayerAerial.STAND_HEIGHT
	player.motor.velocity = Vector3.ZERO
	player.motor.facing = AshGardenShape.flat_dir(facing)
	player.motor.reset_physics_interpolation()

## A pooled body at `at`; a raised one is told its floor, as the campaign does.
func spawn(scene: PackedScene, at: Vector3, still := false) -> Node3D:
	var body := arena._spawn_grunt(scene, at) as Node3D
	body.global_position = at
	if at.y != 0.0:
		body.set_meta(&"veyr_ground", at.y)
	else:
		body.remove_meta(&"veyr_ground")
	if still and &"practice_dummy" in body:
		body.set(&"practice_dummy", true)
	body.reset_physics_interpolation()
	return body

func sweep() -> void:
	for body: Node in arena.grunts.duplicate():
		body.remove_meta(&"veyr_ground")
		arena.despawn_enemy(body)
	for child: Node in arena.get_children():
		if child is AshCasterBolt:
			child.queue_free()

func _platform() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var size := Vector3(PLATFORM.size.x, PLATFORM_Y, PLATFORM.size.y)
	body.position = Vector3(PLATFORM.get_center().x, PLATFORM_Y * 0.5, PLATFORM.get_center().y)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.56, 0.52, 0.45)
	mat.roughness = 0.95
	mesh.material_override = mat
	body.add_child(mesh)
	arena.add_child(body)
