extends RefCounted
## The keeper fight's numbers (times in simulation ticks, 60/s). The gallery lesson keeps its own slower light.
const SALT := 7
const HEALTH := 181.25
const KNIFE_DAMAGE := 16.1
## The dark between two lights.
const DIM := 30.0
## First knife: when it starts to rise after the relight, and how long it takes to fall.
const FIRST_LOW := 66
const FIRST_HIGH := 96
const WINDUP := 46.0
## Mix-up one: the raised blade sometimes waits before it falls.
const HOLD_CHANCE := 0.4
const HOLD_LOW := 16
const HOLD_HIGH := 34
## Mix-up two: a second, shorter knife sometimes follows.
const FOLLOW_CHANCE := 0.35
const FOLLOW_GAP := 14.0
const FOLLOW_WINDUP := 30.0
## Light left after the last knife.
const TAIL_LOW := 76
const TAIL_HIGH := 100
