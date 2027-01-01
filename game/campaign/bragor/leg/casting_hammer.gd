extends "res://game/campaign/veyr/logic/hammer_hazard.gd"
## Chapter I's hammer channel, worn by a foundry drop ram. Timing and damage are the parent's; the read here is the
## machine itself (the ram hauls up, falls, lifts again) over a permanent channel in the floor. No warning stripes.

const IDLE_Y := 2.5
const PEAK_Y := 3.6
const DOWN_Y := 0.3
const LIFT_TICKS := 22
const SHUDDER_TICKS := 14
const IRON := Color("#464252")
const BRASS := Color("#9c7a62")
const STEEL := Color("#92a5ac")
const CHANNEL := Color("#262228")
const HEAT := Color("#c9622c")

## Ticks before the first wind-up, so two channels do not strike together.
var offset_ticks := 0
var _ram: Node3D
var _glow: Node3D
var _struck := false

func configure(player: Node, origin: Vector3, size: Vector2) -> void:
	super.configure(player, origin, size)
	_build_rig(size)
	_pose()

func start_live() -> void:
	_demo = false
	_struck = false
	if offset_ticks > 0:
		_phase = Phase.COOL
		_ticks_left = offset_ticks
	else:
		_begin_warning()
	set_physics_process(true)

func stop() -> void:
	super.stop()
	_struck = false
	_pose()

func _begin_warning() -> void:
	super._begin_warning()
	_warning.hide()

func _physics_process(delta: float) -> void:
	var before := _phase
	super._physics_process(delta)
	_hot.hide()
	if before != Phase.HOT and _phase == Phase.HOT:
		_struck = true
		for x: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
			AshHitSpark.spawn(get_parent(), global_position + Vector3(x, 0.2, 0.0), Vector3.UP, HEAT, 8, 4.0, 0.14)
	_pose()

func _pose() -> void:
	if _ram == null:
		return
	var y := IDLE_Y
	match _phase:
		Phase.WARNING:
			var t := 1.0 - float(_ticks_left) / float(TUNING.live_warning_ticks)
			y = lerpf(IDLE_Y, PEAK_Y, smoothstep(0.0, 0.75, t))
			if _ticks_left <= SHUDDER_TICKS:
				y += 0.07 if _ticks_left % 4 < 2 else -0.07
		Phase.HOT:
			y = DOWN_Y
		Phase.COOL:
			if _struck:
				y = lerpf(DOWN_Y, IDLE_Y, clampf(float(TUNING.live_cooldown_ticks - _ticks_left) / LIFT_TICKS, 0.0, 1.0))
	_ram.position.y = y
	_glow.visible = _phase == Phase.HOT

## The channel is the hit rectangle and is always drawn. The posts stand outside the walkable floor.
func _build_rig(size: Vector2) -> void:
	var half := size.x * 0.5
	var deep := size.y * 0.5
	_solid(self, Vector3(0, 0.008, 0), Vector3(size.x, 0.012, size.y), CHANNEL)
	for side: float in [-1.0, 1.0]:
		_solid(self, Vector3(0, 0.035, side * deep), Vector3(size.x, 0.065, 0.14), STEEL.darkened(0.15))
	for i: int in 9:
		_solid(self, Vector3(-half + size.x * (i + 0.5) / 9.0, 0.02, 0), Vector3(0.09, 0.012, size.y - 0.3), IRON)
	for side: float in [-1.0, 1.0]:
		var x := side * (half + 0.55)
		_solid(self, Vector3(x, 2.2, 0), Vector3(0.34, 4.4, 0.5), IRON)
		_solid(self, Vector3(x, 4.5, 0), Vector3(0.6, 0.24, 0.8), BRASS)
		_solid(self, Vector3(x, 0.16, 0), Vector3(0.8, 0.32, 1.1), BRASS.darkened(0.25))
	_ram = Node3D.new()
	_ram.name = "DropRam"
	add_child(_ram)
	_solid(_ram, Vector3(0, 0.3, 0), Vector3(size.x - 0.2, 0.32, 0.5), IRON.lightened(0.06))
	_solid(_ram, Vector3(0, 0.49, 0), Vector3(size.x - 0.2, 0.07, 0.34), BRASS)
	for i: int in 6:
		var x := -half + size.x * (i + 0.5) / 6.0
		_solid(_ram, Vector3(x, 0.0, 0), Vector3(size.x / 6.0 - 0.5, 0.42, 1.05), IRON.darkened(0.12))
		_solid(_ram, Vector3(x, -0.24, 0), Vector3(size.x / 6.0 - 0.65, 0.08, 0.9), STEEL)
		_solid(_ram, Vector3(x, 0.24, 0), Vector3(0.42, 0.1, 1.12), BRASS.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		_solid(_ram, Vector3(side * (half + 0.3), 0.3, 0), Vector3(0.7, 0.44, 0.66), BRASS)
	_glow = Node3D.new()
	_glow.name = "StrikeHeat"
	add_child(_glow)
	for i: int in 9:
		_solid(_glow, Vector3(-half + size.x * i / 9.0 + size.x / 18.0, 0.032, 0),
			Vector3(size.x / 9.0 - 0.14, 0.012, size.y - 0.22), HEAT, true)
	_glow.hide()

func _solid(parent: Node3D, at: Vector3, size: Vector3, tint: Color, lit := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.3
	material.roughness = 0.75
	if lit:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.7
	part.material_override = material
	part.position = at
	parent.add_child(part)
