extends RefCounted
## Fixed coordinates shared by the route, its visuals and the bot. X/Z are floor metres; high is a canopy target.
## The cart travels down the road, past the wheel feeder. Cutting a named root is handled by the encounter.

const WHEEL := &"wheel"
const FLANK := &"flank"
const HIGH := &"high"
const ROOTS := {
	WHEEL: Vector3(-1.0, 0.85, -40.0),
	FLANK: Vector3(3.0, 0.85, -45.0),
	HIGH: Vector3(-3.6, 3.0, -47.0),
}
const COMMAND_LEDGE := Vector3(-5.2, 0.0, -40.65)
const CART_START := Vector3(-2.0, 0.0, -34.0)
const CART_END := Vector3(-2.0, 0.0, -46.0)
const DEMO := Vector3(0.0, 0.0, -6.0)
const FIRST_CART := Vector3(0.0, 0.0, -19.0)
const BOSS_HOME := Vector3(0.0, 0.0, -50.0)
## Initial unimpeded pull duration at 60 simulation ticks/s; measure with a base-kit player, not wall time.
const CART_TICKS := 840

static func cart_point(progress: float) -> Vector3:
	if is_nan(progress):
		return CART_START
	return CART_START.lerp(CART_END, clampf(progress, 0.0, 1.0))
