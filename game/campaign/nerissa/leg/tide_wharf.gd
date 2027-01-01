extends RefCounted
## Chapter V's required leg: the drowned wharf in front of the black shore, walked from z +61 down to the old back wall
## at z +5, now the levee gate. The broken pier (get off the spear's line), the winch wharf (two anchor winches, each
## calling a caster and a guard from across the quay) and the levee gate (choose who falls first: the elite or its men).

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Winch := preload("res://game/campaign/nerissa/leg/anchor_winch.gd")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const LANCER := preload("res://game/enemy/lancer/lancer.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

## The narrow timber pier, then the stone quay as wide as the shore behind it.
const PIER := Rect2(-3.5, 42.0, 7.0, 23.0)
const QUAY := Rect2(-8.0, 5.0, 16.0, 37.0)
const WINCHES := [Vector3(-6.3, 0, 31.0), Vector3(6.3, 0, 26.0)]
const PIER_GATE_Z := 42.0
const QUAY_GATE_Z := 21.0
const LEVEE_GATE_Z := 5.2

static func plan() -> Leg.Plan:
	var road := Leg.Plan.new()
	road.floors = [PIER, QUAY]
	road.walls = [
		[Vector3(-3.65, 0.7, 53.6), Vector3(0.3, 1.4, 23.0)], [Vector3(3.65, 0.7, 53.6), Vector3(0.3, 1.4, 23.0)],
		[Vector3(0, 0.7, 65.2), Vector3(7.6, 1.4, 0.4)],
		[Vector3(-5.9, 0.7, 42.15), Vector3(4.8, 1.4, 0.3)], [Vector3(5.9, 0.7, 42.15), Vector3(4.8, 1.4, 0.3)],
		[Vector3(-8.15, 0.7, 23.65), Vector3(0.3, 1.4, 37.3)], [Vector3(8.15, 0.7, 23.65), Vector3(0.3, 1.4, 37.3)],
	]
	road.beyond = Rect2(-8.0, -6.0, 16.0, 10.0)

	var pier := Leg.Step.new()
	pier.spawn = Vector3(0, 0, 61.0)
	pier.wake = Rect2(-3.5, 42.3, 7.0, 12.7)
	pier.foes = [[LANCER, Vector3(0, 0, 44.5)], [GRUNT, Vector3(-1.6, 0, 49.0)], [GRUNT, Vector3(1.6, 0, 47.0)]]
	pier.gate = Vector3(0, 0, PIER_GATE_Z)
	pier.gate_width = 7.3
	pier.hint = "The broken pier is held   ·   Watch the spear before you close in"
	pier.fight_hint = "The spear thrusts down one line   ·   Step aside, then cut"
	pier.defeat_tip = "Sidestep the thrust instead of backing away, or get inside the spear head."

	var wharf := Leg.Step.new()
	wharf.spawn = Vector3(0, 0, 39.5)
	wharf.uses = [
		_winch(WINCHES[0], "WEST WINCH", [[CASTER, Vector3(5.5, 0, 24.0)], [GRUNT, Vector3(1.0, 0, 37.0)]]),
		_winch(WINCHES[1], "EAST WINCH", [[CASTER, Vector3(-5.5, 0, 37.0)], [GRUNT, Vector3(-1.0, 0, 23.5)]]),
	]
	wharf.gate = Vector3(0, 0, QUAY_GATE_Z)
	wharf.gate_width = 16.3
	wharf.hint = "Two anchor winches hold the wharf chain   ·   Turn them in either order"
	wharf.fight_hint = "The winch is heard   ·   Reach the caster before his bolts pin you"
	wharf.defeat_tip = "Close on the caster first; the guard follows you. Turn the second winch only when ready."

	var levee := Leg.Step.new()
	levee.spawn = Vector3(0, 0, 19.0)
	levee.wake = Rect2(-8.0, LEVEE_GATE_Z, 16.0, 11.3)
	levee.foes = [[ELITE, Vector3(0, 0, 8.5)], [GRUNT, Vector3(-4.5, 0, 10.5)], [GRUNT, Vector3(4.5, 0, 10.5)]]
	levee.gate = Vector3(0, 0, LEVEE_GATE_Z)
	levee.gate_width = 16.3
	levee.hint = "The levee gate is held   ·   Choose who falls first"
	levee.fight_hint = "The wide sweep cannot be guarded   ·   Back off, then answer"
	levee.defeat_tip = "Thin the guards around the captain. Dodge his wide sweep; it cannot be guarded."

	road.steps = [pier, wharf, levee]
	return road

static func _winch(at: Vector3, title: String, foes: Array) -> Leg.Use:
	var use := Leg.Use.new()
	use.at = at
	use.prompt = "%s   ·   Turn the anchor winch"
	use.foes = foes
	use.prop = func(host: Node3D) -> Node3D:
		return Winch.make(host, at, title)
	return use
