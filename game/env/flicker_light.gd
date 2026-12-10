class_name AshFlickerLight
extends OmniLight3D
## Brazier light with cheap layered-sine flicker. No shadows, no allocations per frame.

var base_energy := 2.0
var amount := 0.18
var _seed := 0.0

func _ready() -> void:
	_seed = randf() * 100.0
	base_energy = light_energy

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var f := sin(t * 11.0) * 0.5 + sin(t * 7.3 + 1.3) * 0.3 + sin(t * 19.1) * 0.2
	light_energy = base_energy * (1.0 + f * amount)
