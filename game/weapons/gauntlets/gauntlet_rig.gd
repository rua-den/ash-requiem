class_name GauntletRig
extends WeaponRig
## Radiant Fists rig (used for the right-hand fist under Sword and for the offhand fist + greaves
## under OffhandMount). Glow swells while a heavy is charging and flares on hit / issen.

const FLARE_DECAY := 5.0

var _glows: Array = []
var _charge := 0.0
var _flare := 0.0
var _time := 0.0

func _ready() -> void:
	_glows = RigGlow.collect(self)

func on_equipped(_player: Node) -> void:
	visible = true

func on_unequipped() -> void:
	_charge = 0.0
	_flare = 0.0
	RigGlow.set_mult(_glows, 1.0)

func on_charge(level: int, ratio: float) -> void:
	_charge = clampf(ratio, 0.0, 1.0) * 0.8 + float(level) * 0.35

func on_action(action_id: StringName, phase: String, _elapsed: float) -> void:
	if phase == "active":
		_flare = maxf(_flare, 0.6)
	if String(action_id).begins_with("gauntlets_heavy") and phase != "neutral":
		_flare = maxf(_flare, 0.4)
	if phase == "neutral" or action_id == &"":
		_charge = 0.0

func on_hit(_event: Dictionary) -> void:
	_flare = 1.4

func on_issen(_kind: String) -> void:
	_flare = 2.5

func _process(delta: float) -> void:
	_time += delta
	_flare = maxf(_flare - delta * FLARE_DECAY, 0.0)
	RigGlow.set_mult(_glows, 1.0 + _charge + _flare + 0.08 * sin(_time * 5.0))
