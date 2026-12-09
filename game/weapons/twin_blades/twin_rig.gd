class_name TwinRig
extends WeaponRig
## Ember & Rime rig. The same script serves the fire blade (right hand, under Sword) and the ice blade
## (left hand, under OffhandMount). Emission nodes named "Sparks" / "Mist" are CPUParticles3D whose
## rate rises while an action is active.

var _glows: Array = []
var _flare := 0.0
var _time := 0.0
var _particles: Array[CPUParticles3D] = []

func _ready() -> void:
	_glows = RigGlow.collect(self)
	for node in find_children("*", "CPUParticles3D", true, false):
		_particles.append(node as CPUParticles3D)

func on_unequipped() -> void:
	_flare = 0.0
	RigGlow.set_mult(_glows, 1.0)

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
	RigGlow.set_mult(_glows, 1.0 + _flare + 0.06 * sin(_time * 6.0))
	for p in _particles:
		p.speed_scale = move_toward(p.speed_scale, 1.0, delta * 2.0)
