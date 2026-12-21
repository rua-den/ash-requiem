class_name AshAnimTuning
extends RefCounted
## Data for the character animation polish pass (presentation only). Crossfade times between animator states, locomotion
## pace per clip, turn smoothing, lean, breathing and flinch numbers. Nothing here reads or writes combat state.

## Crossfade seconds, row = state we leave, column = state we enter. "*" is the fallback for a missing entry.
## Heroes stay between 0.06 s (attacks, dodge, hits: snappy) and 0.12 s (settling back to idle / landing).
const HERO := {
	&"*": {&"*": 0.10, &"attack": 0.06, &"dodge": 0.06, &"hit": 0.06, &"guard": 0.08, &"air": 0.08, &"land": 0.08, &"dead": 0.10},
	&"idle": {&"move": 0.10, &"guard": 0.08},
	&"move": {&"idle": 0.10, &"move": 0.10, &"guard": 0.08},
	&"attack": {&"attack": 0.06, &"idle": 0.10, &"move": 0.10, &"guard": 0.08, &"air": 0.08},
	&"guard": {&"idle": 0.08, &"move": 0.10, &"attack": 0.06, &"dodge": 0.06},
	&"dodge": {&"idle": 0.10, &"move": 0.10, &"attack": 0.06, &"guard": 0.08},
	&"air": {&"land": 0.06, &"idle": 0.10, &"move": 0.10, &"attack": 0.06},
	&"land": {&"idle": 0.12, &"move": 0.10, &"attack": 0.06, &"dodge": 0.06},
	&"hit": {&"idle": 0.12, &"move": 0.10, &"attack": 0.06, &"dodge": 0.06, &"guard": 0.08},
}

## Enemies: the windup blend is what removes the pop into the first frame of the attack clip.
const ENEMY := {
	&"*": {&"*": 0.12, &"attack": 0.10, &"hit": 0.06, &"dead": 0.10, &"air": 0.10},
	&"idle": {&"move": 0.12},
	&"move": {&"idle": 0.12, &"move": 0.12},
	&"attack": {&"attack": 0.08, &"idle": 0.12, &"move": 0.12, &"hit": 0.06},
	&"hit": {&"idle": 0.12, &"move": 0.12, &"attack": 0.10, &"hit": 0.05},
	&"getup": {&"idle": 0.14, &"move": 0.14},
}

## Speed (m/s at model scale 1, i.e. skeleton units) at which each locomotion clip plays at speed 1 without the planted foot
## sliding. Calibrated with the foot-slide metric in tests/playtest/anim_polish_smoke.gd (stance foot ground speed along the
## heading is 0 at the right value); the animator multiplies by the model scale. Quaternius clips are at scale 1.
const PACE := {
	"Walk": 1.0, "Jog_Fwd": 6.0,
	"Walking_A": 0.75, "Running_A": 3.43,
	"Walking_D_Skeletons": 0.52, "Walking_Backwards": 0.78, "Running_Strafe_Left": 3.16, "Running_Strafe_Right": 3.16,
}
const PACE_SCALE_MIN := 0.45
const PACE_SCALE_MAX := 1.7

## Body turn smoothing and lean (AshBodyPoise). The logical facing turns at 720 deg/s; the visual follows more softly.
const TURN_RATE_DEG := 540.0
const TURN_SETTLE_RATE_DEG := 960.0 # decay of the visual lag while attacking / dodging / guarding
const TURN_MAX_LAG_DEG := 80.0
const TURN_EASE := 16.0
const LEAN_ROLL := 0.010 # rad of roll per deg/s of yaw rate
const LEAN_ROLL_MAX := 0.16
const LEAN_PITCH := 0.012 # rad of forward lean per m/s
const LEAN_PITCH_MAX := 0.07
const LEAN_EASE := 10.0

## Idle breathing (spine chain pitch about the side axis, radians) and its fade.
const BREATH_AMPLITUDE := 0.016
const BREATH_HZ := 0.30
const BREATH_FADE := 4.0
## Leg locomotion override fade (weight per second) and the ground speed that counts as travelling during guard / attacks.
const LEG_FADE := 10.0
const LEG_FADE_OUT := 3.0
const LEG_MOVE_SPEED := 0.6
const LEG_ATTACK_SPEED := 1.5

## Hit flinch: additive spine/head kick. rise seconds to peak, decay time constant, radians at strength 1.
const FLINCH_RISE := 0.04
const FLINCH_DECAY := 0.09
const FLINCH_SPINE := 0.07
const FLINCH_HEAD := 0.12
const FLINCH_SIDE := 0.05

## Death easing: the clip slows to this speed over its last half so the body settles instead of stopping dead.
const DEATH_END_SPEED := 0.55

## Crossfade seconds for a state change, from the table `table`.
static func blend_seconds(table: Dictionary, from_kind: StringName, to_kind: StringName) -> float:
	var fallback: Dictionary = table[&"*"]
	var row: Dictionary = table.get(from_kind, fallback)
	if row.has(to_kind):
		return float(row[to_kind])
	if fallback.has(to_kind):
		return float(fallback[to_kind])
	return float(fallback[&"*"])

## Clip speed that keeps the feet on the ground at `speed` m/s.
static func pace_scale(clip: String, speed: float, fallback_pace: float, model_scale: float = 1.0) -> float:
	return clampf(speed / (float(PACE.get(clip, fallback_pace)) * model_scale), PACE_SCALE_MIN, PACE_SCALE_MAX)

## Two monotonic cubic segments cross the authored contact at the simulation
## contact time. A shared harmonic-mean tangent avoids the old hard speed
## change at contact; endpoints/strike fraction never move.
static func lab_attack_fraction(elapsed: float, contact: float, total: float, strike: float, end: float) -> float:
	var lead := strike / maxf(contact, 0.001)
	var tail := (end - strike) / maxf(total - contact, 0.001)
	var joined := 2.0 * lead * tail / maxf(lead + tail, 0.001)
	if elapsed <= contact:
		return _motion_segment(elapsed / maxf(contact, 0.001), 0.0, strike, lead * contact, joined * contact)
	var dt := maxf(total - contact, 0.001)
	return _motion_segment((elapsed - contact) / dt, strike, end, joined * dt, tail * dt)

static func _motion_segment(t: float, start: float, finish: float, tangent_a: float, tangent_b: float) -> float:
	t = clampf(t, 0.0, 1.0)
	var smooth := t * t * (3.0 - 2.0 * t)
	return lerpf(start, finish, smooth) + t * (1.0 - t) * (tangent_a * (1.0 - t) - tangent_b * t)
