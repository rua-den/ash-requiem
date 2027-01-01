extends RefCounted
## Chapter VII's required leg: the street of dead lamps in front of the lamp hall, walked from z +61 down to the old
## back wall at z +5, now a gate. Three dark lamps (only one shadow presses a true heel; a wrong lamp calls the
## watch), the column alley (spear and bolts) and the lamp square (three lamps between two waves).

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Lamp := preload("res://game/campaign/nocthar/art/street_lamp.gd")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const LANCER := preload("res://game/enemy/lancer/lancer.tscn")
const BURSTER := preload("res://game/enemy/burster/burster.tscn")

const FLOOR := Rect2(-8.0, 5.0, 16.0, 60.0)
## Step 1, west to east. Only one shadow, the run's true_lamp(), carries the heel and the dust.
const DARK_LAMPS := [Vector3(-4.8, 0, 52.0), Vector3(0.0, 0, 52.0), Vector3(4.8, 0, 52.0)]
## Step 2: whole columns on the far (-X) row, broken stumps on the camera side.
const COLUMNS := [Vector3(-2.7, 0, 39.0), Vector3(-2.7, 0, 34.5), Vector3(-2.7, 0, 30.0)]
const STUMPS := [Vector3(2.7, 0, 39.0), Vector3(2.7, 0, 34.5), Vector3(2.7, 0, 30.0)]
const COLUMN_SIZE := Vector3(0.7, 2.8, 0.85)
const STUMP_SIZE := Vector3(0.7, 1.3, 0.85)
## Step 3.
const SQUARE_LAMPS := [Vector3(-5.5, 0, 17.0), Vector3(5.5, 0, 13.5), Vector3(-2.5, 0, 8.5)]
const GATE_Z := [45.0, 25.0, 5.2]
const GATE_WIDTH := 16.3

static func true_lamp() -> int:
	return NoctharChapter.lamp_roll() % DARK_LAMPS.size()

static func plan() -> Leg.Plan:
	var road := Leg.Plan.new()
	road.floors = [FLOOR]
	road.walls = [[Vector3(-8.15, 0.7, 35.1), Vector3(0.3, 1.4, 59.9)], [Vector3(8.15, 0.7, 35.1), Vector3(0.3, 1.4, 59.9)],
		[Vector3(0, 0.7, 65.2), Vector3(16.5, 1.4, 0.4)]]
	for at: Vector3 in COLUMNS:
		road.walls.append([at + Vector3.UP * COLUMN_SIZE.y * 0.5, COLUMN_SIZE])
	for at: Vector3 in STUMPS:
		road.walls.append([at + Vector3.UP * STUMP_SIZE.y * 0.5, STUMP_SIZE])
	road.beyond = Rect2(-8.0, -6.0, 16.0, 10.0)

	var dark := Leg.Step.new()
	dark.spawn = Vector3(0, 0, 61.0)
	# The watch each wrong lamp calls, west wrong lamp first.
	var calls := [[[GRUNT, Vector3(-3.5, 0, 47.0)], [GRUNT, Vector3(3.5, 0, 47.0)]],
		[[GRUNT, Vector3(-6.0, 0, 47.5)], [GRUNT, Vector3(1.0, 0, 47.0)]]]
	var heel := true_lamp()
	for i: int in DARK_LAMPS.size():
		var true_one := i == heel
		var use := _lamp(DARK_LAMPS[i], Lamp.Kind.HEEL if true_one else Lamp.Kind.SHADOW)
		use.required = true_one
		use.foes = [] if true_one else calls.pop_front()
		dark.uses.append(use)
	dark.gate = Vector3(0, 0, GATE_Z[0])
	dark.gate_width = GATE_WIDTH
	dark.hint = "Three dark lamps   ·   Only one shadow presses a heel into the dust"
	dark.fight_hint = "A wrong lamp calls the watch   ·   Clear them, then read the shadows again"
	dark.defeat_tip = "Light the lamp whose shadow leaves a heel print and dust. A wrong lamp calls two guards."

	var alley := Leg.Step.new()
	alley.spawn = Vector3(0, 0, 43.0)
	alley.wake = Rect2(-8.0, 27.0, 16.0, 11.0)
	alley.foes = [[LANCER, Vector3(0, 0, 29.0)], [CASTER, Vector3(4.8, 0, 27.0)]]
	alley.gate = Vector3(0, 0, GATE_Z[1])
	alley.gate_width = GATE_WIDTH
	alley.hint = "The column alley is watched   ·   Go through"
	alley.fight_hint = "Columns stop the bolts and the spear   ·   Step off the thrust, then close in"
	alley.defeat_tip = "Keep a column between you and the bolts. Step off the spear's line, then strike."

	var square := Leg.Step.new()
	square.spawn = Vector3(0, 0, 23.0)
	square.wake = Rect2(-8.0, 6.0, 16.0, 14.0)
	square.foes = [[BURSTER, Vector3(0.5, 0, 8.0)], [GRUNT, Vector3(-5.0, 0, 11.0)], [GRUNT, Vector3(3.5, 0, 9.0)]]
	for at: Vector3 in SQUARE_LAMPS:
		square.uses.append(_lamp(at, Lamp.Kind.PLAIN))
	# The second wave: its keg runner starts well away from all three lamps, so the last pull is never under it.
	square.after = [[GRUNT, Vector3(-6.0, 0, 11.0)], [GRUNT, Vector3(6.0, 0, 7.5)], [BURSTER, Vector3(5.5, 0, 21.0)]]
	square.gate = Vector3(0, 0, GATE_Z[2])
	square.gate_width = GATE_WIDTH
	square.hint = "Three lamps hold the hall gate   ·   Light them all"
	square.fight_hint = "The keg runner bursts   ·   Step clear of it, then finish the guards"
	square.defeat_tip = "Back away when the keg is lit, then take the guards one at a time."

	road.steps = [dark, alley, square]
	return road

static func _lamp(at: Vector3, kind: int) -> Leg.Use:
	var use := Leg.Use.new()
	use.at = at
	use.prompt = "%s   ·   Light this lamp"
	use.prop = func(host: Node3D) -> Node3D:
		return Lamp.make(host, at, kind)
	return use
