extends RefCounted
## Malachar's numbers (times in simulation ticks, 60/s). Health lives in malachar.tscn and crown_receiver.gd.
const SALT := 9
const WARD_SALT := 10
## Over the stock elite and the authored hazards.
const DAMAGE := 1.15
## Over the elite's recovery and patience.
const GAP := 0.75
## Mix-up one: a blade sometimes waits at the top before it falls.
const HOLD_CHANCE := 0.4
const HOLD_LOW := 18
const HOLD_HIGH := 36
## Mix-up two: a sweep or a lunge is sometimes followed at once by another attack, with its own full windup.
const FOLLOW_CHANCE := 0.35
const FOLLOW_LUNGE_OVER := 3.5
## Wings phase (the volley's length stays the ward's own): the backdraft's beat and the feather's start.
const PRESS_LOW := 50
const PRESS_HIGH := 68
const STONE_WAIT_LOW := 8
const STONE_WAIT_HIGH := 28
## Wings mix-up: a second feather sometimes drops where Kane stands later in the volley.
const LATE_CHANCE := 0.4
const LATE_LOW := 55
const LATE_HIGH := 100
