extends RefCounted
## X = centre line, Y = surface elevation, Z = longitudinal station,
## W = full deck width. Linear between stations, exactly like the convex deck.
## Straight mouths at each gate are intentional; the operating mechanisms stay square.
const FIELD: Array[Vector4] = [
	Vector4(0, 0, 13, 14), Vector4(1.7, 0.30, 7, 12.3),
	Vector4(2.4, 0.65, 3, 11.4), Vector4(0.7, 0.35, -0.7, 10.5),
	Vector4(-2.5, 0.1, -5, 10.2), Vector4(-3.0, 0.1, -8, 10.8),
	Vector4(-1.2, 0.45, -11.7, 11.6), Vector4(0, 0, -14, 14),
]
const CANAL: Array[Vector4] = [
	Vector4(-16, 3, -36, 8.6), Vector4(-15.2, 0.5, -40, 8.6),
	Vector4(-17.3, -1.75, -44, 8.6), Vector4(-18.6, -1.5, -48, 8.0),
	Vector4(-18.6, -1.5, -53, 8.0), Vector4(-18.6, -1.5, -56, 9.1),
	Vector4(-15.15, -1.7, -61, 9.1), Vector4(-14.6, -1.95, -65, 8.6),
	Vector4(-16, -2, -70, 8.6), Vector4(-16, -2, -77, 8.6),
]
const WEIR: Array[Vector4] = [
	Vector4(16, 3, -36, 8.6), Vector4(14.9, 5.65, -40.5, 8.3),
	Vector4(17.3, 7.75, -44, 8.6), Vector4(19, 9.25, -48, 8.6),
	Vector4(19, 9.25, -53.5, 8.8), Vector4(17.2, 9.0, -56.5, 9.0),
	Vector4(14.15, 8.45, -61, 8.8), Vector4(14.15, 8.45, -64, 8.6),
	Vector4(16, 8, -68, 8.6), Vector4(16, 8, -71, 4.6),
	Vector4(16, 8, -74, 4.6), Vector4(17.5, 8.5, -77, 8.6),
	Vector4(18.3, 8.75, -80, 8.6), Vector4(16, 8, -87, 8.6),
	Vector4(16, 8, -88, 6.4), Vector4(16, 5, -102, 6.4),
]
const FORGE: Array[Vector4] = [
	Vector4(0, 8, 12, 16), Vector4(1.45, 8.4, 6, 13.0),
	Vector4(2.1, 8.7, 3, 12.5), Vector4(2.1, 8.7, -6.3, 12.5),
	Vector4(-1.9, 9.3, -12, 13.4), Vector4(-1.9, 9.3, -21, 13.4),
	Vector4(0.8, 8.8, -24, 14.4), Vector4(0, 8, -28.5, 16),
	Vector4(0, 8, -35.5, 16), Vector4(0, 8, -39.2, 16),
]
const COURT: Array[Vector4] = [
	Vector4(0, 12, -79, 6), Vector4(-1.5, 12, -83, 12.4),
	Vector4(-2, 12, -87, 18.2), Vector4(-0.8, 12, -90, 21.8),
	Vector4(0.85, 12, -96, 21.7), Vector4(1.35, 12, -100, 19.4),
	Vector4(0.5, 12, -104, 18), Vector4(0, 12, -108, 14),
]

static func sample(rows: Array[Vector4], z: float) -> Vector4:
	for index: int in range(1, rows.size()):
		if z >= rows[index].z:
			var south: Vector4 = rows[index - 1]
			var north: Vector4 = rows[index]
			return south.lerp(north, clampf(inverse_lerp(south.z, north.z, z), 0.0, 1.0))
	return rows.back()

## Lift attachment points by the same change in elevation as their deck,
## retaining intentional offsets (the cart sits on the surface; its collider centre does not).
static func locate(stage: int, authored: Vector3) -> Vector3:
	var z: float = authored.z
	var section: Vector4
	var base: Vector3
	if stage == 1 and z >= -14.0 and z <= 13.0:
		section = sample(FIELD, z)
	elif stage == 1 and z <= -36.0 and z >= -77.0 and authored.x <= -10.0 and authored.x >= -20.5:
		section = sample(CANAL, z)
		base = Vector3(-16, lerpf(3, -2, clampf((-z - 36) / 8.0, 0, 1)), 0)
	elif stage == 1 and z <= -36.0 and z >= -88.0 and authored.x >= 10.0:
		section = sample(WEIR, z)
		base = Vector3(16, lerpf(3, 8, clampf((-z - 36) / 8.0, 0, 1)), 0)
	elif stage == 2 and z >= -39.2 and z <= 12.0:
		section = sample(FORGE, z)
		base = Vector3(0, 8, 0)
	elif stage == 2 and z <= -79 and z >= -108:
		section = sample(COURT, z)
		base = Vector3(0, 12, 0)
	else:
		return authored
	return authored + Vector3(section.x - base.x, section.y - base.y, 0)
