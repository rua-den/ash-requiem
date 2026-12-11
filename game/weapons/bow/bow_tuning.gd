class_name BowTuning
extends Resource
## Every number of the Ashen Longbow that is not a CombatAction payload. Edit bow_tuning.tres.

const DEFAULT_PATH := "res://game/weapons/bow/bow_tuning.tres"

static var _shared: BowTuning

static func shared() -> BowTuning:
	if _shared == null:
		_shared = load(DEFAULT_PATH) as BowTuning
		if _shared == null:
			_shared = BowTuning.new()
	return _shared

## action_id -> BowShotSpec
@export var shots: Dictionary = {}
## Payload of the close-range light bash (same seven keys as a CombatAction payload).
@export var bash_payload: Dictionary = {}
## Auto-aim point above a target's feet when it exposes no Hurtbox.
@export var chest_height_m := 0.9
## Where the arrow leaves the bow, relative to the body centre.
@export var muzzle_up_m := 0.3
@export var muzzle_forward_m := 0.7

## Multi-arrow volleys fan this fraction of their spread when a hard lock is held, so the lock converges them.
@export var lock_spread_scale := 0.25

func shot_for(action_id: StringName) -> BowShotSpec:
	return shots.get(action_id) as BowShotSpec
