extends RefCounted
## Chapter IV's required leg: the casting yard in front of the foundry entrance, walked from z +61 down to the old
## back wall at z +5, now a gate. Casting channels (read the ram), the casting floor (get around a guard) and the
## release sluice (two levers, each calling part of the watch).

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Lever := preload("res://game/campaign/legs/lever.gd")
const Hammer := preload("res://game/campaign/bragor/leg/casting_hammer.gd")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const BURSTER := preload("res://game/enemy/burster/burster.tscn")
const SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")

const FLOOR := Rect2(-8.0, 5.0, 16.0, 60.0)
## Channel centres (z) and depth. The second starts half a cycle late.
const CHANNELS := [55.0, 49.0]
const CHANNEL_DEPTH := 2.4
const CHANNEL_OFFSET := 72
const LEVERS := [Vector3(-6.2, 0, 16.0), Vector3(6.2, 0, 12.0)]
const GATE_WIDTH := 16.3

static func plan() -> Leg.Plan:
	var road := Leg.Plan.new()
	road.floors = [FLOOR]
	road.walls = [[Vector3(-8.15, 0.7, 35.1), Vector3(0.3, 1.4, 59.9)], [Vector3(8.15, 0.7, 35.1), Vector3(0.3, 1.4, 59.9)],
		[Vector3(0, 0.7, 65.2), Vector3(16.5, 1.4, 0.4)]]
	road.beyond = Rect2(-8.0, -6.0, 16.0, 10.0)

	var channels := Leg.Step.new()
	channels.spawn = Vector3(0, 0, 61.0)
	channels.goal = Rect2(-8.0, 40.0, 16.0, 6.5)
	for i: int in CHANNELS.size():
		channels.hazards.append(_channel.bind(CHANNELS[i], i * CHANNEL_OFFSET))
	channels.hint = "Drop rams work the casting channels   ·   Cross after the strike, or dodge through"
	channels.defeat_tip = "Each ram hauls up, falls, then lifts. Cross while it lifts, or dodge through the fall."

	var watch := Leg.Step.new()
	watch.spawn = Vector3(0, 0, 44.0)
	watch.wake = Rect2(-8.0, 25.0, 16.0, 16.0)
	watch.foes = [[SHIELD, Vector3(0, 0, 32.0)], [GRUNT, Vector3(-4.5, 0, 30.5)], [GRUNT, Vector3(4.5, 0, 29.5)],
		[BURSTER, Vector3(-1.5, 0, 27.0)]]
	watch.gate = Vector3(0, 0, 25.0)
	watch.gate_width = GATE_WIDTH
	watch.hint = "The casting floor is held   ·   Break through the watch"
	watch.fight_hint = "The shield covers his front   ·   Let him bash, then strike, or get behind him"
	watch.defeat_tip = "The shield stops cuts from the front. Sidestep his bash, then strike. Run from the keg."

	var sluice := Leg.Step.new()
	sluice.spawn = Vector3(0, 0, 23.0)
	sluice.uses = [
		_lever(LEVERS[0], "WEST RELEASE", [[GRUNT, Vector3(-2.5, 0, 8.0)], [GRUNT, Vector3(2.0, 0, 22.0)]]),
		_lever(LEVERS[1], "EAST RELEASE", [[CASTER, Vector3(-5.5, 0, 8.0)], [GRUNT, Vector3(0.5, 0, 10.5)]]),
	]
	sluice.gate = Vector3(0, 0, 5.2)
	sluice.gate_width = GATE_WIDTH
	sluice.hint = "Two release levers hold the foundry gate   ·   Pull them in either order"
	sluice.fight_hint = "The release calls the watch   ·   Clear them before the next lever"
	sluice.defeat_tip = "Reach the caster first; his bolts need room. Pull the second lever only when ready."

	road.steps = [channels, watch, sluice]
	return road

static func _lever(at: Vector3, title: String, foes: Array) -> Leg.Use:
	var use := Leg.Use.new()
	use.at = at
	use.prompt = "%s   ·   Pull the release lever"
	use.foes = foes
	use.prop = func(host: Node3D) -> Node3D:
		return Lever.make(host, at, title, Color("#464252"), Color("#c79a6a"), Color("#8fe0c8"))
	return use

static func _channel(host: Node3D, player: Node, z: float, offset: int) -> Node:
	var ram := Hammer.new()
	ram.name = "DropRam%d" % int(z)
	ram.offset_ticks = offset
	host.add_child(ram)
	ram.configure(player, Vector3(0, 0, z), Vector2(FLOOR.size.x, CHANNEL_DEPTH))
	return ram
