extends RefCounted
## The palm fight's numbers (times in simulation ticks, 60/s). The keeper's health lives in azrakar.tscn.
const SALT := 8
const PALM_DAMAGE := 14.95
## Rest before a pair starts to rise, and its way back after the blow.
const WAIT_LOW := 12
const WAIT_HIGH := 24
const RETURN := 22.0
## Mix-up one: the raised palms sometimes hang before they fall.
const HOVER_CHANCE := 0.35
const HOVER_LOW := 20
const HOVER_HIGH := 40
## Mix-up two: the same pair sometimes lifts again, takes a new aim and strikes a second time.
const FOLLOW_CHANCE := 0.35
const FOLLOW_LIFT := 34.0
