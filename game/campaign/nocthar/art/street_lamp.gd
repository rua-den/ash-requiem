extends Node3D
## A street lamp of chapter VII's leg. PLAIN lamps simply light. In the dark-lamp read all three throw the same long
## shadow toward the road; only HEEL's has a planted print with dust pushing off it. Lighting a SHADOW lamp finds
## nothing there: the shadow goes and the glass stays cold. Presentation only; required_leg.gd owns the pull.

enum Kind { PLAIN, HEEL, SHADOW }

const Archive := preload("res://game/campaign/nocthar/art/archive_kit.gd")
const Floor := preload("res://game/campaign/nocthar/route/vault_floor.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const SHADE := Color("28252e")
const DUST := Color("e2d3b4")
const COLD_GLASS := Color("37404c")
const LIT_ENERGY := 2.6
const CHIPS := 8
## How far the print and its dust reach along the shadow.
const PRINT_AT := Vector3(0.22, 0.0, 0.8)

var kind := Kind.PLAIN
var _pane: MeshInstance3D
var _light: OmniLight3D
var _shade: Node3D
var _chips: Array[MeshInstance3D] = []
var _time := 0.0
var _cold: StandardMaterial3D
var _warm: StandardMaterial3D

static func make(parent: Node3D, at: Vector3, lamp_kind: int) -> Node3D:
	var lamp := (load("res://game/campaign/nocthar/art/street_lamp.gd") as GDScript).new() as Node3D
	lamp.name = "StreetLamp"
	lamp.position = at
	lamp.set("kind", lamp_kind)
	parent.add_child(lamp, true)
	lamp.call("_build")
	return lamp

func _build() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.0, 0.6)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.5
	body.add_child(shape)
	var batch := Batch.new()
	Archive._lantern(batch, Vector3.ZERO)
	batch.box(&"stone", Vector3(0, 0.03, 0), Vector3(0.95, 0.06, 0.95), Archive.SHALE)
	batch.commit(self, Archive._palette())
	_warm = Archive.amber()
	_warm.emission_energy_multiplier = 1.4
	_cold = StandardMaterial3D.new()
	_cold.albedo_color = COLD_GLASS
	_cold.roughness = 0.3
	_pane = Archive.moving_glass(self, Vector3.ZERO, _cold)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 1.9, 0)
	_light.light_color = Color("efba7f")
	_light.omni_range = 7.5
	_light.light_specular = 0.2
	_light.shadow_enabled = false
	add_child(_light)
	if kind != Kind.PLAIN:
		_build_shade()
	set_used(false)
	set_process(kind == Kind.HEEL)

## The same shadow under all three lamps; the print and the dust belong to one of them.
func _build_shade() -> void:
	_shade = Node3D.new()
	_shade.name = "Shadow"
	add_child(_shade)
	var flat := Floor.box(_shade, Vector3(0.22, 0.012, 1.35), Vector3(0.5, 0.012, 1.9), SHADE)
	flat.rotation.y = 0.2
	var head := Floor.box(_shade, Vector3(0.43, 0.013, 2.38), Vector3(0.66, 0.012, 0.42), SHADE)
	head.rotation.y = 0.2
	if kind != Kind.HEEL:
		return
	var print_mark := Node3D.new()
	print_mark.name = "HeelPrint"
	_shade.add_child(print_mark)
	print_mark.position = PRINT_AT
	print_mark.scale = Vector3(1.35, 1.2, 1.35)
	Floor.heel_marks(print_mark)
	for i: int in CHIPS:
		_chips.append(Floor.box(_shade, Vector3.ZERO, Vector3(0.13, 0.11, 0.13), DUST))
	_drift()

func _process(delta: float) -> void:
	_time += delta
	_drift()

## Dust pushed off both sides of the planted heel, over and over.
func _drift() -> void:
	for i: int in _chips.size():
		var t := fposmod(_time * 0.65 + float(i) / _chips.size(), 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		_chips[i].position = PRINT_AT + Vector3(side * (0.3 + t * 0.75), 0.07 + sin(t * PI) * 0.3, 0.3 + 0.16 * (i % 4) + t * 0.35)
		_chips[i].scale = Vector3.ONE * (1.0 - t * 0.6)

func set_used(on: bool) -> void:
	var lit := on and kind != Kind.SHADOW
	_pane.material_override = _warm if lit else _cold
	_light.light_energy = LIT_ENERGY if lit else 0.0
	if _shade != null:
		_shade.visible = not on
	if kind == Kind.HEEL:
		set_process(not on)
