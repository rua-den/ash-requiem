class_name AshBossFx
extends RefCounted
## What the two bosses' blows look like once they have landed. Varkhan: forge, iron, embers, broken floor. Kagari:
## threads of gold and motes stopped in the air. Called on the strike itself, after it has resolved; the warnings are
## theirs alone, so nothing here is red, lingers as an outline, or reaches past the area that was struck.

const HOT := Color(1.0, 0.52, 0.14)
const WHITE_HOT := Color(1.0, 0.82, 0.52)
const IRON := Color(0.2, 0.16, 0.16)
const IRON_DUST := Color(0.36, 0.29, 0.27)
const GOLD := Color(0.98, 0.74, 0.3)
const LIGHT := Color(1.0, 0.95, 0.82)

# ---- Varkhan ---------------------------------------------------------------

## The blade comes down on stone: a cleft of hot iron at `at` (floor).
static func cleave(pool: AshFxPool, at: Vector3, forward: Vector3, heavy: bool) -> void:
	pool.begin()
	pool.cut(at + Vector3(0, 0.95, 0), PI * 0.5 + 0.38, 3.0 if heavy else 2.3, 0.75 if heavy else 0.55, 0.3, 0.34,
		0.0, WHITE_HOT, HOT, Color(0.1, 0.035, 0.015), Vector3(0.85, 1.0, 0.8))
	_impact(pool, at, 2.3 if heavy else 1.6, forward)

## His rush ends in the floor.
static func charge(pool: AshFxPool, at: Vector3, forward: Vector3) -> void:
	pool.begin()
	_impact(pool, at, 2.4, forward)
	pool.dust_ring(at, 2.4, 20, Color(IRON_DUST, 0.55), 0.95)
	for i in 3:
		pool.puff(at + Vector3(0, 0.5, 0), -forward.rotated(Vector3.UP, (i - 1) * 0.5) * 6.0, 0.6, 1.9, 0.9,
			Color(IRON, 0.55), at.y, 0.02 * i, 4.5)

## The bell: a forge wave from his feet to the edge of what he swept.
static func bell(pool: AshFxPool, at: Vector3, radius: float) -> void:
	pool.begin()
	pool.dust_ring(at, radius, 36, Color(IRON_DUST, 0.62), 1.15)
	pool.dust_ring(at, radius * 0.6, 16, Color(0.6, 0.33, 0.18, 0.42), 0.85, 0.08)
	pool.scorch(at, radius * 0.72, 2.4, 1.2)
	pool.chips(at, Vector3.UP, 70.0, 7.0, 14)
	pool.sparks(at + Vector3(0, 0.4, 0), Vector3.UP, 90.0, 11.0, 18, at.y, 0.5, HOT)
	pool.embers(at + Vector3(0, 0.3, 0), Vector3.UP, 90.0, 3.5, 28, at.y, 1.5, HOT, 0.6, 0.05, radius * 0.5)
	pool.flare(at + Vector3(0, 1.0, 0), HOT, 3.6, radius * 1.6, 0.55)
	pool.ripple(at + Vector3(0, 0.6, 0), radius * 2.1, 0.34, 1.0)

## The foundry slam: the floor splits along the middle of the fan and the forge breathes out of it.
static func slam(pool: AshFxPool, at: Vector3, heading: Vector3, reach: float) -> void:
	pool.begin()
	for k in 3:
		var p := at + heading * reach * (0.25 + 0.27 * k)
		var late := 0.045 * k
		pool.scorch(p, 1.3 + 0.35 * k, 2.6, 1.4, late)
		pool.embers(p + Vector3(0, 0.2, 0), Vector3.UP, 30.0, 4.5 + k, 9, at.y, 1.2, HOT, 0.7, late, 0.5)
		for side: float in [-1.0, 1.0]:
			var out := heading.rotated(Vector3.UP, side * 1.25)
			pool.puff(p + Vector3(0, 0.2, 0), out * (3.5 + k), 0.5, 1.6 + 0.3 * k, 0.95, Color(IRON_DUST, 0.55),
				at.y, late, 5.0)
	_impact(pool, at + heading * reach * 0.45, 2.0, heading)

## A foundry channel goes hot: hammer blows of light down its length. `along` is the long axis, `length` metres.
static func forge_channel(pool: AshFxPool, centre: Vector3, along: Vector3, length: float) -> void:
	pool.begin()
	for k in 3:
		var p := centre + along * length * (k - 1) * 0.3
		var late := 0.045 * k
		pool.glint(p + Vector3(0, 0.3, 0), 1.3, 0.1, HOT, 0.3 * k, late)
		pool.scorch(p, 1.25, 1.7, 1.5, late)
		pool.sparks(p + Vector3(0, 0.2, 0), Vector3.UP, 40.0, 11.0, 9, centre.y, 0.45, HOT, late)
		pool.embers(p + Vector3(0, 0.2, 0), Vector3.UP, 30.0, 3.5, 7, centre.y, 1.1, WHITE_HOT, 0.8, late, 0.3)
		pool.wisp(p + Vector3(0, 0.3, 0), Vector3(0, 2.6, 0), 0.5, 1.6, 0.9, Color(IRON, 0.55), centre.y, late, 2.5, 0.7)
	pool.flare(centre + Vector3(0, 0.8, 0), HOT, 3.0, length, 0.45)

static func _impact(pool: AshFxPool, at: Vector3, radius: float, forward: Vector3) -> void:
	pool.scorch(at, radius, 2.2, 1.25)
	pool.glint(at + Vector3(0, 0.45, 0), radius * 0.95, 0.11, HOT, 0.4)
	pool.sparks(at + Vector3(0, 0.3, 0), forward + Vector3.UP, 65.0, 12.0, 16, at.y, 0.5, HOT)
	pool.chips(at, Vector3.UP + forward * 0.4, 45.0, 7.0, 7)
	for i in 4:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + 0.4)
		pool.puff(at + ray * 0.3 + Vector3(0, 0.3, 0), ray * radius * 1.6 + Vector3(0, 1.0, 0), 0.45, radius * 0.85, 0.85,
			Color(IRON, 0.55), at.y, 0.02, 4.0)
	pool.embers(at + Vector3(0, 0.3, 0), Vector3.UP, 70.0, 3.0, 10, at.y, 1.1, HOT, 0.7, 0.05, 0.5)
	pool.flare(at + Vector3(0, 0.7, 0), HOT, 2.8, radius * 2.4, 0.36)

# ---- Kagari ----------------------------------------------------------------

## Her low sweep has passed: one lash of gold threads along its outer edge, and sparks of time left standing in the
## air. `mirrored` runs it the other way (the return).
static func lash(pool: AshFxPool, at: Vector3, facing: Vector3, inner: float, outer: float, degrees: float, mirrored: bool) -> void:
	pool.begin()
	pool.lash(at + Vector3(0, 0.45, 0), facing, lerpf(inner, outer, 0.42), outer, degrees, mirrored, 0.42)
	pool.lash(at + Vector3(0, 0.18, 0), facing, inner, lerpf(inner, outer, 0.62), degrees, mirrored, 0.34, 0.025, 0.55)
	for k in 5:
		var turn := deg_to_rad(degrees) * (k / 4.0 - 0.5) * 0.9
		var ray := facing.rotated(Vector3.UP, -turn if mirrored else turn)
		var when := 0.017 * k
		pool.embers(at + ray * outer * 0.86 + Vector3(0, 0.55, 0), ray, 70.0, 7.0, 4, at.y, 1.0, GOLD, 0.0, when, 0.15, 9.0, true)
		pool.puff(at + ray * outer * 0.8 + Vector3(0, 0.15, 0), ray * 2.4, 0.3, 1.0, 0.55, Color(AshFxPool.DUST, 0.38),
			at.y, when, 4.0)
	var tip := facing.rotated(Vector3.UP, deg_to_rad(degrees) * (-0.45 if mirrored else 0.45))
	pool.glint(at + tip * outer * 0.93 + Vector3(0, 0.5, 0), 1.7, 0.14, GOLD, 0.6, 0.07)
	pool.flare(at + facing * outer * 0.6 + Vector3(0, 0.8, 0), GOLD, 1.8, outer * 1.4, 0.3)

## Point blank: time bursts outward from her all round. A full turn, unlike any sweep.
static func point_blank(pool: AshFxPool, at: Vector3, radius: float) -> void:
	pool.begin()
	for k in 3:
		pool.lash(at + Vector3(0, 0.3 + 0.2 * k, 0), Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 3.0), radius * 0.45, radius,
			140.0, false, 0.42, 0.012 * k)
	pool.glint(at + Vector3(0, 1.0, 0), radius * 1.15, 0.15, LIGHT, 0.3)
	pool.dust_ring(at, radius, 20, Color(0.72, 0.58, 0.34, 0.42), 0.8)
	pool.sparks(at + Vector3(0, 0.8, 0), Vector3.UP, 110.0, 13.0, 18, at.y, 0.45, GOLD)
	pool.embers(at + Vector3(0, 0.9, 0), Vector3.UP, 120.0, radius * 7.0, 20, at.y, 1.0, LIGHT, 0.0, 0.0, 0.3, 9.0, true)
	pool.ripple(at + Vector3(0, 0.8, 0), radius * 2.3, 0.28, 1.0)
	pool.flare(at + Vector3(0, 1.0, 0), GOLD, 3.0, radius * 1.8, 0.34)

## An arrow leaves her nock.
static func loose(pool: AshFxPool, at: Vector3, direction: Vector3) -> void:
	pool.begin()
	pool.glint(at, 1.1, 0.1, GOLD, 0.5)
	pool.sparks(at, direction, 14.0, 10.0, 6, at.y - 1.3, 0.22, LIGHT, 0.0, 0.035)
	pool.wisp(at, -direction * 1.2, 0.3, 0.9, 0.4, Color(AshFxPool.DUST, 0.35), at.y - 1.3)
