class_name AshSkillIllustration
extends AshIcon
## The picture of one skill: its own painting, cut from the sheet of its Style (owner-generated art, see
## THIRD_PARTY_NOTICES.md), in a branch-coloured frame. When the sheet is missing it falls back to vector art drawn in
## code on a medallion (a list of shapes in a 64 x 64 space, so smokes can check it headless), and a skill id without
## either falls back to the plain branch glyph (`kind`).

const UNITS := 64.0
const OUTLINE := Color(0.045, 0.025, 0.04)
const STEEL := Color(0.90, 0.89, 0.92)
const STEEL_DARK := Color(0.54, 0.56, 0.66)
const GOLD := Color(0.96, 0.76, 0.34)
const GOLD_DARK := Color(0.66, 0.44, 0.18)
const EMBER := Color(1.0, 0.48, 0.18)
const HOT := Color(1.0, 0.88, 0.52)
const BLOOD := Color(0.86, 0.20, 0.22)
const SOUL := Color(0.48, 0.90, 0.94)
const SOUL_LIGHT := Color(0.90, 1.0, 1.0)
const LEATHER := Color(0.55, 0.31, 0.20)
const STONE := Color(0.50, 0.47, 0.54)

## skill id -> builder method. One entry per node of skill_tree.tres.
const PICTURES: Dictionary = {
	&"edge_honed_edge": &"_honed_edge",
	&"edge_opener_haste": &"_opener_haste",
	&"edge_steady_draw": &"_steady_draw",
	&"edge_twin_cadence": &"_twin_cadence",
	&"edge_launcher_reach": &"_launcher_reach",
	&"edge_variety_edge": &"_variety_edge",
	&"edge_air_appetite": &"_air_appetite",
	&"edge_charged_fist": &"_charged_fist",
	&"edge_ruinous_chain": &"_ruinous_chain",
	&"vigil_steady_guard": &"_steady_guard",
	&"vigil_thin_margin": &"_thin_margin",
	&"vigil_ember_skin": &"_ember_skin",
	&"vigil_reach_of_resolve": &"_reach_of_resolve",
	&"vigil_chip_ward": &"_chip_ward",
	&"vigil_longer_breath": &"_longer_breath",
	&"vigil_deflect_echo": &"_deflect_echo",
	&"vigil_last_stand": &"_last_stand",
	&"vigil_unbroken_vow": &"_unbroken_vow",
	&"pyre_open_hand": &"_open_hand",
	&"pyre_quicker_rite": &"_quicker_rite",
	&"pyre_grave_harvest": &"_grave_harvest",
	&"pyre_richer_souls": &"_richer_souls",
	&"pyre_slow_embers": &"_slow_embers",
	&"pyre_greater_hold": &"_greater_hold",
	&"pyre_weapon_rhythm": &"_weapon_rhythm",
	&"pyre_pressure_reward": &"_pressure_reward",
	&"pyre_pyre_ledger": &"_pyre_ledger",
}

var skill_id: StringName = &"":
	set(value):
		skill_id = value
		painting = painting_for(value)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if painting != null else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		queue_redraw()
## This skill's region of its sheet; null draws the vector art instead.
var painting: AtlasTexture
var branch: SkillNode.Style = SkillNode.Style.EDGE:
	set(value):
		branch = value
		queue_redraw()
## Locked look: washed out and darker, still readable.
var dimmed := false:
	set(value):
		dimmed = value
		queue_redraw()

var _shapes: Array[Dictionary] = []

## Each sheet is a SHEET_GRID x SHEET_GRID grid; its cells hold these skills row by row.
const SHEET_GRID := 3
## Source pixels trimmed from every side of a cell, so the grid lines between paintings never show.
const CELL_INSET := 8.0
const SHEET_CELLS: Dictionary = {
	SkillNode.Style.EDGE: [&"edge_honed_edge", &"edge_opener_haste", &"edge_steady_draw", &"edge_twin_cadence",
		&"edge_launcher_reach", &"edge_variety_edge", &"edge_air_appetite", &"edge_charged_fist", &"edge_ruinous_chain"],
	SkillNode.Style.VIGIL: [&"vigil_steady_guard", &"vigil_thin_margin", &"vigil_ember_skin", &"vigil_reach_of_resolve",
		&"vigil_chip_ward", &"vigil_longer_breath", &"vigil_deflect_echo", &"vigil_last_stand", &"vigil_unbroken_vow"],
	SkillNode.Style.PYRE: [&"pyre_open_hand", &"pyre_quicker_rite", &"pyre_grave_harvest", &"pyre_richer_souls",
		&"pyre_slow_embers", &"pyre_greater_hold", &"pyre_weapon_rhythm", &"pyre_pressure_reward", &"pyre_pyre_ledger"],
}
## Loaded on first use (when the screen builds its nodes), not at boot. A variable so a smoke can point at a missing file.
static var sheet_paths: Dictionary = {
	SkillNode.Style.EDGE: "res://game/ui/skill_tree/art/edge.png",
	SkillNode.Style.VIGIL: "res://game/ui/skill_tree/art/vigil.png",
	SkillNode.Style.PYRE: "res://game/ui/skill_tree/art/pyre.png",
}
## path -> WeakRef of the mipmapped sheet, so it is built once and freed with the last picture that shows it.
static var _sheets: Dictionary = {}

## The sheet with mipmaps (node pictures are about a sixth of a cell and shimmer without them), or null when missing.
static func _sheet(path: String) -> Texture2D:
	var held := _sheets.get(path) as WeakRef
	var out: Texture2D = held.get_ref() if held != null else null
	if out != null or not ResourceLoader.exists(path):
		return out
	var source := load(path) as Texture2D
	if source == null:
		return null
	var image := source.get_image()
	if image == null:
		return source
	image.generate_mipmaps()
	out = ImageTexture.create_from_image(image)
	_sheets[path] = weakref(out)
	return out

static func painting_for(id: StringName) -> AtlasTexture:
	for style: SkillNode.Style in SHEET_CELLS:
		var cell: int = (SHEET_CELLS[style] as Array).find(id)
		if cell < 0:
			continue
		var sheet := _sheet(sheet_paths[style])
		if sheet == null:
			return null
		var side := sheet.get_size() / float(SHEET_GRID)
		var out := AtlasTexture.new()
		out.atlas = sheet
		@warning_ignore("integer_division")
		var at := Vector2(cell % SHEET_GRID, cell / SHEET_GRID) * side
		out.region = Rect2(at, side).grow(-CELL_INSET)
		out.filter_clip = true
		return out
	return null

static func has_picture(id: StringName) -> bool:
	return PICTURES.has(id)

## The foreground shapes of one skill (empty for an unknown id). Each is {points, color, width}: width 0 is a filled
## polygon, anything else a stroke.
static func shapes_for(id: StringName) -> Array[Dictionary]:
	if not PICTURES.has(id):
		return []
	var painter := AshSkillIllustration.new()
	painter.call(PICTURES[id])
	var out := painter._shapes
	painter.free()
	return out

func _draw() -> void:
	if painting != null:
		_draw_painting()
		return
	if not PICTURES.has(skill_id):
		super._draw()
		return
	var s := minf(size.x, size.y) / UNITS
	if s <= 0.0:
		return
	draw_set_transform((size - Vector2.ONE * UNITS * s) * 0.5, 0.0, Vector2(s, s))
	_draw_medallion()
	for shape in shapes_for(skill_id):
		if float(shape["width"]) <= 0.0:
			draw_colored_polygon(shape["points"], _shade(shape["color"]))
		else:
			draw_polyline(shape["points"], _shade(shape["color"]), shape["width"], true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## The painting in a square frame: dark outer edge, branch rim inside it. Locked skills are darkened.
func _draw_painting() -> void:
	var side := minf(size.x, size.y)
	if side <= 0.0:
		return
	var frame := Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
	var edge := maxf(1.5, side * 0.018)
	draw_rect(frame, OUTLINE)
	draw_texture_rect(painting, frame.grow(-edge), false, Color(0.7, 0.67, 0.7) if dimmed else Color.WHITE)
	draw_rect(frame.grow(-edge), _shade(_branch_colors()[0]).darkened(0.15), false, edge)

func _shade(color: Color) -> Color:
	if not dimmed:
		return color
	var grey := color.get_luminance()
	var out := color.lerp(Color(grey, grey, grey), 0.65).darkened(0.22)
	out.a = color.a
	return out

## Rim colour and field colour of the branch.
func _branch_colors() -> Array[Color]:
	match branch:
		SkillNode.Style.VIGIL:
			return [Color(0.40, 0.66, 0.86), Color(0.07, 0.16, 0.27)]
		SkillNode.Style.PYRE:
			return [Color(0.80, 0.48, 0.88), Color(0.20, 0.07, 0.24)]
	return [Color(0.92, 0.38, 0.30), Color(0.27, 0.06, 0.07)]

func _draw_medallion() -> void:
	var colors := _branch_colors()
	var rim := _shade(colors[0])
	var field := _shade(colors[1])
	var center := Vector2.ONE * UNITS * 0.5
	draw_circle(center, 31.8, OUTLINE, true, -1.0, true)
	draw_circle(center, 30.6, rim.darkened(0.2), true, -1.0, true)
	draw_circle(center, 28.2, field, true, -1.0, true)
	for radius: float in [23.0, 17.0, 11.0]:
		draw_circle(center, radius, Color(rim, 0.07), true, -1.0, true)
	draw_arc(center, 29.4, PI * 1.05, PI * 1.6, 20, rim.lightened(0.55), 1.4, true)
	# Ember accent at the foot of the rim.
	for spark: Array in [[Vector2(32, 61), 2.2], [Vector2(24.5, 59.8), 1.3], [Vector2(39.5, 59.8), 1.3]]:
		draw_circle(spark[0], spark[1], _shade(EMBER), true, -1.0, true)

# ------------------------------------------------------------------ brushes

func _add(points: PackedVector2Array, color: Color, width: float = 0.0) -> void:
	_shapes.append({"points": points, "color": color, "width": width})

## Flat fill, no outline (inner detail and highlights).
func _fill(points: Array, color: Color = STEEL) -> void:
	_add(PackedVector2Array(points), color)

## Filled polygon with a dark outline.
func _solid(points: Array, color: Color, edge: float = 1.6) -> void:
	var pts := PackedVector2Array(points)
	_add(pts, color)
	pts = pts.duplicate()
	pts.append(pts[0])
	pts.append(pts[1])
	_add(pts, OUTLINE, edge)

func _line(points: Array, color: Color, width: float = 2.0) -> void:
	_add(PackedVector2Array(points), color, width)

## Thick stroke with a dark casing.
func _bar(points: Array, color: Color, width: float) -> void:
	_line(points, OUTLINE, width + 2.4)
	_line(points, color, width)

func _ring(c: Vector2, r: float, from: float, to: float, steps: int = 24) -> Array:
	var out: Array = []
	for i in steps + 1:
		var a := lerpf(from, to, float(i) / float(steps))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out

func _disc(c: Vector2, r: float, color: Color, edge: float = 1.4) -> void:
	var pts := _ring(c, r, 0.0, TAU, 20)
	pts.pop_back()
	if edge > 0.0:
		_solid(pts, color, edge)
	else:
		_fill(pts, color)

## Four-pointed spark.
func _spark(c: Vector2, r: float, color: Color = HOT) -> void:
	var w := r * 0.28
	_fill([c + Vector2(0, -r), c + Vector2(w, -w), c + Vector2(r, 0), c + Vector2(w, w), c + Vector2(0, r),
		c + Vector2(-w, w), c + Vector2(-r, 0), c + Vector2(-w, -w)], color)

## Straight double-edged blade from the guard at `base` to `tip`.
func _blade(base: Vector2, tip: Vector2, width: float) -> void:
	var dir := (tip - base).normalized()
	var n := dir.orthogonal() * width * 0.5
	var neck := tip - dir * width * 1.3
	_solid([base + n, neck + n, tip, neck - n, base - n], STEEL)
	_fill([base, tip - dir * 1.5, neck - n * 0.75, base - n * 0.75], STEEL_DARK)

func _sword(base: Vector2, tip: Vector2, width: float) -> void:
	var dir := (tip - base).normalized()
	var n := dir.orthogonal()
	var grip := base - dir * width * 1.7
	_bar([base, grip], LEATHER, width * 0.55)
	_disc(grip - dir * 1.2, width * 0.45, GOLD, 1.0)
	_blade(base, tip, width)
	_bar([base - n * width * 1.2, base + n * width * 1.2], GOLD, width * 0.42)

## Soul wisp: round body with a tail bending toward `tail`.
func _soul(c: Vector2, r: float, tail: Vector2) -> void:
	var dir := (tail - c).normalized()
	var n := dir.orthogonal()
	_solid([c + n * r * 0.9, c.lerp(tail, 0.55) + n * r * 0.55, tail, c.lerp(tail, 0.45) - n * r * 0.1, c - n * r * 0.9], SOUL, 1.2)
	_disc(c, r, SOUL, 1.2)
	_disc(c - dir * r * 0.15, r * 0.52, SOUL_LIGHT, 0.0)

func _flame(foot: Vector2, w: float, h: float) -> void:
	for layer: Array in [[1.0, EMBER], [0.55, HOT]]:
		var k: float = layer[0]
		var pts := [foot + Vector2(0, -h * k), foot + Vector2(w * 0.28, -h * 0.55) * k, foot + Vector2(w * 0.5, -h * 0.3) * k,
			foot + Vector2(w * 0.3, 0) * k, foot + Vector2(-w * 0.3, 0) * k, foot + Vector2(-w * 0.5, -h * 0.32) * k,
			foot + Vector2(-w * 0.3, -h * 0.66) * k, foot + Vector2(-w * 0.1, -h * 0.45) * k]
		if k >= 1.0:
			_solid(pts, layer[1], 1.3)
		else:
			_fill(pts, layer[1])

func _kite(c: Vector2, w: float, h: float, color: Color) -> void:
	_solid([c + Vector2(0, -h * 0.5), c + Vector2(w * 0.5, -h * 0.34), c + Vector2(w * 0.46, h * 0.08),
		c + Vector2(0, h * 0.5), c + Vector2(-w * 0.46, h * 0.08), c + Vector2(-w * 0.5, -h * 0.34)], color, 2.0)

func _heart_points(c: Vector2, k: float) -> Array:
	var out: Array = []
	for p: Vector2 in [Vector2(0, -7), Vector2(5, -13), Vector2(12, -13), Vector2(17, -7), Vector2(16, 1), Vector2(0, 17),
			Vector2(-16, 1), Vector2(-17, -7), Vector2(-12, -13), Vector2(-5, -13)]:
		out.append(c + p * k)
	return out

# ------------------------------------------------------------------ Edge

## Blade drawn across a whetstone, sparks at the contact.
func _honed_edge() -> void:
	_sword(Vector2(21, 35), Vector2(52, 9), 8.0)
	_solid([Vector2(12, 46), Vector2(44, 40), Vector2(54, 47), Vector2(22, 54)], STONE)
	_fill([Vector2(15, 46.5), Vector2(43, 41.5), Vector2(48, 45), Vector2(20, 50)], STONE.lightened(0.35))
	_spark(Vector2(35, 34), 8.0)
	_spark(Vector2(48, 30), 3.6, EMBER)
	_spark(Vector2(30, 24), 3.0, EMBER)

## Lunging dagger with speed lines behind it.
func _opener_haste() -> void:
	for streak: Array in [[8.0, 20.0, 30.0], [5.0, 32.0, 18.0], [8.0, 44.0, 30.0]]:
		_bar([Vector2(streak[0], streak[1]), Vector2(streak[2], streak[1])], EMBER, 3.2)
	_sword(Vector2(35, 32), Vector2(60, 32), 11.0)
	_spark(Vector2(48, 18), 5.0)

## Bow at full draw with a nocked arrow.
func _steady_draw() -> void:
	_bar(_ring(Vector2(25, 32), 23.0, -PI * 0.42, PI * 0.42), LEATHER, 4.6)
	var top := Vector2(25, 32) + Vector2(cos(-PI * 0.42), sin(-PI * 0.42)) * 23.0
	var bottom := Vector2(top.x, 64.0 - top.y)
	_line([top, Vector2(13, 32), bottom], HOT, 1.6)
	_bar([Vector2(13, 32), Vector2(51, 32)], STEEL_DARK, 2.4)
	_solid([Vector2(59, 32), Vector2(48, 25), Vector2(51, 32), Vector2(48, 39)], STEEL)
	_solid([Vector2(9, 25), Vector2(19, 30), Vector2(15, 32), Vector2(9, 30)], BLOOD, 1.0)
	_solid([Vector2(9, 39), Vector2(19, 34), Vector2(15, 32), Vector2(9, 34)], BLOOD, 1.0)

## Two crossed curved blades with three beats under them.
func _twin_cadence() -> void:
	for side: float in [-1.0, 1.0]:
		var at := func(x: float, y: float) -> Vector2: return Vector2(32.0 + x * side, y)
		_solid([at.call(-12, 39), at.call(-2, 25), at.call(10, 14), at.call(21, 9), at.call(17, 19), at.call(8, 29), at.call(-7, 43)], STEEL)
		_bar([at.call(-10, 41), at.call(-17, 47)], LEATHER, 4.0)
		_bar([at.call(-15, 36), at.call(-4, 46)], GOLD, 2.6)
	for i in 3:
		_disc(Vector2(22 + i * 10, 52), 2.4 + i * 0.8, HOT if i == 2 else EMBER, 1.0)

## A rising cut that throws the target into the air.
func _launcher_reach() -> void:
	_solid([Vector2(12, 40), Vector2(22, 49), Vector2(36, 48), Vector2(47, 39), Vector2(52, 24), Vector2(43, 35),
		Vector2(33, 41), Vector2(22, 43)], EMBER)
	_fill([Vector2(24, 45), Vector2(35, 45), Vector2(45, 37), Vector2(34, 43)], HOT)
	_sword(Vector2(20, 36), Vector2(29, 7), 7.0)
	_disc(Vector2(46, 13), 5.5, STONE)
	_line([Vector2(43, 25), Vector2(44, 20)], HOT, 2.2)
	_line([Vector2(50, 23), Vector2(50, 19)], HOT, 2.2)

## Fan of three different weapons: spear, sword, axe.
func _variety_edge() -> void:
	_bar([Vector2(32, 52), Vector2(14, 20)], LEATHER, 3.0)
	_solid([Vector2(10, 9), Vector2(19, 16), Vector2(15, 22), Vector2(11, 19)], STEEL)
	_bar([Vector2(32, 52), Vector2(49, 17)], LEATHER, 3.0)
	_solid([Vector2(44, 11), Vector2(56, 14), Vector2(58, 26), Vector2(52, 32), Vector2(48, 23), Vector2(41, 19)], STEEL_DARK)
	_fill([Vector2(46, 13), Vector2(55, 16), Vector2(56, 25), Vector2(51, 20)], STEEL)
	_sword(Vector2(32, 41), Vector2(32, 6), 7.0)
	_disc(Vector2(32, 52), 4.0, GOLD)

## Wing with rising chevrons: one more move in the air.
func _air_appetite() -> void:
	_solid([Vector2(9, 40), Vector2(14, 25), Vector2(26, 14), Vector2(43, 9), Vector2(56, 10), Vector2(49, 17),
		Vector2(54, 19), Vector2(45, 25), Vector2(49, 28), Vector2(38, 33), Vector2(41, 37), Vector2(29, 39),
		Vector2(30, 43), Vector2(19, 43)], STEEL)
	_line([Vector2(15, 36), Vector2(26, 23), Vector2(45, 15)], STEEL_DARK, 2.0)
	_line([Vector2(21, 37), Vector2(31, 29), Vector2(43, 24)], STEEL_DARK, 2.0)
	for i in 2:
		var y := 46.0 + i * 8.0
		_bar([Vector2(33, y + 4), Vector2(42, y - 2), Vector2(51, y + 4)], EMBER if i == 1 else HOT, 3.0)

## Armoured fist gathering a charge.
func _charged_fist() -> void:
	_line(_ring(Vector2(32, 29), 23.0, PI * 0.72, PI * 1.3), EMBER, 2.6)
	_line(_ring(Vector2(32, 29), 23.0, -PI * 0.3, PI * 0.28), EMBER, 2.6)
	_solid([Vector2(22, 41), Vector2(42, 41), Vector2(46, 54), Vector2(18, 54)], LEATHER)
	_solid([Vector2(17, 22), Vector2(46, 22), Vector2(48, 36), Vector2(42, 43), Vector2(22, 43), Vector2(17, 36)], STEEL_DARK)
	# Curled fingers: four rounded knuckles, then the thumb folded across.
	for i in 4:
		var x := 20.5 + i * 7.3
		_bar([Vector2(x, 29), Vector2(x, 19)], STEEL, 6.0)
		_disc(Vector2(x, 19), 3.6, STEEL, 0.0)
		_line(_ring(Vector2(x, 19), 3.8, PI, TAU, 10), OUTLINE, 1.4)
	_bar([Vector2(19, 34), Vector2(34, 33)], STEEL, 6.4)
	_disc(Vector2(34, 33), 3.2, STEEL, 0.0)
	_solid([Vector2(36, 2), Vector2(26, 13), Vector2(31, 13), Vector2(27, 22), Vector2(40, 9), Vector2(34, 9)], HOT, 1.2)
	_bar([Vector2(20, 48), Vector2(44, 48)], GOLD, 2.4)

## Ground, air, slam: the route ending in a crater.
func _ruinous_chain() -> void:
	_bar([Vector2(9, 48), Vector2(14, 34), Vector2(22, 19), Vector2(32, 12), Vector2(41, 19), Vector2(44, 36)], HOT, 3.4)
	_solid([Vector2(44, 49), Vector2(36, 34), Vector2(52, 34)], HOT)
	for p: Vector2 in [Vector2(9, 48), Vector2(32, 12)]:
		_disc(p, 5.0, BLOOD)
		_disc(p, 1.8, HOT, 0.0)
	_solid([Vector2(29, 55), Vector2(34, 46), Vector2(39, 51), Vector2(44, 40), Vector2(49, 51), Vector2(55, 45), Vector2(58, 55)], EMBER)
	_bar([Vector2(7, 55), Vector2(57, 55)], STONE, 2.6)

# ------------------------------------------------------------------ Vigil

## Shield planted on the ground.
func _steady_guard() -> void:
	_kite(Vector2(32, 29), 36.0, 44.0, STEEL_DARK)
	_kite(Vector2(32, 28), 27.0, 34.0, Color(0.25, 0.45, 0.66))
	_bar([Vector2(32, 14), Vector2(32, 42)], GOLD, 3.4)
	_bar([Vector2(21, 24), Vector2(43, 24)], GOLD, 3.4)
	_disc(Vector2(32, 24), 5.0, GOLD)
	_bar([Vector2(14, 54), Vector2(50, 54)], STONE, 3.0)

## Timing dial with one thin golden window.
func _thin_margin() -> void:
	var c := Vector2(32, 32)
	_disc(c, 22.0, STEEL_DARK, 2.0)
	_disc(c, 18.0, Color(0.09, 0.11, 0.17), 1.2)
	var wedge := _ring(c, 18.0, -PI * 0.36, -PI * 0.20, 8)
	wedge.push_front(c)
	_solid(wedge, GOLD, 1.0)
	for i in 8:
		var v := Vector2.from_angle(TAU * i / 8.0)
		_line([c + v * 13.5, c + v * 16.5], STEEL, 2.0)
	_bar([c, c + Vector2.from_angle(-PI * 0.28) * 21.0], STEEL, 2.6)
	_disc(c, 3.6, GOLD)
	_spark(c + Vector2.from_angle(-PI * 0.28) * 22.0, 6.0)

## A torso with embers glowing through the cracks.
func _ember_skin() -> void:
	_disc(Vector2(32, 14), 7.0, STONE)
	_solid([Vector2(24, 21), Vector2(40, 21), Vector2(54, 28), Vector2(51, 41), Vector2(44, 36), Vector2(42, 55),
		Vector2(22, 55), Vector2(20, 36), Vector2(13, 41), Vector2(10, 28)], Color(0.34, 0.27, 0.32))
	_line([Vector2(33, 24), Vector2(29, 32), Vector2(35, 38), Vector2(30, 46), Vector2(33, 53)], EMBER, 3.2)
	_line([Vector2(29, 32), Vector2(21, 29), Vector2(16, 34)], EMBER, 2.2)
	_line([Vector2(35, 38), Vector2(43, 30), Vector2(49, 33)], EMBER, 2.2)
	_line([Vector2(30, 46), Vector2(25, 50)], EMBER, 2.0)
	_line([Vector2(33, 24), Vector2(29, 32), Vector2(35, 38), Vector2(30, 46)], HOT, 1.2)
	_spark(Vector2(50, 17), 4.5, EMBER)
	_spark(Vector2(14, 19), 3.5, HOT)

## Outstretched blade reaching to a far mark.
func _reach_of_resolve() -> void:
	for i in 3:
		_line(_ring(Vector2(10, 29), 14.0 + i * 13.0, -PI * 0.22, PI * 0.22, 12), Color(SOUL, 0.35 + i * 0.22), 2.2)
	_sword(Vector2(20, 29), Vector2(56, 29), 8.0)
	_bar([Vector2(11, 48), Vector2(53, 48)], GOLD, 2.8)
	_solid([Vector2(6, 48), Vector2(15, 42), Vector2(15, 54)], GOLD)
	_solid([Vector2(58, 48), Vector2(49, 42), Vector2(49, 54)], GOLD)

## Shield with a bite chipped out of it, the shards flying.
func _chip_ward() -> void:
	_solid([Vector2(29, 7), Vector2(46, 14), Vector2(45, 22), Vector2(35, 26), Vector2(43, 32), Vector2(40, 40),
		Vector2(29, 54), Vector2(13, 36), Vector2(11, 14)], STEEL_DARK, 2.0)
	_fill([Vector2(28, 12), Vector2(28, 47), Vector2(17, 34), Vector2(16, 17)], STEEL)
	_bar([Vector2(27, 20), Vector2(27, 40)], GOLD, 3.0)
	_bar([Vector2(19, 27), Vector2(35, 27)], GOLD, 3.0)
	_solid([Vector2(45, 25), Vector2(54, 23), Vector2(50, 31)], STEEL)
	_solid([Vector2(49, 36), Vector2(57, 40), Vector2(49, 43)], STEEL_DARK)
	_solid([Vector2(52, 14), Vector2(57, 10), Vector2(58, 17)], STEEL)

## Hourglass: the slowed moment.
func _longer_breath() -> void:
	_solid([Vector2(18, 13), Vector2(46, 13), Vector2(46, 18), Vector2(35, 32), Vector2(46, 46), Vector2(46, 51),
		Vector2(18, 51), Vector2(18, 46), Vector2(29, 32), Vector2(18, 18)], Color(0.62, 0.82, 0.92))
	_fill([Vector2(23, 21), Vector2(41, 21), Vector2(32, 31)], HOT)
	_fill([Vector2(22, 49), Vector2(32, 40), Vector2(42, 49)], HOT)
	_line([Vector2(32, 31), Vector2(32, 42)], HOT, 1.8)
	_bar([Vector2(16, 11), Vector2(48, 11)], GOLD, 4.0)
	_bar([Vector2(16, 53), Vector2(48, 53)], GOLD, 4.0)
	_line(_ring(Vector2(32, 32), 22.0, PI * 0.82, PI * 1.18, 10), SOUL, 2.2)
	_line(_ring(Vector2(32, 32), 22.0, -PI * 0.18, PI * 0.18, 10), SOUL, 2.2)

## A shot glancing off a blade, ringing outward.
func _deflect_echo() -> void:
	_sword(Vector2(17, 49), Vector2(46, 15), 8.0)
	_bar([Vector2(9, 16), Vector2(28, 33)], EMBER, 3.0)
	_bar([Vector2(32, 34), Vector2(51, 46)], HOT, 3.0)
	_solid([Vector2(58, 50), Vector2(46, 48), Vector2(52, 39)], HOT)
	_spark(Vector2(31, 32), 10.0)
	for i in 2:
		_line(_ring(Vector2(31, 32), 17.0 + i * 7.0, -PI * 0.38, -PI * 0.08, 10), SOUL, 2.4 - i * 0.6)
		_line(_ring(Vector2(31, 32), 17.0 + i * 7.0, PI * 0.56, PI * 0.82, 10), SOUL, 2.4 - i * 0.6)

## A nearly empty heart, restored.
func _last_stand() -> void:
	_solid(_heart_points(Vector2(30, 30), 1.3), Color(0.16, 0.07, 0.10), 2.4)
	_fill([Vector2(14, 36), Vector2(22, 33), Vector2(30, 37), Vector2(38, 34), Vector2(46, 36), Vector2(30, 51)], BLOOD)
	_line(_heart_points(Vector2(30, 30), 1.05) + _heart_points(Vector2(30, 30), 1.05).slice(0, 1), BLOOD, 1.8)
	_solid([Vector2(43, 7), Vector2(51, 7), Vector2(51, 14), Vector2(58, 14), Vector2(58, 22), Vector2(51, 22),
		Vector2(51, 29), Vector2(43, 29), Vector2(43, 22), Vector2(36, 22), Vector2(36, 14), Vector2(43, 14)], GOLD)
	_spark(Vector2(16, 18), 5.0)

## Sword held upright through an unbroken ring, crowned.
func _unbroken_vow() -> void:
	_bar(_ring(Vector2(32, 36), 17.0, 0.0, TAU, 40), GOLD, 4.4)
	_sword(Vector2(32, 25), Vector2(32, 58), 8.0)
	_solid([Vector2(20, 14), Vector2(18, 4), Vector2(26, 9), Vector2(32, 3), Vector2(38, 9), Vector2(46, 4), Vector2(44, 14)], GOLD)
	_disc(Vector2(32, 11), 2.0, BLOOD, 0.0)
	_spark(Vector2(51, 25), 4.5)
	_spark(Vector2(13, 46), 3.5)

# ------------------------------------------------------------------ Pyre

## Open palm calling souls in.
func _open_hand() -> void:
	for i in 4:
		var x := 17.0 + i * 8.0
		var lift: float = [2.0, 7.0, 8.0, 4.0][i]
		var top := 26.0 - lift
		_bar([Vector2(x + 2, 43), Vector2(x + 2, top)], Color(0.86, 0.66, 0.52), 5.4)
		_disc(Vector2(x + 2, top), 2.7, Color(0.86, 0.66, 0.52), 0.0)
	_bar([Vector2(21, 46), Vector2(8, 34)], Color(0.86, 0.66, 0.52), 5.8)
	_solid([Vector2(16, 37), Vector2(46, 37), Vector2(45, 49), Vector2(37, 57), Vector2(23, 57), Vector2(17, 49)], Color(0.86, 0.66, 0.52))
	_disc(Vector2(31, 46), 6.0, SOUL, 0.0)
	_disc(Vector2(31, 46), 3.0, SOUL_LIGHT, 0.0)
	_soul(Vector2(51, 24), 5.0, Vector2(59, 9))
	_soul(Vector2(13, 17), 3.8, Vector2(7, 7))

## A soul streaking like a comet.
func _quicker_rite() -> void:
	_bar([Vector2(8, 34), Vector2(24, 26)], EMBER, 2.6)
	_bar([Vector2(19, 55), Vector2(34, 46)], EMBER, 2.6)
	_soul(Vector2(40, 24), 12.0, Vector2(8, 52))
	for i in 2:
		var x := 39.0 + i * 8.0
		_bar([Vector2(x, 41), Vector2(x + 6, 47), Vector2(x, 53)], HOT, 3.0)

## Grave with a hooked chain dragging its soul out.
func _grave_harvest() -> void:
	_solid([Vector2(10, 54), Vector2(10, 33), Vector2(14, 27), Vector2(21, 25), Vector2(28, 27), Vector2(32, 33), Vector2(32, 54)], STONE)
	_line([Vector2(21, 32), Vector2(21, 46)], OUTLINE, 2.6)
	_line([Vector2(15, 37), Vector2(27, 37)], OUTLINE, 2.6)
	_bar([Vector2(6, 55), Vector2(56, 55)], LEATHER, 3.0)
	for i in 4:
		var c := Vector2(51.5 - i * 4.0, 13 + i * 5.0)
		_line(_ring(c, 3.4, 0.0, TAU, 12), STEEL if i % 2 == 0 else STEEL_DARK, 2.2)
	_bar([Vector2(39, 29), Vector2(32, 36), Vector2(34, 44), Vector2(43, 45), Vector2(46, 40)], STEEL, 3.4)
	_soul(Vector2(42, 34), 6.5, Vector2(54, 52))

## A full, rich soul with a heart inside.
func _richer_souls() -> void:
	_soul(Vector2(28, 36), 18.0, Vector2(52, 6))
	_solid(_heart_points(Vector2(28, 36), 0.62), BLOOD)
	_disc(Vector2(23, 31), 1.8, HOT, 0.0)
	_bar([Vector2(48, 37), Vector2(48, 53)], GOLD, 4.2)
	_bar([Vector2(40, 45), Vector2(56, 45)], GOLD, 4.2)

## Low coals on a log, embers drifting up slowly.
func _slow_embers() -> void:
	_bar([Vector2(11, 54), Vector2(50, 43)], LEATHER, 6.0)
	_bar([Vector2(14, 43), Vector2(53, 54)], LEATHER.darkened(0.2), 6.0)
	_solid([Vector2(19, 45), Vector2(23, 37), Vector2(31, 35), Vector2(34, 44), Vector2(27, 48)], EMBER)
	_solid([Vector2(32, 45), Vector2(35, 37), Vector2(43, 38), Vector2(46, 45), Vector2(39, 48)], BLOOD)
	_fill([Vector2(23, 43), Vector2(26, 39), Vector2(30, 40), Vector2(29, 44)], HOT)
	for e: Array in [[27.0, 27.0, 3.4], [39.0, 22.0, 2.8], [30.0, 14.0, 2.2], [43.0, 10.0, 1.6], [20.0, 20.0, 1.6]]:
		_line([Vector2(e[0], e[1] + e[2]), Vector2(e[0] - 2.0, e[1] + e[2] + 5.0)], Color(EMBER, 0.5), 1.4)
		_disc(Vector2(e[0], e[1]), e[2], HOT, 1.0)

## A vessel holding several souls.
func _greater_hold() -> void:
	_solid([Vector2(23, 15), Vector2(41, 15), Vector2(41, 20), Vector2(50, 28), Vector2(51, 46), Vector2(43, 55),
		Vector2(21, 55), Vector2(13, 46), Vector2(14, 28), Vector2(23, 20)], Color(0.20, 0.30, 0.40), 2.4)
	_soul(Vector2(25, 44), 6.5, Vector2(20, 29))
	_soul(Vector2(40, 45), 6.0, Vector2(45, 31))
	_soul(Vector2(33, 31), 5.5, Vector2(32, 21))
	_line([Vector2(18, 31), Vector2(17, 43)], Color(1, 1, 1, 0.6), 2.2)
	_bar([Vector2(21, 13), Vector2(43, 13)], GOLD, 5.0)
	_bar(_ring(Vector2(32, 10), 7.0, PI, TAU, 12), GOLD, 2.4)

## Sword and arrow trading places inside a turning cycle.
func _weapon_rhythm() -> void:
	var c := Vector2(32, 32)
	_bar(_ring(c, 21.0, PI * 0.62, PI * 1.32), GOLD, 3.6)
	_bar(_ring(c, 21.0, -PI * 0.38, PI * 0.32), GOLD, 3.6)
	for a: float in [PI * 1.34, PI * 0.34]:
		var at := c + Vector2.from_angle(a) * 21.0
		var fwd := Vector2.from_angle(a + PI * 0.5)
		var side := Vector2.from_angle(a)
		_solid([at + fwd * 9.0, at + side * 6.0, at - side * 6.0], GOLD)
	_bar([Vector2(20, 20), Vector2(42, 42)], LEATHER, 2.6)
	_solid([Vector2(48, 48), Vector2(37, 45), Vector2(45, 37)], STEEL)
	_solid([Vector2(16, 20), Vector2(20, 16), Vector2(26, 22), Vector2(22, 26)], BLOOD, 1.0)
	_sword(Vector2(24, 40), Vector2(48, 16), 6.5)

## A style meter breaking past its cap.
func _pressure_reward() -> void:
	for i in 3:
		var x := 13.0 + i * 13.0
		var top := 40.0 - i * 10.0
		_solid([Vector2(x, 53), Vector2(x, top), Vector2(x + 10, top), Vector2(x + 10, 53)], [BLOOD, EMBER, GOLD][i])
		_line([Vector2(x + 2.5, top + 2), Vector2(x + 2.5, 51)], Color(1, 1, 1, 0.35), 2.0)
	for dash in 3:
		_line([Vector2(8 + dash * 10, 25), Vector2(14 + dash * 10, 25)], STEEL, 2.2)
	_flame(Vector2(44, 20), 14.0, 17.0)
	_bar([Vector2(10, 17), Vector2(18, 9), Vector2(26, 17)], HOT, 3.2)

## An open ledger with a flame rising off its pages.
func _pyre_ledger() -> void:
	_solid([Vector2(6, 34), Vector2(32, 39), Vector2(58, 34), Vector2(58, 52), Vector2(32, 57), Vector2(6, 52)], LEATHER)
	var page := Color(0.93, 0.85, 0.68)
	_solid([Vector2(9, 31), Vector2(21, 30), Vector2(32, 36), Vector2(32, 53), Vector2(21, 48), Vector2(9, 49)], page)
	_solid([Vector2(55, 31), Vector2(43, 30), Vector2(32, 36), Vector2(32, 53), Vector2(43, 48), Vector2(55, 49)], page.darkened(0.12))
	for i in 3:
		var y := 36.0 + i * 4.5
		_line([Vector2(13, y), Vector2(27, y + 2.5)], LEATHER, 1.6)
		_line([Vector2(51, y), Vector2(37, y + 2.5)], LEATHER, 1.6)
	_flame(Vector2(32, 34), 20.0, 27.0)
	_disc(Vector2(32, 28), 3.2, SOUL_LIGHT, 0.0)
