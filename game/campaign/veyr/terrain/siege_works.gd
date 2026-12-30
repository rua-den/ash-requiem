extends RefCounted
## Batched silhouettes and spillways around Veyr's original combat decks.

const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const MATERIAL := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const SPILL := preload("res://game/campaign/veyr/terrain/works_spill.gdshader")
const WEIR_WOOD := preload("res://game/campaign/veyr/terrain/aqueduct_timber.gdshader")
const STONE := Color("71645a")
const SHALE := Color("464045")
const TIMBER := Color("584235")
const IRON := Color("51474a")
const RUST := Color("704638")
const BRONZE := Color("785638")
const VERDIGRIS := Color("4e5957")
const CLOTH := Color("782b34")
const LIP := Color("6e5442")
const Banks := preload("res://game/campaign/veyr/terrain/aqueduct_banks.gd")
const Cascade := preload("res://game/campaign/veyr/terrain/aqueduct_cascade.gd")
const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
const STONE_BIN := &"stone"
const LOW_BIN := &"base"
const WOOD_BIN := &"hedge"
const WEIR_IRON_BIN := &"winch"
const SPLIT_WOOD := Color("765644")
const WET_WOOD := Color("45352e")
const WEIR_RUST := Color("89523c")
const WEIR_METAL := Color("444348")


static func ashfield(parent: Node3D) -> void:
	var group: Node3D = _group(parent, "FallenWatchtower")
	group.position = Vector3(-4.0, 0, 0) # rolled into the fault left by the collapsed east shoulder
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 904
	var tower := Transform3D(Basis(Vector3.UP, 0.68) * Basis(Vector3.RIGHT, -0.30), Vector3(11.2, 1.35, -4.9))
	# Courses end at three different axial breaks; the open top exposes the interior.
	for course: int in 4:
		for block: int in 12:
			if (course == 3 and block in [0, 1, 2, 3, 11]) or (course == 2 and block in [1, 2]):
				continue
			var angle: float = TAU * (block + 0.44 * (course % 2)) / 12.0
			var depth: float = 1.04 + rng.randf_range(-0.08, 0.08)
			var rim := tower.translated_local(Vector3(0, 0, -1.52 + course * 1.05))
			var rock: Color = STONE.lerp(SHALE, rng.randf_range(0.04, 0.65))
			_segment(batch, rim, 1.47, 2.03 + rng.randf_range(-0.09, 0.13), angle, angle + TAU / 12.0 - 0.023, depth, rock)
	_ring(batch, tower.translated_local(Vector3(0, 0, -0.92)), 1.56, 2.13, 0.18, 12, SHALE)
	_ring(batch, tower.translated_local(Vector3(0, 0, 0.92)), 1.51, 2.10, 0.19, 12, STONE)
	for i: int in 16:
		var at := Vector3(rng.randf_range(8.25, 14.5), rng.randf_range(-0.54, -0.04), rng.randf_range(-10.2, -1.2))
		batch.clump(LOW_BIN, at, Vector3(0.55, 0.37, 0.45) * rng.randf_range(0.48, 1.53), STONE.lerp(SHALE, rng.randf()), rng)
	_banner(batch, Vector3(9.55, 2.8, -3.62), 0.75, 1.95)
	_commit(batch, group)


static func sluice_falls(parent: Node3D) -> void:
	var falls := Cascade.new()
	# Mouth centres match the intake and gallery fixtures.
	falls.add(Vector3(-23.06, -1.23, -46.17), Vector2(1.30, 0.16), 1.27, 0.27)
	falls.add(Vector3(-24.46, -1.07, -53.62), Vector2(1.39, 0.10), 1.40, 0.49)
	falls.add(Vector3(-25.77, -1.46, -75.64), Vector2(1.24, 0.20), 1.23, 0.75)
	falls.finish(parent, "AqueductSluiceFalls")


static func weir(parent: Node3D) -> void:
	var group: Node3D = _group(parent, "NorthWeirRepairs")
	var batch := Batch.new()
	_repaired_bridge(batch)
	_weir_truss(batch)
	_weir_hoist(batch)
	var rng := RandomNumberGenerator.new()
	rng.seed = 893
	_spalled_edge(batch, rng, Vector3(20.75, 7.42, -64.6), 1.0, 4)
	_spalled_edge(batch, rng, Vector3(20.74, 7.52, -76.5), 1.0, 8)
	_spalled_edge(batch, rng, Vector3(11.19, 7.43, -75.91), -1.0, 7)
	_banner(batch, Vector3(20.8, 9.43, -76.14), 0.68, 1.73)
	_banner(batch, Vector3(12.03, 9.18, -69.17), 0.56, 1.35)
	var wood := ShaderMaterial.new()
	wood.shader = WEIR_WOOD
	var stone := ShaderMaterial.new()
	stone.shader = MATERIAL
	stone.set_shader_parameter("damp", 0.43)
	var iron := ShaderMaterial.new()
	iron.shader = MATERIAL
	iron.set_shader_parameter("oxide", 0.54)
	batch.commit(group, {WOOD_BIN: wood, STONE_BIN: stone, WEIR_IRON_BIN: iron})
	var ravine: Node3D = _group(parent, "NorthWeirWaterworks")
	Banks.weir_ravine(ravine)
	var falls := Cascade.new()
	for z: float in [-64.25, -65.60, -69.86, -76.55, -78.20]:
		var lip: Vector4 = Sections.sample(Sections.WEIR, z)
		var at := Vector3(lip.x + lip.w * 0.5 + 0.54, lip.y - 0.98, z)
		falls.add(at, Vector2(1.22, sin(z) * 0.42), lerpf(0.98, 1.83, absf(cos(z))), absf(sin(z)), 0.69)
	for z: float in [-74.64, -76.56, -78.30]:
		var lip: Vector4 = Sections.sample(Sections.WEIR, z)
		var at := Vector3(lip.x - lip.w * 0.5 - 0.30, lip.y - 0.62, z)
		falls.add(at, Vector2(-3.26, -0.15), 1.78, absf(sin(z)), 0.82)
	# A broad, broken sheet leaves the transverse fracture directly below the repair.
	falls.add(Vector3(18.21, 6.47, -72.99), Vector2(2.02, -0.35), 1.72, 0.29, 0.57)
	falls.add(Vector3(18.06, 5.84, -71.74), Vector2(1.55, 0.03), 0.86, 0.53, 0.91)
	falls.finish(ravine, "BrokenDamOverflow")


static func _repaired_bridge(batch: Batch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 922
	var pale_plank := Color("9c7f6d")
	var damp_plank := Color("66584e")
	# Split planks span the fracture. Tapered approach boards run into the stone abutments.
	for index: int in 17:
		var z: float = -69.96 - index * 0.313
		var section: Vector4 = Sections.sample(Sections.WEIR, z)
		var span: float = minf(section.w * 0.5 - 0.16, 2.30)
		var approach: float = smoothstep(1.4, 2.65, absf(z + 72.5))
		var cut: float = rng.randf_range(-0.72, 0.72)
		var board: Color = pale_plank.lerp(damp_plank, rng.randf_range(0.07, 0.60))
		var y: float = section.y + 0.016
		var half_width: float = rng.randf_range(0.124, 0.144)
		var left: float = section.x - span + approach * rng.randf_range(0.36, 0.96)
		var right: float = section.x + span - approach * rng.randf_range(0.20, 0.73)
		_split_plank(batch, rng, y, z, left, section.x + cut, half_width, board)
		_split_plank(batch, rng, y, z, section.x + cut + 0.054, right, half_width, board.darkened(0.10))
	for side: float in [-1.0, 1.0]:
		var x: float = 16.0 + 1.86 * side
		# Long iron straps register in silhouette as they curl over the end grain.
		for z: float in [-70.38, -71.45, -72.66, -73.85, -74.86]:
			var y: float = Sections.sample(Sections.WEIR, z).y + 0.042
			var plate := Vector3(x, y, z)
			batch.box(WEIR_IRON_BIN, plate, Vector3(0.43, 0.058, 0.98), WEIR_RUST, rng.randf_range(-0.18, 0.13))
			for rivet: float in [-0.32, 0.32]:
				batch.box(WEIR_IRON_BIN, plate + Vector3(0, 0.048, rivet), Vector3(0.12, 0.059, 0.14), LIP.lightened(0.12), 0.31)
		# A few broken shoulder planks hang past the working deck, below the actor plane.
		for z: float in [-70.88, -71.20, -73.81, -74.16]:
			var edge: float = 16.0 + side * 2.18
			_split_plank(batch, rng, 7.91, z, edge - 0.15, edge + 0.15, 0.14, pale_plank)
			var stub := Vector3(edge, 7.93, z)
			_timber_beam(batch, stub, stub + Vector3(side * rng.randf_range(0.58, 0.87), -0.21, 0.08),
				Vector2(0.21, 0.28), SPLIT_WOOD.darkened(0.08))


static func _split_plank(batch: Batch, rng: RandomNumberGenerator, y: float, z: float,
		left: float, right: float, half_width: float, color: Color) -> void:
	var corners := PackedVector3Array()
	var near := Vector2(left + rng.randf_range(0.01, 0.16), right - rng.randf_range(0.01, 0.12))
	var far := Vector2(left + rng.randf_range(0.01, 0.12), right - rng.randf_range(0.01, 0.17))
	for height: float in [0.014, -0.15]:
		corners.append(Vector3(near.x, y + height, z + half_width))
		corners.append(Vector3(near.y, y + height, z + half_width * 0.92))
		corners.append(Vector3(far.y, y + height, z - half_width))
		corners.append(Vector3(far.x, y + height, z - half_width * 0.94))
	batch.prism(WOOD_BIN, corners, color)


static func _weir_truss(batch: Batch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9152
	for side: float in [-1.0, 1.0]:
		var x: float = 16.0 + side * 2.47
		var head := Vector3(x, 7.72, -70.65)
		var tail := Vector3(x, 7.72, -74.48)
		var low := Vector3(side * 0.24, -3.38, 0)
		_timber_beam(batch, head, tail, Vector2(0.45, 0.52), SPLIT_WOOD.darkened(0.19))
		_timber_beam(batch, head + low, tail + low, Vector2(0.31, 0.34), WET_WOOD)
		_timber_beam(batch, head + low * 0.92, tail, Vector2(0.32, 0.40), SPLIT_WOOD.darkened(0.22))
		_timber_beam(batch, tail + low, head, Vector2(0.25, 0.31), SPLIT_WOOD.darkened(0.38))
		for upper: Vector3 in [head, tail]:
			var y: float = Sections.sample(Sections.WEIR, upper.z).y
			var cap := Vector3(x - side * 0.22, y - 0.12, upper.z)
			var foot := upper + low + Vector3(side * 0.25, -0.70, 0)
			_timber_beam(batch, foot, cap, Vector2(0.52, 0.60), SPLIT_WOOD.darkened(0.30))
			for tier: int in 7:
				var center: Vector3 = foot + Vector3(side * 0.30, -0.28 - tier * 0.94, 0)
				var spread: float = 0.12 * tier
				batch.box(STONE_BIN, center, Vector3(0.91 + spread, 0.91, 1.07 + spread * 0.8),
					SHALE.lerp(STONE, rng.randf_range(0.15, 0.55)), rng.randf_range(-0.13, 0.13))
				if tier % 2 == 0:
					batch.clump(STONE_BIN, center + Vector3(side * 0.48, 0.34, rng.randf_range(-0.33, 0.33)),
						Vector3(0.49, 0.22, 0.52), SHALE, rng)
			for depth: float in [0.36, 1.21, 2.76]:
				var strap: Vector3 = upper + Vector3(side * depth * 0.054, -depth, 0)
				batch.box(WEIR_IRON_BIN, strap, Vector3(0.62, 0.26, 0.68), WEIR_RUST, 0.04)
				for bolt: float in [-0.20, 0.20]:
					batch.box(WEIR_IRON_BIN, strap + Vector3(side * 0.33, 0, bolt),
						Vector3(0.07, 0.12, 0.12), WEIR_METAL, 0.12)
		var gusset := head.lerp(tail, 0.5) + low * 0.49 + Vector3(side * 0.25, 0, 0)
		batch.box(WEIR_IRON_BIN, gusset, Vector3(0.18, 0.58, 0.81), WEIR_RUST, 0.12)
	for z: float in [-70.65, -71.89, -73.12, -74.48]:
		_timber_beam(batch, Vector3(13.19, 7.68, z), Vector3(18.81, 7.68, z),
			Vector2(0.31, 0.44), WET_WOOD)


static func _timber_beam(batch: Batch, from: Vector3, to: Vector3, section: Vector2, color: Color) -> void:
	var along: Vector3 = (to - from).normalized()
	var frame := Basis.looking_at(along, Vector3.BACK if absf(along.y) > 0.98 else Vector3.UP)
	var corners := PackedVector3Array()
	for center: Vector3 in [from, to]:
		for rim: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(center + frame * Vector3(rim.x * section.x * 0.5, rim.y * section.y * 0.5, 0))
	batch.prism(WOOD_BIN, corners, color)


static func _weir_hoist(batch: Batch) -> void:
	# The larger winding drum hangs off the north shoulder; its cable returns to the bridge stay.
	var axle := Vector3(22.15, 9.19, -76.04)
	for offset: float in [-0.77, 0.77]:
		var housing: Vector3 = axle + Vector3.BACK * offset
		batch.box(STONE_BIN, housing + Vector3(-0.61, -1.50, 0), Vector3(1.85, 0.68, 0.82), SHALE)
		_timber_beam(batch, housing + Vector3(0.61, -1.43, 0), housing + Vector3(0.25, 0.26, 0),
			Vector2(0.39, 0.40), SPLIT_WOOD)
		_timber_beam(batch, housing + Vector3(-0.64, -1.42, 0), housing + Vector3(-0.21, 0.25, 0),
			Vector2(0.39, 0.40), WET_WOOD)
		batch.box(WEIR_IRON_BIN, housing + Vector3(0, 0.23, 0), Vector3(0.75, 0.23, 0.38), WEIR_RUST)
	batch.limb(WEIR_IRON_BIN, axle + Vector3.BACK * 1.03, axle + Vector3.FORWARD * 1.03, 0.20, 0.19, WEIR_METAL, 12)
	batch.limb(WEIR_IRON_BIN, axle + Vector3.BACK * 0.66, axle + Vector3.FORWARD * 0.66, 0.46, 0.46, WEIR_METAL, 14)
	for coil: int in 10:
		var hub := Transform3D(Basis.IDENTITY, axle + Vector3.BACK * (0.104 * (coil - 4.5)))
		_ring(batch, hub, 0.45, 0.52, 0.085, 12, LIP.darkened(0.08 * (coil % 3)), WEIR_IRON_BIN)
	for z: float in [-0.66, 0.66]:
		_wheel(batch, Transform3D(Basis.IDENTITY, axle + Vector3.BACK * z), 0.81, 0.19, WEIR_RUST, true, WEIR_IRON_BIN)
	var stay := Vector3(18.60, 7.74, -74.50)
	batch.limb(WEIR_IRON_BIN, stay, axle + Vector3(0.24, -0.43, 0.22), 0.058, 0.058, WEIR_RUST, 6)


static func courtyard(parent: Node3D) -> void:
	_siege(parent, "CourtyardSiegeWorks", Vector3(0, 5, -118), 0.0)


static func banner_court(parent: Node3D) -> void:
	_siege(parent, "BannerCourtSiegeWorks", Vector3(0, 12, -94), 3.38)


static func _siege(parent: Node3D, label: String, court: Vector3, margin: float) -> void:
	var group: Node3D = _group(parent, label)
	group.position = court
	var batch := Batch.new()
	var gear := Transform3D(Basis(Vector3.UP, 0.91), Vector3(-11.2 - margin, 0.37, -1.25))
	_wheel(batch, gear, 2.75, 0.54, RUST, true)
	batch.box(LOW_BIN, Vector3(-12.15 - margin, -0.45, -1.18), Vector3(4.36, 0.68, 3.94), SHALE, 0.48)
	for index: int in 3:
		var base := Vector3(-10.7 - margin - 0.65 * index, -0.25, 1.4 + 0.28 * index)
		batch.limb(STONE_BIN, base, base + Vector3(-1.4, 1.6, -1.3), 0.17, 0.21, TIMBER, 4)
	var ram_start := Vector3(10.3 + margin, 0.48, -2.45)
	var ram_end := Vector3(12.5 + margin, 1.26, -7.65)
	batch.limb(STONE_BIN, ram_start, ram_end, 0.38, 0.45, TIMBER, 8)
	for t: float in [0.10, 0.41, 0.76]:
		var at: Vector3 = ram_start.lerp(ram_end, t)
		var band := Transform3D(Basis.looking_at(ram_end - ram_start), at)
		_ring(batch, band, 0.37, 0.51, 0.19, 10, RUST)
		batch.limb(STONE_BIN, at, at + Vector3(0.62, -1.25, -0.74), 0.17, 0.21, TIMBER, 4)
	_banner(batch, Vector3(-10.85 - margin, 2.48, -3.36), 0.70, 2.01)
	_commit(batch, group)


static func foundry(parent: Node3D) -> void:
	var group: Node3D = _group(parent, "FoundryPowerAndSlag")
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7492
	_spalled_edge(batch, rng, Vector3(-8.63, 7.21, -4.25), -1.0, 16)
	_spalled_edge(batch, rng, Vector3(8.65, 7.26, -7.31), 1.0, 14)
	var gear := Transform3D(Basis(Vector3.UP, 0.38), Vector3(-11.55, 7.17, -10.7))
	_wheel(batch, gear, 3.25, 0.79, VERDIGRIS, false)
	batch.box(STONE_BIN, Vector3(-12.82, 6.13, -12.21), Vector3(0.60, 4.2, 1.54), IRON)
	batch.box(STONE_BIN, Vector3(-12.79, 8.33, -11.23), Vector3(0.92, 0.40, 3.4), BRONZE)
	# A refractory mouth above the slag spill is recessed behind the easterly parapet.
	var mouth := Transform3D(Basis(Vector3.UP, 0.26), Vector3(11.45, 8.99, -19.43))
	for block: int in 7:
		var a: float = PI * block / 7.0
		_segment(batch, mouth, 0.96, 1.73, a, a + PI / 7.0 - 0.016, 0.96, SHALE.lerp(STONE, 0.40 + 0.18 * sin(a * 4)))
	for side: float in [-1.0, 1.0]:
		batch.box(STONE_BIN, mouth * Vector3(side * 1.30, -0.58, 0), Vector3(0.58, 1.25, 1.10), SHALE, 0.26)
		batch.limb(STONE_BIN, mouth * Vector3(side * 0.84, -0.48, -0.93), mouth * Vector3(side * 0.84, -0.68, 0.92), 0.21, 0.13, RUST, 5)
	for height: float in [0.51, 1.00, 1.46]:
		batch.limb(STONE_BIN, mouth * Vector3(-0.85, -0.59, height), mouth * Vector3(0.85, -0.59, height), 0.09, 0.09, BRONZE, 6)
	_banner(batch, Vector3(12.7, 11.18, -18.7), 0.65, 1.87)
	_banner(batch, Vector3(-10.17, 10.55, -10.52), 0.87, 2.56)
	_banner(batch, Vector3(10.42, 10.18, -15.79), 0.80, 1.72)
	_commit(batch, group)
	var water := _surface()
	_sheet(water, Vector3(-12.97, 9.29, -11.58), Vector3(0.21, -12.40, 1.42), Vector3.RIGHT, 2.08, 0.0)
	_finish_spill(group, "WheelTailwater", water)
	var slag := _surface()
	for lobe: int in 8:
		var start: float = PI * lobe / 8.0
		var finish: float = PI * (lobe + 1) / 8.0
		for rim: Vector2 in [Vector2(-0.94, -0.55), Vector2(cos(start) * 0.94, sin(start) * 0.94),
				Vector2(cos(finish) * 0.94, sin(finish) * 0.94)]:
			slag.set_uv(Vector2(rim.x / 1.96 + 0.5, (rim.y + 0.55) / 1.49))
			slag.set_color(Color.RED)
			slag.add_vertex(mouth * Vector3(rim.x, rim.y, 0.33))
	for rim: Vector2 in [Vector2(-0.94, -0.55), Vector2(0.94, 0), Vector2(0.94, -0.55)]:
		slag.set_uv(Vector2(rim.x / 1.96 + 0.5, (rim.y + 0.55) / 1.49))
		slag.set_color(Color.RED)
		slag.add_vertex(mouth * Vector3(rim.x, rim.y, 0.33))
	_sheet(slag, mouth * Vector3(0, -0.35, -0.10), Vector3(0.09, -5.57, 2.3), Vector3.RIGHT, 1.05, 1.0)
	# The casting apron has a lower eastern cut. Small pours below the parapet,
	# not over the dodge surface, make its break in grade legible to the camera.
	for z: float in [-14.6, -17.3]:
		var station: Vector4 = Sections.sample(Sections.FORGE, z)
		var edge := Vector3(station.x + station.w * 0.5 + 0.12, station.y - 0.26, z)
		_sheet(slag, edge, Vector3(0.43, -4.4, 0.22), Vector3.BACK, 0.32, 1.0)
	_finish_spill(group, "FurnaceSlag", slag)


static func _wheel(batch: Batch, frame: Transform3D, radius: float, depth: float, color: Color,
		gear: bool, bin: StringName = STONE_BIN) -> void:
	_ring(batch, frame, radius * 0.78, radius, depth, 16, color, bin)
	_ring(batch, frame.translated_local(Vector3(0, 0, depth * 0.55)), radius * 0.91, radius, 0.085, 16, LIP, bin)
	_ring(batch, frame.translated_local(Vector3(0, 0, -depth * 0.55)), radius * 0.91, radius, 0.085, 16, RUST, bin)
	_ring(batch, frame.translated_local(Vector3(0, 0, depth * 0.52)), radius * 0.79, radius * 0.84,
		0.064, 16, color.lightened(0.26), bin)
	batch.limb(bin, frame * Vector3(0, 0, -depth), frame * Vector3(0, 0, depth), radius * 0.22, radius * 0.18, BRONZE, 12)
	for tooth: int in range(16):
		var angle: float = TAU * tooth / 16.0
		var radial := Vector3(cos(angle), sin(angle), 0)
		var tip: float = 1.14 if gear else 1.02
		_segment(batch, frame, radius * 0.93, radius * tip, angle - 0.084, angle + 0.084, depth * 1.28, BRONZE, bin)
		if tooth % 2 == 0:
			var crown: Vector3 = radial * radius * 0.886
			var fastener: Vector3 = frame * (crown + Vector3.BACK * depth * 0.54)
			batch.limb(bin, fastener, fastener + frame.basis.z * depth * 0.15,
				radius * 0.032, radius * 0.025, LIP.lightened(0.22), 7)
			batch.limb(bin, frame * (radial * radius * 0.14), frame * (radial * radius * 0.81),
				radius * 0.071, radius * 0.035, color.lightened(0.10), 4)


static func _ring(batch: Batch, frame: Transform3D, inner: float, outer: float, depth: float, sides: int,
		color: Color, bin: StringName = STONE_BIN) -> void:
	for i: int in sides:
		var angle: float = TAU * i / sides
		_segment(batch, frame, inner, outer, angle, angle + TAU / sides, depth, color.lightened(0.07 * sin(angle * 3.0)), bin)


static func _segment(batch: Batch, frame: Transform3D, inner: float, outer: float,
		start: float, finish: float, depth: float, color: Color, bin: StringName = STONE_BIN) -> void:
	var corners := PackedVector3Array()
	for z: float in [depth * 0.5, -depth * 0.5]:
		for rim: Vector2 in [Vector2(outer, start), Vector2(outer, finish), Vector2(inner, finish), Vector2(inner, start)]:
			corners.append(frame * Vector3(cos(rim.y) * rim.x, sin(rim.y) * rim.x, z))
	batch.prism(bin, corners, color)


static func _banner(batch: Batch, top: Vector3, width: float, height: float) -> void:
	batch.limb(STONE_BIN, top - Vector3.RIGHT * (width * 0.65), top + Vector3.RIGHT * (width * 0.65), 0.043, 0.043, BRONZE)
	batch.limb(STONE_BIN, top + Vector3(-width * 0.64, -height * 0.63, 0),
		top + Vector3(-width * 0.64, 0.11, 0), 0.039, 0.026, TIMBER)
	for panel: int in 5:
		var x: float = width * (panel - 2.5) / 5.0
		var step: float = width * 0.20
		var length: float = height * (0.51 + 0.47 * absf(sin(1.1 + panel * 2.14)))
		var tail: float = height * (0.30 + 0.46 * absf(sin(2.5 + panel * 1.64)))
		var thread: float = 0.045 * sin(panel * 1.9)
		var corners := PackedVector3Array()
		for face: float in [0.009, -0.009]:
			for point: Vector3 in [Vector3(x + step * 0.33, -length, thread + 0.23),
					Vector3(x + step * 1.24, -tail, thread + 0.17),
					Vector3(x + step, -0.02, thread * 0.36), Vector3(x, -0.02, thread * 0.36)]:
				corners.append(top + point + Vector3.BACK * face)
		batch.prism(STONE_BIN, corners, CLOTH.darkened(0.11 * (panel % 3)))


static func _spalled_edge(batch: Batch, rng: RandomNumberGenerator, start: Vector3, side: float, count: int) -> void:
	for index: int in count:
		var face: float = rng.randf_range(0.27, 0.91)
		var at := start + Vector3(side * (0.56 + face * 0.46), rng.randf_range(-0.77, 0.36), -index * 1.14)
		var tint: Color = SHALE.lerp(STONE, rng.randf_range(0.22, 0.72))
		batch.clump(STONE_BIN, at, Vector3(face * 0.91, rng.randf_range(0.39, 0.88), rng.randf_range(0.53, 1.19)), tint, rng)
		if index % 2 == 0:
			batch.clump(STONE_BIN, at + Vector3(side * 0.62, -1.29, -0.21),
				Vector3(face * 1.42, 1.18, 0.89), tint.darkened(0.28), rng)


static func _sheet(surface: SurfaceTool, from: Vector3, fall: Vector3, across: Vector3, width: float, hot: float) -> void:
	for band: int in 6:
		for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var t: float = (band + uv.y) / 6.0
			var y: float = t * t
			var drift: Vector3 = Vector3(fall.x * t, fall.y * y, fall.z * t)
			surface.set_uv(Vector2(uv.x, t))
			surface.set_color(Color(hot, 0, 0))
			surface.add_vertex(from + drift + across * (uv.x - 0.5) * width * (0.8 + 0.48 * t))


static func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


static func _finish_spill(parent: Node3D, label: String, surface: SurfaceTool) -> void:
	var flow := MeshInstance3D.new()
	var material := ShaderMaterial.new()
	material.shader = SPILL
	flow.name = label
	flow.mesh = surface.commit()
	flow.material_override = material
	flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flow)


static func _group(parent: Node3D, label: String) -> Node3D:
	var group := Node3D.new()
	group.name = label
	parent.add_child(group)
	return group


static func _commit(batch: Batch, parent: Node3D) -> void:
	var material := ShaderMaterial.new()
	material.shader = MATERIAL
	material.set_shader_parameter("oxide", 0.39)
	batch.commit(parent, {STONE_BIN: material, LOW_BIN: material})
