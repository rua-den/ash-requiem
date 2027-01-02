class_name AshIcon
extends Control
## Small vector glyph drawn in code (no image files, no third-party art): one icon per concept so menus can say
## "sword / shield / flame" instead of a line of text. Draw space is 24 x 24 units, scaled to the control's size.
## Use `AshIcon.make(&"shield", 28.0)`; `kind` and `tint` can change later. Unknown kinds draw nothing.

const KINDS: Array[StringName] = [
	&"heart", &"shield", &"sword", &"flame", &"bolt", &"chevrons", &"reach", &"target", &"skull", &"gear", &"clock",
	&"star", &"combo", &"slash", &"drop", &"waves", &"ember", &"lock", &"check", &"keyboard", &"gamepad", &"play",
	&"back", &"exit", &"book", &"flask", &"dummy", &"infinity", &"tree", &"swords", &"scroll", &"monitor", &"sparkle",
	&"chevron_left", &"chevron_right", &"fighter", &"focus",
]

## Skill glyphs use the *authored skill ID*, not a weapon, display name, or A/B slot.
## Silhouettes work in one ink. Cut-outs use the same dark cut as the existing glyphs.
const SKILL_IDS: Array[StringName] = [
	&"katana_riposte", &"katana_single_point", &"katana_epitaph_cut",
	&"gauntlets_armor_break", &"gauntlets_quake", &"gauntlets_anvil_gate",
	&"twin_blades_pass", &"twin_blades_ash_frost_ring", &"twin_blades_cross_weave",
	&"chain_whip_hook_pull", &"chain_whip_cyclone", &"chain_whip_reave_line",
	&"bow_scatter", &"bow_piercing", &"bow_twin_rail",
]

@export var kind: StringName = &"":
	set(value):
		kind = value
		queue_redraw()
@export var tint: Color = Color("e08b68"):
	set(value):
		tint = value
		queue_redraw()

static func make(p_kind: StringName, px: float = 24.0, p_tint: Color = Color("e08b68")) -> AshIcon:
	var icon := AshIcon.new()
	icon.kind = p_kind
	icon.tint = p_tint
	icon.custom_minimum_size = Vector2(px, px)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

## A missing/foreign ID must never retain the previous skill's mark.
func set_skill(skill_id: StringName) -> void:
	var next: StringName = skill_id if SKILL_IDS.has(skill_id) else &"unknown_skill"
	if kind != next:
		kind = next

func _draw() -> void:
	var s := minf(size.x, size.y) / 24.0
	if s <= 0.0:
		return
	var origin := (size - Vector2(24.0, 24.0) * s) * 0.5
	draw_set_transform(origin, 0.0, Vector2(s, s))
	_draw_kind()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _fill(points: Array, color: Color = tint) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)

func _stroke(points: Array, width: float = 2.0, closed: bool = false, color: Color = tint) -> void:
	var pts := PackedVector2Array(points)
	if closed:
		pts.append(pts[0])
	draw_polyline(pts, color, width, true)

func _cut() -> Color:
	return Color(0.05, 0.035, 0.05, 0.9)

func _draw_kind() -> void:
	match kind:
		&"heart":
			_fill([Vector2(12, 21), Vector2(3, 12.5), Vector2(3, 7.5), Vector2(6, 4), Vector2(9.5, 4), Vector2(12, 7), Vector2(14.5, 4), Vector2(18, 4), Vector2(21, 7.5), Vector2(21, 12.5)])
		&"shield":
			_fill([Vector2(12, 2), Vector2(21, 5), Vector2(21, 12), Vector2(12, 22), Vector2(3, 12), Vector2(3, 5)])
			_stroke([Vector2(12, 6), Vector2(12, 17)], 1.6, false, _cut())
		&"sword":
			_fill([Vector2(12, 1), Vector2(14.2, 3.5), Vector2(14.2, 14), Vector2(9.8, 14), Vector2(9.8, 3.5)])
			_fill([Vector2(6, 14.5), Vector2(18, 14.5), Vector2(18, 16.6), Vector2(6, 16.6)])
			_fill([Vector2(10.8, 16.6), Vector2(13.2, 16.6), Vector2(13.2, 21), Vector2(10.8, 21)])
			draw_circle(Vector2(12, 22), 1.3, tint)
		&"flame":
			_fill([Vector2(12, 1), Vector2(16, 7), Vector2(19, 13), Vector2(18, 18), Vector2(15, 22), Vector2(9, 22), Vector2(6, 18), Vector2(5, 13), Vector2(8, 9), Vector2(10, 12)])
			_fill([Vector2(12, 21), Vector2(9.5, 18), Vector2(12, 13), Vector2(14.5, 18)], _cut())
		&"bolt":
			_fill([Vector2(14, 1), Vector2(5, 13), Vector2(11, 13), Vector2(9, 23), Vector2(19, 10), Vector2(13, 10)])
		&"chevrons":
			_stroke([Vector2(5, 5), Vector2(11, 12), Vector2(5, 19)], 2.6)
			_stroke([Vector2(13, 5), Vector2(19, 12), Vector2(13, 19)], 2.6)
		&"reach":
			_stroke([Vector2(3, 12), Vector2(21, 12)], 2.2)
			_stroke([Vector2(7, 8), Vector2(3, 12), Vector2(7, 16)], 2.2)
			_stroke([Vector2(17, 8), Vector2(21, 12), Vector2(17, 16)], 2.2)
		&"target":
			draw_arc(Vector2(12, 12), 8.0, 0.0, TAU, 32, tint, 2.0, true)
			draw_circle(Vector2(12, 12), 3.0, tint)
			for v: Vector2 in [Vector2(12, 1), Vector2(12, 23), Vector2(1, 12), Vector2(23, 12)]:
				draw_circle(v, 1.2, tint)
		&"focus":
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var c := Vector2(12, 12) + corner * 9.0
				_stroke([c - Vector2(corner.x * 5.0, 0), c, c - Vector2(0, corner.y * 5.0)], 2.2)
			draw_circle(Vector2(12, 12), 2.6, tint)
		&"skull":
			draw_circle(Vector2(12, 10.5), 8.0, tint)
			_fill([Vector2(8, 15), Vector2(16, 15), Vector2(16, 22), Vector2(8, 22)])
			draw_circle(Vector2(8.8, 10.5), 2.2, _cut())
			draw_circle(Vector2(15.2, 10.5), 2.2, _cut())
			_stroke([Vector2(10.5, 18), Vector2(10.5, 22)], 1.2, false, _cut())
			_stroke([Vector2(13.5, 18), Vector2(13.5, 22)], 1.2, false, _cut())
		&"gear":
			draw_arc(Vector2(12, 12), 6.0, 0.0, TAU, 32, tint, 2.8, true)
			for i in 8:
				var a := TAU * float(i) / 8.0
				_stroke([Vector2(12, 12) + Vector2.from_angle(a) * 7.5, Vector2(12, 12) + Vector2.from_angle(a) * 10.5], 3.2)
		&"clock":
			draw_arc(Vector2(12, 12), 9.0, 0.0, TAU, 32, tint, 2.0, true)
			_stroke([Vector2(12, 12), Vector2(12, 6)], 2.0)
			_stroke([Vector2(12, 12), Vector2(16, 14.5)], 2.0)
		&"star":
			var pts: Array = []
			for i in 10:
				var r := 10.5 if i % 2 == 0 else 4.4
				pts.append(Vector2(12, 12.5) + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 10.0) * r)
			_fill(pts)
		&"combo":
			_stroke([Vector2(4, 10), Vector2(12, 3), Vector2(20, 10)], 2.6)
			_stroke([Vector2(4, 16), Vector2(12, 9), Vector2(20, 16)], 2.6)
			_stroke([Vector2(4, 22), Vector2(12, 15), Vector2(20, 22)], 2.6)
		&"slash":
			_fill([Vector2(21, 2), Vector2(22.5, 4), Vector2(6, 22), Vector2(2, 21.5), Vector2(2.5, 18)])
			_stroke([Vector2(3, 11), Vector2(11, 3)], 1.6)
		&"drop":
			draw_circle(Vector2(12, 15), 6.5, tint)
			_fill([Vector2(12, 1.5), Vector2(18, 12.5), Vector2(6, 12.5)])
		&"waves":
			for row in 3:
				var y := 6.0 + float(row) * 6.0
				_stroke([Vector2(2, y), Vector2(6, y - 3), Vector2(10, y + 1), Vector2(14, y - 3), Vector2(18, y + 1), Vector2(22, y - 2)], 2.0)
		&"ember":
			_fill([Vector2(12, 1.5), Vector2(21, 12), Vector2(12, 22.5), Vector2(3, 12)])
			_fill([Vector2(12, 8), Vector2(16, 12), Vector2(12, 16), Vector2(8, 12)], _cut())
		&"lock":
			_fill([Vector2(5.5, 11), Vector2(18.5, 11), Vector2(18.5, 21.5), Vector2(5.5, 21.5)])
			draw_arc(Vector2(12, 10.5), 4.6, PI, TAU, 16, tint, 2.2, true)
			draw_circle(Vector2(12, 16), 1.6, _cut())
		&"check":
			_stroke([Vector2(4, 12.5), Vector2(10, 18.5), Vector2(20.5, 6)], 3.2)
		&"keyboard":
			_stroke([Vector2(2.5, 6), Vector2(21.5, 6), Vector2(21.5, 18), Vector2(2.5, 18)], 2.0, true)
			for kx: float in [6.0, 10.0, 14.0, 18.0]:
				draw_circle(Vector2(kx, 10), 1.1, tint)
			_stroke([Vector2(7, 14.5), Vector2(17, 14.5)], 2.0)
		&"gamepad":
			_stroke([Vector2(3, 10), Vector2(7, 6), Vector2(17, 6), Vector2(21, 10), Vector2(21.5, 16), Vector2(19, 19), Vector2(15.5, 16), Vector2(8.5, 16), Vector2(5, 19), Vector2(2.5, 16)], 2.0, true)
			_stroke([Vector2(8, 9), Vector2(8, 13)], 1.8)
			_stroke([Vector2(6, 11), Vector2(10, 11)], 1.8)
			draw_circle(Vector2(16, 10), 1.2, tint)
			draw_circle(Vector2(18.5, 12.5), 1.2, tint)
		&"play":
			_fill([Vector2(7, 3.5), Vector2(20.5, 12), Vector2(7, 20.5)])
		&"back":
			_stroke([Vector2(14, 5), Vector2(7, 12), Vector2(14, 19)], 2.6)
			_stroke([Vector2(7.5, 12), Vector2(21, 12)], 2.6)
		&"exit":
			_stroke([Vector2(11, 3), Vector2(4, 3), Vector2(4, 21), Vector2(11, 21)], 2.2)
			_stroke([Vector2(9, 12), Vector2(21, 12)], 2.4)
			_stroke([Vector2(16.5, 7.5), Vector2(21, 12), Vector2(16.5, 16.5)], 2.4)
		&"book":
			_fill([Vector2(2.5, 5), Vector2(11.4, 7), Vector2(11.4, 21), Vector2(2.5, 19)])
			_fill([Vector2(21.5, 5), Vector2(12.6, 7), Vector2(12.6, 21), Vector2(21.5, 19)])
		&"flask":
			_fill([Vector2(9, 2), Vector2(15, 2), Vector2(15, 9), Vector2(21, 20), Vector2(3, 20), Vector2(9, 9)])
			_stroke([Vector2(8, 15), Vector2(16, 15)], 1.6, false, _cut())
		&"dummy":
			draw_arc(Vector2(12, 12), 9.5, 0.0, TAU, 32, tint, 2.0, true)
			draw_arc(Vector2(12, 12), 5.2, 0.0, TAU, 24, tint, 2.0, true)
			draw_circle(Vector2(12, 12), 1.8, tint)
		&"infinity":
			draw_arc(Vector2(7.6, 12), 4.6, 0.0, TAU, 24, tint, 2.6, true)
			draw_arc(Vector2(16.4, 12), 4.6, 0.0, TAU, 24, tint, 2.6, true)
		&"tree":
			_stroke([Vector2(12, 22), Vector2(12, 12)], 2.0)
			_stroke([Vector2(12, 12), Vector2(5, 6)], 2.0)
			_stroke([Vector2(12, 12), Vector2(19, 6)], 2.0)
			for p: Vector2 in [Vector2(5, 5), Vector2(19, 5), Vector2(12, 3), Vector2(12, 22)]:
				draw_circle(p, 2.6, tint)
			_stroke([Vector2(12, 12), Vector2(12, 3)], 2.0)
		&"swords":
			_stroke([Vector2(4, 4), Vector2(20, 20)], 2.6)
			_stroke([Vector2(20, 4), Vector2(4, 20)], 2.6)
			_stroke([Vector2(3, 9), Vector2(9, 3)], 2.0)
			_stroke([Vector2(21, 9), Vector2(15, 3)], 2.0)
		&"scroll":
			_stroke([Vector2(6, 3.5), Vector2(18, 3.5), Vector2(18, 20.5), Vector2(6, 20.5)], 2.0, true)
			for ly: float in [8.5, 12.0, 15.5]:
				_stroke([Vector2(9, ly), Vector2(15, ly)], 1.6)
		&"monitor":
			_stroke([Vector2(3, 4.5), Vector2(21, 4.5), Vector2(21, 16.5), Vector2(3, 16.5)], 2.0, true)
			_stroke([Vector2(9, 21), Vector2(15, 21)], 2.0)
			_stroke([Vector2(12, 16.5), Vector2(12, 21)], 2.0)
		&"sparkle":
			_fill([Vector2(12, 1.5), Vector2(14.2, 9.8), Vector2(22.5, 12), Vector2(14.2, 14.2), Vector2(12, 22.5), Vector2(9.8, 14.2), Vector2(1.5, 12), Vector2(9.8, 9.8)])
		&"chevron_left":
			_stroke([Vector2(15, 4), Vector2(7, 12), Vector2(15, 20)], 3.0)
		&"chevron_right":
			_stroke([Vector2(9, 4), Vector2(17, 12), Vector2(9, 20)], 3.0)
		&"fighter":
			draw_circle(Vector2(12, 6.5), 4.0, tint)
			_fill([Vector2(4, 22), Vector2(5.5, 12.5), Vector2(18.5, 12.5), Vector2(20, 22)])
		_:
			_draw_skill()

func _draw_skill() -> void:
	match kind:
		&"katana_riposte":
			# A descending strike turns back upward against a braced blade.
			_stroke([Vector2(3, 5), Vector2(3, 12), Vector2(6, 16), Vector2(10, 17), Vector2(14, 14)], 2.5)
			_fill([Vector2(11, 11), Vector2(17, 10), Vector2(16, 16)])
			_fill([Vector2(11, 21), Vector2(9, 19), Vector2(19, 5), Vector2(22, 2), Vector2(21, 8)])
		&"katana_single_point":
			# A single long, straight thrust trailing two lines of displaced air.
			_fill([Vector2(3, 12), Vector2(8, 9), Vector2(16, 10), Vector2(22, 12), Vector2(14, 14), Vector2(7, 14)])
			_stroke([Vector2(2, 7), Vector2(9, 7)], 1.8)
			_stroke([Vector2(3, 17), Vector2(11, 17)], 1.8)
		&"katana_epitaph_cut":
			# A planted seal with the narrow, open seam cut out of its face.
			_fill([Vector2(4, 21), Vector2(4, 7), Vector2(9, 3), Vector2(15, 3), Vector2(11, 9), Vector2(12, 12), Vector2(7, 21)])
			_fill([Vector2(18, 4), Vector2(20, 7), Vector2(20, 21), Vector2(10, 21), Vector2(15, 12), Vector2(14, 9)])
		&"gauntlets_armor_break":
			_fill([Vector2(4, 6), Vector2(11, 3), Vector2(12, 8), Vector2(9, 11), Vector2(12, 13), Vector2(9, 19), Vector2(4, 14)])
			_fill([Vector2(14, 3), Vector2(21, 6), Vector2(21, 13), Vector2(12, 22), Vector2(15, 13), Vector2(12, 11), Vector2(15, 8)])
			_stroke([Vector2(1.5, 8), Vector2(3, 9)], 1.7)
		&"gauntlets_quake":
			# Hammer point and receding, horizontal shock fronts.
			_fill([Vector2(9, 2), Vector2(15, 2), Vector2(15, 7), Vector2(18, 7), Vector2(12, 13), Vector2(6, 7), Vector2(9, 7)])
			_stroke([Vector2(6, 12), Vector2(3, 15), Vector2(8, 18), Vector2(16, 18), Vector2(21, 15), Vector2(18, 12)], 2.1)
			_stroke([Vector2(2, 18), Vector2(7, 21), Vector2(17, 21), Vector2(22, 18)], 1.7)
		&"gauntlets_anvil_gate":
			# Heavy horn, waist and foot form a single stepped anvil.
			_fill([Vector2(2, 7), Vector2(9, 7), Vector2(9, 5), Vector2(22, 5), Vector2(22, 10),
				Vector2(17, 11), Vector2(15, 14), Vector2(15, 17), Vector2(19, 19), Vector2(19, 21),
				Vector2(6, 21), Vector2(6, 19), Vector2(10, 17), Vector2(10, 13), Vector2(6, 12)])
			_stroke([Vector2(11, 8), Vector2(19, 8)], 1.4, false, _cut())
		&"twin_blades_pass":
			# Paired forward-swept cuts: parallel motion, not a crossed stance.
			_fill([Vector2(2, 19), Vector2(4, 13), Vector2(15, 3), Vector2(12, 9), Vector2(8, 15)])
			_fill([Vector2(7, 22), Vector2(9, 16), Vector2(22, 5), Vector2(19, 12), Vector2(14, 18)])
		&"twin_blades_ash_frost_ring":
			draw_arc(Vector2(12, 12), 7.2, deg_to_rad(20), deg_to_rad(175), 17, tint, 2.8, true)
			draw_arc(Vector2(12, 12), 7.2, deg_to_rad(205), deg_to_rad(352), 17, tint, 2.8, true)
			_fill([Vector2(2, 14), Vector2(3, 7), Vector2(5, 9), Vector2(8, 6), Vector2(6, 14)])
			_fill([Vector2(19, 8), Vector2(22, 12), Vector2(19, 16), Vector2(16, 12)])
		&"twin_blades_cross_weave":
			_fill([Vector2(2, 3), Vector2(8, 5), Vector2(22, 20), Vector2(19, 22), Vector2(14, 15)])
			# A narrow break makes the other cut pass over, like woven bands.
			_stroke([Vector2(3, 21), Vector2(19, 5)], 5.8, false, _cut())
			_fill([Vector2(2, 22), Vector2(6, 15), Vector2(17, 5), Vector2(22, 2), Vector2(19, 9), Vector2(8, 18)])
		&"chain_whip_hook_pull":
			draw_circle(Vector2(5, 4), 1.7, tint)
			draw_circle(Vector2(8.5, 7), 1.7, tint)
			_stroke([Vector2(11, 9), Vector2(15, 12), Vector2(16, 16), Vector2(14, 19.5), Vector2(10, 21), Vector2(6, 19), Vector2(5.5, 15)], 2.6)
			_fill([Vector2(3, 17), Vector2(5, 10), Vector2(8, 15)])
		&"chain_whip_cyclone":
			# A single coiling chain, with a weighted end.
			_stroke([Vector2(11, 12), Vector2(13, 10), Vector2(16, 11), Vector2(17, 14), Vector2(15, 17),
				Vector2(10, 18), Vector2(6, 15), Vector2(5, 10), Vector2(8, 5.5), Vector2(14, 4), Vector2(19, 7), Vector2(21, 12)], 2.1)
			draw_circle(Vector2(21, 14), 2.1, tint)
		&"chain_whip_reave_line":
			# Opposing sweeps push bodies onto one central, dotted axis.
			_stroke([Vector2(3, 4), Vector2(7, 8), Vector2(16, 9)], 2.3)
			_stroke([Vector2(3, 20), Vector2(7, 16), Vector2(16, 15)], 2.3)
			_fill([Vector2(14, 5.5), Vector2(21, 9.5), Vector2(14, 10.5)])
			_fill([Vector2(14, 13.5), Vector2(21, 14.5), Vector2(14, 18.5)])
			for x: int in [5, 10, 15, 20]:
				draw_circle(Vector2(x, 12), 1.0, tint)
		&"bow_scatter":
			# Five shots fan out from one nock.
			for end: Vector2 in [Vector2(2, 9), Vector2(7, 5), Vector2(12, 2), Vector2(17, 5), Vector2(22, 9)]:
				var step: Vector2 = (end - Vector2(12, 21)).normalized()
				var side: Vector2 = step.orthogonal()
				_stroke([Vector2(12, 21), end - step * 2.5], 1.55)
				_fill([end, end - step * 4.2 + side * 1.65, end - step * 4.2 - side * 1.65])
		&"bow_piercing":
			# One broadhead visibly passes through two transverse obstacles.
			_stroke([Vector2(4, 20), Vector2(18, 6)], 2.3)
			_fill([Vector2(14, 5), Vector2(22, 2), Vector2(19, 10)])
			_stroke([Vector2(4, 11), Vector2(8, 15)], 2.1)
			_stroke([Vector2(10, 17), Vector2(13, 20)], 2.1)
			_stroke([Vector2(9, 6), Vector2(12.2, 9.2)], 2.1)
			_stroke([Vector2(15, 12), Vector2(18, 15)], 2.1)
		&"bow_twin_rail":
			# Parallel shots, deliberately open through the centre.
			for y: float in [7.0, 17.0]:
				_stroke([Vector2(3, y), Vector2(17, y)], 2.3)
				_fill([Vector2(15, y - 3.3), Vector2(22, y), Vector2(15, y + 3.3)])
		&"unknown_skill":
			_stroke([Vector2(5, 4), Vector2(17, 4), Vector2(20, 7), Vector2(20, 20), Vector2(4, 20), Vector2(4, 7)], 1.8, true)
			_stroke([Vector2(9, 9), Vector2(11, 7.5), Vector2(14.5, 8), Vector2(15, 10.5), Vector2(12, 13)], 1.8)
			draw_circle(Vector2(12, 16), 1.25, tint)
