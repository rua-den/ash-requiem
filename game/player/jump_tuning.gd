class_name AshJumpTuning
extends Resource
## Every number of the dedicated jump. Edit jump_tuning.tres, not defaults. The air chain budget lives in AshAerialTuning.

const DEFAULT_PATH := "res://game/player/jump_tuning.tres"

static var _shared: AshJumpTuning

static func shared() -> AshJumpTuning:
	if _shared == null:
		_shared = load(DEFAULT_PATH) as AshJumpTuning
		if _shared == null:
			_shared = AshJumpTuning.new()
	return _shared

## Upward speed of a full (held) jump. Apex = v^2 / (2 * gravity).
@export var jump_velocity_mps := 8.5
## Releasing jump while rising faster than this cuts the rise to this speed (lower jump).
@export var release_cut_velocity_mps := 3.5
## A press this many ticks before landing / jump-ability still fires.
@export var buffer_ticks := 6
## Ticks after walking off a ledge in which a jump is still allowed.
@export var coyote_ticks := 5

## Downward gravity before a dedicated jump commits to any aerial action.
@export_range(0.25, 1.0, 0.05) var neutral_descent_gravity_scale := 1.0
