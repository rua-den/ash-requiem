extends RefCounted
## Chapter VIII's required leg: the slope above the abyss road, walked from z +61 down to the road's old back wall
## at z +5, now a gate. Falling palms (read the prints and the gap between them), a held road (posture and range)
## and a broken relief (raise two fragments, then hold against what answers).

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const HandField := preload("res://game/campaign/azrakar/leg/hand_field.gd")
const Fragment := preload("res://game/campaign/azrakar/leg/relief_fragment.gd")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const CHAIN := preload("res://game/enemy/chainbearer/chainbearer.tscn")
const SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")

const FLOOR := Rect2(-8.0, 5.0, 16.0, 60.0)
## Where each pair of palms is centred, and the passage [west x, east x] the rubble banks leave beside it. The two
## passages are staggered so that no straight line through both is clear of a print.
const BANDS := [Vector3(0.0, 0.0, 54.0), Vector3(1.8, 0.0, 46.0)]
const PASSAGES := [Vector2(-3.4, 1.6), Vector2(-1.6, 3.4)]
## Rubble banks cover their band from this far ahead (toward +z) to this far behind its centre.
const BANK_AHEAD := 2.0
const BANK_BEHIND := 2.8
const BANK_HEIGHT := 1.8
## A broken stone closes the far end of the gap between a field's two prints: the gap is a place to wait, and the way
## on leads over a print. Depth (z), and how far behind the band's centre it stands.
const PLUG_DEPTH := 0.6
const PLUG_BEHIND := 2.5
const PLUG_HEIGHT := 1.1
## The second field starts half a cycle late.
const BAND_OFFSET := 75
## Standing stones along both edges (z), solid.
const SHELTERS := [60.0, 38.0, 30.0, 20.0, 9.0]
const FRAGMENTS := [Vector3(-5.6, 0, 17.0), Vector3(5.6, 0, 12.0)]
const GATE_WIDTH := 16.3

static func plan() -> Leg.Plan:
	var road := Leg.Plan.new()
	road.floors = [FLOOR]
	road.walls = [[Vector3(-8.18, 1.0, 35.1), Vector3(0.35, 2.0, 59.9)], [Vector3(8.18, 1.0, 35.1), Vector3(0.35, 2.0, 59.9)],
		[Vector3(0, 1.0, 65.2), Vector3(16.5, 2.0, 0.4)]]
	road.walls.append_array(banks())
	road.walls.append_array(plugs())
	for z: float in SHELTERS:
		for x: float in [-6.7, 6.7]:
			road.walls.append([Vector3(x, 1.1, z), Vector3(0.83, 2.2, 1.2)])
	road.beyond = Rect2(-8.0, -6.0, 16.0, 10.0)

	var palms := Leg.Step.new()
	palms.spawn = Vector3(0, 0, 61.0)
	palms.goal = Rect2(-8.0, 37.0, 16.0, 5.0)
	for i: int in BANDS.size():
		palms.hazards.append(_field.bind(BANDS[i], i * BAND_OFFSET, i))
	palms.hint = "Stone palms strike their carved prints   ·   Stand between them, cross as they lift, or dodge through"
	palms.defeat_tip = "Each palm falls on its carved print. Wait between the prints, then cross while the hands lift."

	var held := Leg.Step.new()
	held.spawn = Vector3(0, 0, 40.0)
	held.wake = Rect2(-8.0, 25.0, 16.0, 11.5)
	held.foes = [[ELITE, Vector3(0, 0, 29.5)], [CASTER, Vector3(-4.5, 0, 27.0)]]
	held.gate = Vector3(0, 0, 25.0)
	held.gate_width = GATE_WIDTH
	held.hint = "The road is held   ·   Break through"
	held.fight_hint = "Heavy cuts break his posture   ·   Dodge the ring sweep   ·   Do not leave the caster free"
	held.defeat_tip = "Dodge the ring sweep; it cannot be guarded. Reach the caster between the heavy blows."

	var relief := Leg.Step.new()
	relief.spawn = Vector3(0, 0, 22.0)
	relief.uses = [_fragment(FRAGMENTS[0], 0.5), _fragment(FRAGMENTS[1], 0.65)]
	relief.after = [[SHIELD, Vector3(0, 0, 8.0)], [CHAIN, Vector3(-3.5, 0, 21.0)], [GRUNT, Vector3(3.0, 0, 8.0)]]
	relief.gate = Vector3(0, 0, 5.2)
	relief.gate_width = GATE_WIDTH
	relief.hint = "Two relief fragments lie in the rubble   ·   Raise them both"
	relief.fight_hint = "The shield covers his front   ·   Let him bash, then strike   ·   Watch the chain behind you"
	relief.defeat_tip = "Sidestep the shield's bash, then strike. Move when the chain draws back."

	road.steps = [palms, held, relief]
	return road

## [[centre, size], ...] for the four rubble banks, west then east of each band.
static func banks() -> Array:
	var out: Array = []
	for i: int in BANDS.size():
		var z: float = BANDS[i].z - (BANK_BEHIND - BANK_AHEAD) * 0.5
		var depth := BANK_AHEAD + BANK_BEHIND
		for span: Vector2 in [Vector2(FLOOR.position.x, PASSAGES[i].x), Vector2(PASSAGES[i].y, FLOOR.end.x)]:
			out.append([Vector3((span.x + span.y) * 0.5, BANK_HEIGHT * 0.5, z), Vector3(span.y - span.x, BANK_HEIGHT, depth)])
	return out

## [[centre, size], ...] for the stone in each field's gap, as wide as the gap: Kane's body cannot pass it without
## standing on a print.
static func plugs() -> Array:
	var out: Array = []
	for band: Vector3 in BANDS:
		var west: float = HandField.Hands.pillar_print(band, 0)[0].x + HandField.Hands.PRINT_HALF
		var east: float = HandField.Hands.pillar_print(band, 1)[0].x - HandField.Hands.PRINT_HALF
		out.append([Vector3((west + east) * 0.5, PLUG_HEIGHT * 0.5, band.z - PLUG_BEHIND),
			Vector3(east - west, PLUG_HEIGHT, PLUG_DEPTH)])
	return out

static func _field(host: Node3D, player: Node, origin: Vector3, offset: int, index: int) -> Node:
	var field := HandField.new()
	field.name = "PalmField%d" % index
	field.offset_ticks = offset
	host.add_child(field)
	field.configure(player, origin, index)
	return field

static func _fragment(at: Vector3, yaw: float) -> Leg.Use:
	var use := Leg.Use.new()
	use.at = at
	use.prompt = "%s   ·   Raise the relief fragment"
	use.prop = func(host: Node3D) -> Node3D:
		return Fragment.make(host, at, yaw)
	return use
