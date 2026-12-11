class_name AshChainIssenTuning
extends Resource
## Every number of Chain Issen (P5-F04). Edit chain_issen_tuning.tres, not defaults. All durations are sim ticks (60/s).

const DEFAULT_PATH := "res://game/player/chain_issen_tuning.tres"

static var _shared: AshChainIssenTuning

static func shared() -> AshChainIssenTuning:
	if _shared == null:
		_shared = load(DEFAULT_PATH) as AshChainIssenTuning
		if _shared == null:
			_shared = AshChainIssenTuning.new()
	return _shared

## Ticks after a completed Issen in which another Issen against a different attacker extends the chain.
@export var window_ticks := 42
## Chain length cap. Reaching it closes the window; the next Issen starts a new chain at 1.
@export var max_chain := 4
## Extra payload damage and posture per link beyond the first (0.25 = +25% each).
@export var payload_bonus_per_link := 0.25
