class_name VowSet
extends Resource
## Every Vow the player may take, and the run-wide limits for taking them.

const DEFAULT_PATH := "res://game/progression/skill_tree/data/vows.tres"

static var _shared: VowSet

static func shared() -> VowSet:
	if _shared == null:
		_shared = load(DEFAULT_PATH) as VowSet
		if _shared == null:
			_shared = VowSet.new()
	return _shared

@export var vows: Array[Vow] = []
@export var max_per_run := 3
## Total Cinder multiplier from Vows never exceeds this.
@export var multiplier_cap := 1.5

func find(vow_id: StringName) -> Vow:
	for vow in vows:
		if vow != null and vow.id == vow_id:
			return vow
	return null

## Resolves ids to Vows: unknown and duplicate ids dropped, at most `max_per_run`, stable order.
func pick(ids: Array) -> Array[Vow]:
	var out: Array[Vow] = []
	for raw in ids:
		var vow := find(StringName(raw))
		if vow != null and not out.has(vow) and out.size() < max_per_run:
			out.append(vow)
	return out

## Cinder multiplier of the picked Vows: 1 + sum of steps, capped.
func multiplier(picked: Array) -> float:
	var total := 1.0
	for vow: Vow in picked:
		total += vow.cinder_step
	return minf(total, multiplier_cap)
