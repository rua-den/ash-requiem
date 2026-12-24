class_name AshBossFx
extends RefCounted
## What the two bosses' blows look like once they have landed. Varkhan: forge, iron, embers, heavy cracks. Kagari:
## lash, gold light, motes stopped in the air. Called on the strike itself, after it has resolved; the warnings are
## theirs alone, so nothing here is red, lingers as an outline, or reaches past the area that was struck.

const HOT := Color(1.0, 0.55, 0.16)
const WHITE_HOT := Color(1.0, 0.82, 0.5)
const IRON := Color(0.13, 0.11, 0.12)
const GOLD := Color(1.0, 0.8, 0.34)
const LIGHT := Color(1.0, 0.96, 0.82)
## The brush colours of a hot iron edge and of her light.
const FORGE := {&"edge": WHITE_HOT, &"ink": Color(0.05, 0.035, 0.035), &"bleed": Color(0.75, 0.24, 0.02), &"boost": 1.6, &"ink_width": 1.35}
const TIME := {&"edge": LIGHT, &"ink": Color(0.42, 0.26, 0.04), &"bleed": Color(0.95, 0.66, 0.14), &"boost": 1.6, &"ink_width": 0.8, &"weight": 1.5}

# ---- Varkhan ---------------------------------------------------------------

## The blade comes down on stone: a cleft of hot iron at `at` (floor).
static func cleave(pool: AshFxPool, at: Vector3, forward: Vector3, heavy: bool) -> void:
	pool.stroke(at + Vector3(0, 1.3, 0), PI * 0.5 + 0.22, 4.6 if heavy else 3.6, 0.95 if heavy else 0.65, 0.28, 0.0, FORGE)
	_impact(pool, at, 2.3 if heavy else 1.5, forward)

## His rush ends in the floor.
static func charge(pool: AshFxPool, at: Vector3, forward: Vector3) -> void:
	_impact(pool, at, 2.4, forward)
	pool.ring(at + Vector3(0, 0.07, 0), 2.4, 0.34, false, {&"edge": HOT, &"ink": IRON, &"width": 0.14})
	pool.burst(&"ash", at + Vector3(0, 0.4, 0), -forward, 50.0, 12.0, Color(0.1, 0.075, 0.07, 0.9))

## The bell: a forge wave from his feet to the edge of what he swept.
static func bell(pool: AshFxPool, at: Vector3, radius: float) -> void:
	pool.ring(at + Vector3(0, 0.09, 0), radius * 1.04, 0.42, false, {&"edge": HOT, &"ink": IRON, &"width": 0.15, &"boost": 1.5})
	pool.ring(at + Vector3(0, 0.11, 0), radius * 0.7, 0.34, false, {&"edge": WHITE_HOT, &"width": 0.08}, 0.05)
	pool.crack(at, radius * 0.75, 1.3)
	for k in 4:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 4.0 + 0.6)
		pool.burst(&"debris" if k % 2 == 0 else &"motes", at + ray * radius * 0.6 + Vector3(0, 0.2, 0), Vector3.UP + ray, 40.0, 7.0, IRON if k % 2 == 0 else HOT)

## The foundry slam: the floor splits along the middle of the fan and the forge breathes out of it.
static func slam(pool: AshFxPool, at: Vector3, heading: Vector3, reach: float) -> void:
	pool.stroke(at + heading * 1.6 + Vector3(0, 1.7, 0), PI * 0.5 - 0.15, 6.0, 1.4, 0.34, 0.0, FORGE)
	for k in 3:
		var p := at + heading * reach * (0.25 + 0.27 * k)
		pool.crack(p, 1.4 + 0.35 * k, 1.8)
		pool.burst(&"motes", p + Vector3(0, 0.2, 0), Vector3.UP, 30.0, 4.5 + k, HOT)
	_impact(pool, at + heading * reach * 0.45, 2.0, heading)
	pool.ring(at + heading * reach * 0.45 + Vector3(0, 0.08, 0), reach * 0.5, 0.36, false, {&"edge": HOT, &"ink": IRON, &"width": 0.13})

## A foundry channel goes hot: hammer blows of light down its length. `along` is the long axis, `length` metres.
static func forge_channel(pool: AshFxPool, centre: Vector3, along: Vector3, length: float) -> void:
	for k in 3:
		var p := centre + along * length * (k - 1) * 0.3
		pool.stroke(p + Vector3(0, 1.7, 0), -PI * 0.5 + 0.08 * (k - 1), 3.8, 0.55, 0.3, 0.04 * k, FORGE)
		pool.crack(p, 1.3, 1.2)
		pool.burst(&"needles", p + Vector3(0, 0.2, 0), Vector3.UP, 55.0, 10.0, HOT)
		pool.burst(&"motes", p + Vector3(0, 0.2, 0), Vector3.UP, 25.0, 4.0, WHITE_HOT)

static func _impact(pool: AshFxPool, at: Vector3, radius: float, forward: Vector3) -> void:
	pool.crack(at, radius, 1.6)
	pool.crown(at + Vector3(0, 0.45, 0), radius * 1.35, 0.2, HOT, 13.0)
	pool.burst(&"needles", at + Vector3(0, 0.3, 0), forward + Vector3.UP, 70.0, 13.0, HOT)
	pool.burst(&"debris", at + Vector3(0, 0.15, 0), Vector3.UP + forward * 0.4, 45.0, 8.0, IRON)

# ---- Kagari ----------------------------------------------------------------

## Her low sweep has passed: one lash of light along its outer edge, and sparks of time left standing in the air.
## `mirrored` runs it the other way (the return).
static func lash(pool: AshFxPool, at: Vector3, facing: Vector3, inner: float, outer: float, degrees: float, mirrored: bool) -> void:
	pool.lash(at + Vector3(0, 0.45, 0), facing, lerpf(inner, outer, 0.62), outer, degrees, mirrored, 0.3, TIME)
	pool.lash(at + Vector3(0, 0.2, 0), facing, inner, lerpf(inner, outer, 0.5), degrees, mirrored, 0.24, TIME)
	for k in 4:
		var ray := facing.rotated(Vector3.UP, deg_to_rad(degrees) * (k / 3.0 - 0.5) * 0.85)
		pool.burst(&"frozen", at + ray * outer * 0.82 + Vector3(0, 0.6, 0), ray, 70.0, 2.4, GOLD)
	var tip := facing.rotated(Vector3.UP, deg_to_rad(degrees) * (-0.45 if mirrored else 0.45))
	pool.crown(at + tip * outer * 0.93 + Vector3(0, 0.5, 0), 2.0, 0.22, GOLD, 9.0)

## Point blank: time bursts outward from her all round. A full turn, unlike any sweep.
static func point_blank(pool: AshFxPool, at: Vector3, radius: float) -> void:
	for k in 3:
		pool.lash(at + Vector3(0, 0.35 + 0.2 * k, 0), Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 3.0), radius * 0.55, radius, 115.0, false, 0.3, TIME)
	pool.crown(at + Vector3(0, 1.0, 0), radius * 1.6, 0.24, LIGHT, 22.0)
	pool.ring(at + Vector3(0, 0.08, 0), radius, 0.36, false, {&"edge": LIGHT, &"ink": Color(0.3, 0.17, 0.04), &"width": 0.1})
	pool.burst(&"needles", at + Vector3(0, 0.8, 0), Vector3.UP, 110.0, 14.0, GOLD)
	pool.burst(&"frozen", at + Vector3(0, 0.9, 0), Vector3.UP, 120.0, radius * 3.0, LIGHT)

## An arrow leaves her nock.
static func loose(pool: AshFxPool, at: Vector3, direction: Vector3) -> void:
	pool.crown(at, 1.4, 0.18, GOLD, 8.0)
	pool.burst(&"needles", at, direction, 16.0, 12.0, LIGHT)
