extends RefCounted
## Chapter VI's required leg: the supply road in front of the forked roots, walked from z +61 down to the old back wall
## at z +5, now a gate. The knotted gate (cut two roots while the watch presses), the abandoned cart (two ration guards
## and a keg runner) and the fallen trunk (an elite and an assassin around it).

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const GUARD := preload("res://game/campaign/gharoth/art/ration_guard.tscn")
const BURSTER := preload("res://game/enemy/burster/burster.tscn")
const CHAIN := preload("res://game/enemy/chainbearer/chainbearer.tscn")
const ASSASSIN := preload("res://game/enemy/assassin/assassin.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

const FLOOR := Rect2(-8.0, 5.0, 16.0, 60.0)
const GATE_WIDTH := 16.3
const GATES: Array[float] = [45.0, 25.0, 5.2]
## Solid cover on the road: [centre, size]. The art module hides these boxes and dresses the same footprint.
const CART_COVER := [Vector3(-2.6, 0.6, 32.0), Vector3(1.7, 1.2, 2.4)]
const TRUNK_COVER := [Vector3(2.4, 0.75, 13.5), Vector3(4.2, 1.5, 1.2)]

## `cut` is the route's set of cut gate knots; the first step holds until both are in it.
static func plan(cut: Dictionary) -> Leg.Plan:
	var road := Leg.Plan.new()
	road.floors = [FLOOR]
	road.walls = [[Vector3(-8.15, 0.7, 35.1), Vector3(0.3, 1.4, 59.9)], [Vector3(8.15, 0.7, 35.1), Vector3(0.3, 1.4, 59.9)],
		[Vector3(0, 0.7, 65.2), Vector3(16.5, 1.4, 0.4)], CART_COVER, TRUNK_COVER]
	road.beyond = Rect2(-8.0, -6.0, 16.0, 10.0)

	var knots := Leg.Step.new()
	knots.spawn = Vector3(0, 0, 61.0)
	knots.wake = Rect2(-8.0, GATES[0], 16.0, 12.0)
	knots.foes = [[CHAIN, Vector3(0, 0, 49.0)], [GRUNT, Vector3(-4.5, 0, 50.0)], [GRUNT, Vector3(4.5, 0, 49.5)]]
	knots.until = func() -> bool: return cut.size() >= 2
	knots.gate = Vector3(0, 0, GATES[0])
	knots.gate_width = GATE_WIDTH
	knots.hint = "Two living roots hold the gate   ·   Cut both"
	knots.fight_hint = "Two living roots hold the gate   ·   Cut both while the watch presses"
	knots.defeat_tip = "Jump the chain's low sweep or step inside it. Cut one root, then turn back to the watch."

	var cart := Leg.Step.new()
	cart.spawn = Vector3(0, 0, 43.0)
	cart.wake = Rect2(-8.0, GATES[1], 16.0, 14.0)
	cart.foes = [[GUARD, Vector3(-4.2, 0, 29.5)], [GUARD, Vector3(2.6, 0, 30.0)], [BURSTER, Vector3(1.0, 0, 27.5)]]
	cart.gate = Vector3(0, 0, GATES[1])
	cart.gate_width = GATE_WIDTH
	cart.hint = "A supply cart was left on the road"
	cart.fight_hint = "The ration watch holds the cart   ·   Keep away from the keg"
	cart.defeat_tip = "Run from the keg once its fuse starts. The cart can stand between you and a guard."

	var trunk := Leg.Step.new()
	trunk.spawn = Vector3(0, 0, 23.0)
	trunk.wake = Rect2(-8.0, GATES[2], 16.0, 14.0)
	trunk.foes = [[ELITE, Vector3(-2.6, 0, 9.5)], [ASSASSIN, Vector3(3.6, 0, 9.0)]]
	trunk.gate = Vector3(0, 0, GATES[2])
	trunk.gate_width = GATE_WIDTH
	trunk.hint = "A fallen trunk lies across the road"
	trunk.fight_hint = "Break the big one's stance   ·   The knife circles behind the trunk"
	trunk.defeat_tip = "Dodge the wide sweep; it cannot be guarded. Face the knife before it lunges."

	road.steps = [knots, cart, trunk]
	return road
