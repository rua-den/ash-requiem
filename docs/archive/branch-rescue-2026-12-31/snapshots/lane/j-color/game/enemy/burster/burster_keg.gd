extends Node3D
## The burster's powder keg, hugged in front of the belly, with a fuse spark that follows the fuse. Presentation only.
## A child of the burster's Body, so the death dissolve takes it; it rides the chest bone through every clip.

const ArmHold := preload("res://game/enemy/models/enemy_arm_hold.gd")
const Ring := preload("res://game/enemy/burster/burster_ring.gd")
## Body space, over the idle pose: wide enough to show past both sides of the body from behind.
const CENTER := Vector3(0.0, 0.93, -0.5)
const RADIUS := 0.5
const HEIGHT := 0.8
const HAND_X := 0.52
## A second, smaller keg strapped to the back, so it reads as a bomb carrier from behind too (offset from CENTER).
const BACK := Vector3(0.0, 0.12, 0.92)
const BACK_SIZE := 0.85
const FUSE_TIP := Vector3(0.24, 0.72, -0.14)
const ARMS: Array = [["upperarm.l", "lowerarm.l", "hand.l"], ["upperarm.r", "lowerarm.r", "hand.r"]]
## The bomb is the only warm thing on the charred body: red-hot wood, with a low glow of its own.
const WOOD := Color(0.6, 0.16, 0.04)
const WOOD_GLOW := 0.3
const BANDS := Color(0.3, 0.33, 0.4)
## Pale canvas straps over the shoulders: the kegs stay on the chest when the arms let go, and this shows why.
const STRAP := Color(0.52, 0.42, 0.27)
## One side's strap, keg space: down the front keg, over the shoulder, down the back keg.
const STRAP_PATH: Array[Vector3] = [Vector3(0.2, -0.3, -0.52), Vector3(0.24, 0.42, -0.52), Vector3(0.36, 0.55, 0.0),
	Vector3(0.4, 0.55, 0.62), Vector3(0.3, 0.5, 1.3)]

var spark: MeshInstance3D
var _owner: AshGrunt
var _hold: ArmHold
var _spark_material: StandardMaterial3D
## The keg's place relative to the chest bone.
var _seat := Transform3D.IDENTITY

## Called before the grunt's own setup, so the shared presenter gives these meshes the dissolving body shader.
func build() -> void:
	name = "Keg"
	position = CENTER
	var wood := SurfaceTool.new()
	var iron := SurfaceTool.new()
	_barrel(wood, iron, Vector3.ZERO, 1.0)
	_barrel(wood, iron, BACK, BACK_SIZE)
	var cord_from := Vector3(0.0, HEIGHT * 0.5, 0.0)
	var cord := FUSE_TIP - cord_from
	iron.append_from(_cylinder(0.035, 0.035, cord.length()), 0,
		Transform3D(Basis(Quaternion(Vector3.UP, cord.normalized())), cord_from + cord * 0.5))
	_part("Wood", wood.commit(), WOOD, WOOD_GLOW)
	_part("Iron", iron.commit(), BANDS)
	_part("Strap", _straps(), STRAP)

func _straps() -> ArrayMesh:
	var strap := SurfaceTool.new()
	for side: float in [-1.0, 1.0]:
		for i in STRAP_PATH.size() - 1:
			var from := STRAP_PATH[i] * Vector3(side, 1.0, 1.0)
			var along := STRAP_PATH[i + 1] * Vector3(side, 1.0, 1.0) - from
			var box := BoxMesh.new()
			box.size = Vector3(0.09, along.length() + 0.06, 0.05)
			strap.append_from(box, 0, Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())), from + along * 0.5))
	return strap.commit()

func _barrel(wood: SurfaceTool, iron: SurfaceTool, at: Vector3, size: float) -> void:
	var grow := Basis.from_scale(Vector3.ONE * size)
	for part: Array in [[RADIUS, RADIUS * 0.82, -HEIGHT * 0.33], [RADIUS, RADIUS, 0.0], [RADIUS * 0.82, RADIUS, HEIGHT * 0.33]]:
		wood.append_from(_cylinder(part[0], part[1], HEIGHT * 0.34), 0, Transform3D(grow, at + Vector3(0.0, part[2], 0.0) * size))
	for y: float in [-HEIGHT * 0.3, HEIGHT * 0.3]:
		iron.append_from(_cylinder(RADIUS * 0.99, RADIUS * 0.99, 0.12), 0, Transform3D(grow, at + Vector3(0.0, y, 0.0) * size))
	iron.append_from(_cylinder(RADIUS * 0.6, RADIUS * 0.6, 0.04), 0, Transform3D(grow, at + Vector3(0.0, HEIGHT * 0.51, 0.0) * size))

## After the grunt's setup: takes the keg out of the hit and telegraph tint (it stays dark against the hot body),
## lights the spark and puts both arms round it.
func setup(owner_enemy: AshGrunt, tinted: Array) -> void:
	_owner = owner_enemy
	var own: Array = get_children().map(func(c: MeshInstance3D) -> Material: return c.material_override)
	for i in range(tinted.size() - 1, -1, -1):
		if own.has(tinted[i]["mat"]):
			tinted.remove_at(i)
	# A three-pointed star, not a ball.
	var ember := SurfaceTool.new()
	var ray := BoxMesh.new()
	ray.size = Vector3(0.3, 0.05, 0.05)
	for turn: Basis in [Basis.IDENTITY, Basis(Vector3.BACK, PI / 3.0), Basis(Vector3.BACK, -PI / 3.0)]:
		ember.append_from(ray, 0, Transform3D(turn, Vector3.ZERO))
	var core := SphereMesh.new()
	core.radius = 0.07
	core.height = 0.14
	core.radial_segments = 6
	core.rings = 3
	ember.append_from(core, 0, Transform3D.IDENTITY)
	_spark_material = StandardMaterial3D.new()
	_spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_spark_material.albedo_color = Ring.FUSE_COLOR
	spark = MeshInstance3D.new()
	spark.name = "Spark"
	spark.mesh = ember.commit()
	spark.material_override = _spark_material
	spark.position = FUSE_TIP
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spark)
	var skeleton: Skeleton3D = owner_enemy.model.skeleton
	_hold = ArmHold.new()
	_hold.name = "KegArms"
	skeleton.add_child(_hold)
	_hold.frame = get_parent() as Node3D
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_hold.add_arm(skeleton, ARMS[i], CENTER + Vector3(side * HAND_X, 0.0, 0.0), Vector3(side, -0.6, 0.3))
	_seat = _hold.bone_in_frame("chest").affine_inverse() * transform
	_hold.drive = _drive
	_hold.placed = _place

## Gone with the burst.
func vanish() -> void:
	visible = false

func reset() -> void:
	visible = true
	transform = Transform3D(Basis.IDENTITY, CENTER)
	_hold.want = 1.0
	_hold.weight = 1.0
	_light(0.0, false)

## The arms let go when the body is hit, broken, launched or dying.
func _drive(_delta: float) -> void:
	_hold.want = 0.0 if _owner.state in [AshGrunt.State.HITSTUN, AshGrunt.State.STAGGER, AshGrunt.State.AIRBORNE,
		AshGrunt.State.GETUP, AshGrunt.State.DEAD] else 1.0
	var lit: bool = _owner.state == AshGrunt.State.WINDUP
	_light(clampf(_owner._timer / _owner._windup_len, 0.0, 1.0) if lit else 0.0, lit and _owner._cue_lit())
	spark.visible = _owner.state != AshGrunt.State.DEAD

func _place() -> void:
	transform = _hold.bone_in_frame("chest") * _seat
	for i in 2:
		_hold.aim(i, transform * Vector3((-1.0 if i == 0 else 1.0) * HAND_X, 0.0, 0.0))

## An ember at rest; while the fuse burns it swells and flickers, and turns to the cue colour in the last ticks.
func _light(progress: float, cue: bool) -> void:
	var size := 1.0
	if progress > 0.0:
		size = (1.3 + 0.7 * progress) * (1.0 + 0.2 * sin(progress * 90.0))
	spark.scale = Vector3.ONE * (size * (1.25 if cue else 1.0))
	spark.rotation.z = progress * 14.0
	_spark_material.albedo_color = Ring.CUE_COLOR if cue else Ring.FUSE_COLOR

func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 0
	return mesh

func _part(part_name: String, mesh: Mesh, color: Color, glow := 0.0) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
