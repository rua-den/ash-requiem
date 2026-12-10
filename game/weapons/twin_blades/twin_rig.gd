class_name TwinRig
extends WeaponRig
## Ember & Rime rig. The same script serves the fire blade (right hand, under Sword) and the ice blade
## (left hand, under OffhandMount). Emission nodes named "Sparks" / "Mist" are CPUParticles3D whose
## rate rises while an action is active.

## CC0 Quaternius daggers (see game/weapons/third_party/): Ember is the fire blade, Rime the ice blade.
const DAGGER_DIR := "res://game/weapons/third_party/quaternius_medieval_weapons/"
const EMBER_SPEC := {
	"mesh": DAGGER_DIR + "Dagger_2.obj",
	"grip_y": -0.1,
	"tip_y": 2.43,
	"length": 0.85,
	"roll": 0.0,
	"girth": 1.6,
	"width": 1.35,
	"thick": 1.6,
	"rim_power": 4.0,
	"edge_dark": 0.6,
	"metallic": 0.35,
	"offset": Vector3(0.06, 0.0, 0.0),
	"steel": Color(0.66, 0.54, 0.5),
	"rim": Color(1.0, 0.45, 0.1),
	"heat": Color(1.0, 0.3, 0.04),
	"heat_amount": 1.1,
	"rim_strength": 1.0,
	"accent": Color(0.4, 0.17, 0.05),
	"wood": Color(0.1, 0.05, 0.04),
}
const RIME_SPEC := {
	"mesh": DAGGER_DIR + "Dagger.obj",
	"grip_y": -0.1,
	"tip_y": 2.03,
	"length": 0.8,
	"roll": 0.0,
	"girth": 1.6,
	"width": 1.35,
	"thick": 1.6,
	"rim_power": 4.0,
	"edge_dark": 0.6,
	"metallic": 0.35,
	"offset": Vector3(0.06, 0.0, 0.0),
	"steel": Color(0.55, 0.68, 0.8),
	"rim": Color(0.45, 0.85, 1.0),
	"heat": Color(0.4, 0.8, 1.0),
	"heat_amount": 0.9,
	"rim_strength": 1.1,
	"accent": Color(0.2, 0.3, 0.42),
	"wood": Color(0.06, 0.08, 0.12),
}
const TRAIL_BASE_X := 0.3

var _glows: Array = []
var _flare := 0.0
var _time := 0.0
var _particles: Array[CPUParticles3D] = []

func _ready() -> void:
	for container in find_children("Blade", "Node3D", true, false):
		if not container is MeshInstance3D:
			_swap_blade(container as Node3D)
	_glows = RigGlow.collect(self)
	for node in find_children("*", "CPUParticles3D", true, false):
		_particles.append(node as CPUParticles3D)

## Replaces the procedural meshes under one Blade container with the dagger model; markers and particles stay.
func _swap_blade(container: Node3D) -> void:
	var rel := String(get_path_to(container))
	var ice := rel.contains("Ice") or rel.contains("LHand")
	for child in container.get_children():
		if child is MeshInstance3D:
			container.remove_child(child)
			child.queue_free()
	var model := AshWeaponModel.build(RIME_SPEC if ice else EMBER_SPEC)
	container.add_child(model)
	var tip_x := (model.get_node("Tip") as Node3D).position.x
	for pair in [["TrailBase", TRAIL_BASE_X], ["TrailTip", tip_x], ["Sparks", tip_x * 0.5], ["Mist", tip_x * 0.5]]:
		var node := container.get_node_or_null(String(pair[0])) as Node3D
		if node != null:
			node.position.x = float(pair[1])
	for emitter in container.find_children("*", "CPUParticles3D", false, false):
		(emitter as CPUParticles3D).emission_box_extents.x = tip_x * 0.4

func on_unequipped() -> void:
	_flare = 0.0
	RigGlow.set_mult(_glows, 1.0)
	AshWeaponModel.set_energy(self, 1.0)

func on_action(_action_id: StringName, phase: String, _elapsed: float) -> void:
	if phase == "active":
		_flare = maxf(_flare, 0.5)
		for p in _particles:
			p.speed_scale = 1.8

func on_hit(_event: Dictionary) -> void:
	_flare = 1.2

func on_issen(_kind: String) -> void:
	_flare = 2.2

func _process(delta: float) -> void:
	_time += delta
	_flare = maxf(_flare - delta * 4.0, 0.0)
	var glow := 1.0 + _flare + 0.06 * sin(_time * 6.0)
	RigGlow.set_mult(_glows, glow)
	AshWeaponModel.set_energy(self, glow)
	for p in _particles:
		p.speed_scale = move_toward(p.speed_scale, 1.0, delta * 2.0)
