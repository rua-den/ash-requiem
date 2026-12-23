class_name AshGardenClock
extends RefCounted
## The Garden clock: logical ticks are `delta * 60`, never a count of physics frames. True Issen's time_scale 0.25 keeps
## every physics tick and shrinks `delta`, so a Garden timer then advances a quarter tick per frame. Pause stops the
## physics callbacks, so nothing advances. Nothing here reads or writes Engine.time_scale.

const PER_SECOND := 60.0
## Slack for the float sum of many `delta * 60` terms.
const EPSILON := 0.001

static func ticks(delta: float) -> float:
	return delta * PER_SECOND

static func reached(age_ticks: float, limit_ticks: float) -> bool:
	return age_ticks >= limit_ticks - EPSILON
