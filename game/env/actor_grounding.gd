class_name AshActorGrounding
extends Node3D
## Presentation only. Grounds fighters in the arena: a soft contact shadow under the player
## and every live enemy, plus a small warm "carried ember" light that lifts the floor around the
## player so a dark silhouette never sits on dark stone. It only reads positions from the arena.

const MAX_SHADOWS := 20
const LIGHT_HEIGHT := 2.6
const SHADOW_Y := 0.018
## Hero readability (presentation only): a thin warm contact ring on the floor and a cool fill light from the camera side,
## so the player's dark silhouette separates from the mauve stone at the game camera.
const RING_Y := 0.026
const RING_RADIUS := 0.78
const RING_COLOR := Color(1.0, 0.8, 0.55, 0.5)
## Art direction (revert: empty this table): the ring is tinted per fighter so the knight and the warden read apart at the game camera.
const FIGHTER_RING_COLORS := {
	&"warden": Color(0.5, 0.78, 1.0, 0.6),
	&"kagari": Color(0.78, 0.55, 1.0, 0.55),
	&"nokori": Color(1.0, 0.5, 0.2, 0.55),
}
const FILL_OFFSET := Vector3(0.0, 2.3, 1.9) # metres from the player, rotated to the camera's side

var _arena: Node
var _quads: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _fill: OmniLight3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _ring_for: StringName = &""
static var _ring_tex: ImageTexture

func _ready() -> void:
	_arena = get_parent()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.62)
	mat.albedo_texture = AshArenaEnvironment.soft_dot()
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	qm.orientation = PlaneMesh.FACE_Y
	qm.material = mat
	for i in MAX_SHADOWS:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_quads.append(mi)
	_light = OmniLight3D.new()
	_light.name = "EmberCarry"
	_light.light_color = Color(1.0, 0.64, 0.38)
	_light.light_energy = 1.1
	_light.omni_range = 6.5
	_light.omni_attenuation = 1.4
	_light.light_specular = 0.0
	_light.shadow_enabled = false
	_light.light_volumetric_fog_energy = 0.0
	add_child(_light)
	_fill = OmniLight3D.new()
	_fill.name = "HeroFill"
	_fill.light_color = Color(0.7, 0.74, 1.0)
	_fill.light_energy = 0.75
	_fill.omni_range = 4.2
	_fill.omni_attenuation = 1.2
	_fill.light_specular = 0.0
	_fill.shadow_enabled = false
	_fill.light_volumetric_fog_energy = 0.0
	add_child(_fill)
	var ring_holder := Node3D.new()
	ring_holder.name = "HeroRing"
	add_child(ring_holder)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = RING_COLOR
	ring_mat.albedo_texture = ring_texture()
	_ring_mat = ring_mat
	ring_mat.disable_receive_shadows = true
	var ring_mesh := QuadMesh.new()
	ring_mesh.size = Vector2(RING_RADIUS * 2.0, RING_RADIUS * 2.0)
	ring_mesh.orientation = PlaneMesh.FACE_Y
	ring_mesh.material = ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	ring_holder.add_child(_ring)

## White ring with soft edges (alpha-free: drawn additively, so the colour carries the intensity).
static func ring_texture() -> ImageTexture:
	if _ring_tex == null:
		var n := 128
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5).length() * 2.0
				var line := clampf(1.0 - absf(d - 0.9) / 0.07, 0.0, 1.0)
				var halo := clampf(1.0 - absf(d - 0.8) / 0.22, 0.0, 1.0) * 0.18
				var a := clampf(maxf(line * line * (3.0 - 2.0 * line), halo), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_ring_tex = ImageTexture.create_from_image(img)
	return _ring_tex

func _process(_delta: float) -> void:
	var used := 0
	var player: Variant = _arena.get("player")
	if player is Node3D:
		var motor := (player as Node3D).get_node_or_null("Motor") as Node3D
		var at: Node3D = motor if motor != null else player as Node3D
		used = _place(used, at.global_position, 0.62)
		_light.global_position = Vector3(at.global_position.x, LIGHT_HEIGHT, at.global_position.z)
		_place_hero_readability(at.global_position)
	var foes: Variant = _arena.get("grunts")
	if foes is Array:
		for g in foes:
			if used >= MAX_SHADOWS:
				break
			if g is Node3D and is_instance_valid(g) and (g as Node3D).is_inside_tree() and (g as Node3D).visible:
				used = _place(used, (g as Node3D).global_position, 0.7)
	for i in range(used, _quads.size()):
		_quads[i].visible = false

## The fill sits toward the camera (so it lights the faces the camera sees); the ring hugs the floor under the player.
func _place_hero_readability(at: Vector3) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var yaw := cam.global_rotation.y if cam != null else 0.0
	_fill.global_position = at + Vector3(0.0, FILL_OFFSET.y, 0.0) + Vector3(0.0, 0.0, FILL_OFFSET.z).rotated(Vector3.UP, yaw)
	var fighter: StringName = _fighter_of(_arena.get("player"))
	if fighter != _ring_for:
		_ring_for = fighter
		_ring_mat.albedo_color = FIGHTER_RING_COLORS.get(fighter, RING_COLOR)
	var h := maxf(at.y, 0.0)
	_ring.visible = h < 1.2
	_ring.global_position = Vector3(at.x, RING_Y, at.z)
	var k := 1.0 / (1.0 + h * 0.9)
	_ring.scale = Vector3(k, 1.0, k)

## The fighter id CharacterRegistry.apply_to stamped on the player (no file read per frame).
func _fighter_of(player: Variant) -> StringName:
	return StringName(player.get_meta("character_id", &"")) if player is Node else &""

## Shadow shrinks and fades with height above the floor (jumps, launches).
func _place(slot: int, pos: Vector3, radius: float) -> int:
	var h := maxf(pos.y, 0.0)
	var k := 1.0 / (1.0 + h * 0.9)
	var q := _quads[slot]
	q.visible = true
	q.global_position = Vector3(pos.x, SHADOW_Y, pos.z)
	var d := radius * 2.0 * k
	q.scale = Vector3(d * 1.25, 1.0, d)
	return slot + 1
