class_name AshDemonKagariBody
extends Node3D
## Demon Kagari's body: the R34 model as an enemy, without the player controller, KagariKit or BowShooter.
## Presentation only. The owner says which pose and how long it lasts; hit flash, cue tint and dissolve go through
## `look`, the same AshEnemyBodyPresenter every enemy uses. `set_demon(false)` is the human form: no horns, no eye
## glow, cloth at its authored colour, size 1.0. All materials are made here, per instance; shared ones are not touched.
## Faces -Z, origin on the floor.

const MODEL_SCENE := preload("res://game/campaign/garden/boss/garden_kagari_model.tscn")
const SHADER := preload("res://game/campaign/garden/boss/kagari_demon.gdshader")
const WHIP_SCENE := preload("res://game/weapons/chain_whip/whip_rig.tscn")
const BLEND := 0.14
## Cloth that darkens on the demon, by material name.
const CLOTH := ["Hood", "Cape", "Fald", "Lap", "Velvet", "InkedWeft", "Fold"]
const LEATHER := ["Leather", "GloveHide", "SolesAndCloth"]
const CLOTH_DARK := Color(0.55, 0.42, 0.48)
const LEATHER_DARK := Color(0.66, 0.62, 0.66)
const EYE_COLOR := Color(1.0, 0.06, 0.03)
const HORN_COLOR := Color(0.045, 0.03, 0.035)
const HORN_RIM := Color(1.0, 0.2, 0.12)
const BODY_RIM := Color(0.9, 0.12, 0.1)
## Only these parts cast a shadow: trim is invisible in the shadow map and costs a draw per surface there.
const SHADOW_PARTS := ["Superhero_Female", "K_Cape", "K_Hood", "K_Outfit", "K_Boots", "K_Mantle"]
## The sweep clip and where in it the hand is fastest.
const SWEEP_CLIP := "KGR_Slash_Diag_LR_V1"
const RETURN_CLIP := "KGR_Slash_Diag_RL_V1"
const SWEEP_CONTACT := 14.0 / 30.0
const RETURN_CONTACT := 13.0 / 31.0
## How far behind her the chain trails before the sweep, and how far past it follows through.
const WHIP_WIND := deg_to_rad(95.0)
const WHIP_FOLLOW := deg_to_rad(80.0)

enum Pose { IDLE, WALK, SWEEP_WINDUP, SWEEP, DRAW, RELEASE, STAGGER, COLLAPSE }

var look := AshEnemyBodyPresenter.new()
var model: KagariR34Model
var demon := true
var pose: Pose = Pose.IDLE
## Size of the demon form. The human form is always 1.0.
var demon_size := 1.25
var load_ms := 0.0
var _clip := ""
var _speed := 1.0
var _time := 0.0
var _duration := 0.0
var _mirrored := false
var _whip: WhipRig
var _bow: AshBowMesh
var _back: BoneAttachment3D
var _hip: BoneAttachment3D
var _demon_parts: Array[Node3D] = []
## [{mat, demon: Color, human: Color, rim: float, eye: bool}]
var _surfaces: Array[Dictionary] = []
var _draw := 0.0
var _draw_target := 0.0
var _pull := 0.0
var _recoil := 0.0

func _ready() -> void:
	var started := Time.get_ticks_usec()
	model = MODEL_SCENE.instantiate() as KagariR34Model
	model.position.y = 0.9 # the model hangs 0.9 m under its mount, like under the player capsule
	add_child(model)
	model.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_convert_materials()
	_build_demon_parts()
	_build_weapons()
	load_ms = float(Time.get_ticks_usec() - started) / 1000.0
	set_demon(demon)
	play(Pose.IDLE)

# ---- form -------------------------------------------------------------------

func set_demon(on: bool) -> void:
	demon = on
	for part in _demon_parts:
		part.visible = on
	for s: Dictionary in _surfaces:
		var m: ShaderMaterial = s["mat"]
		var base: Color = s["demon"] if on else s["human"]
		m.set_shader_parameter(&"albedo", base)
		m.set_shader_parameter(&"rim_energy", float(s["rim"]) if on else 0.0)
		if s["eye"]:
			m.set_shader_parameter(&"base_energy", 3.0 if on else 0.0)
		if s.has("entry"):
			(s["entry"] as Dictionary)["base"] = base
	set_size(demon_size)

func set_size(size: float) -> void:
	demon_size = size
	scale = Vector3.ONE * (size if demon else 1.0)

# ---- poses ------------------------------------------------------------------

## `seconds` is how long the pose takes (windup, sweep, draw, release); 0 for held poses.
func play(p: Pose, seconds := 0.0, mirrored := false) -> void:
	pose = p
	_time = 0.0
	_duration = seconds
	_mirrored = mirrored
	_draw_target = 0.0
	match p:
		Pose.IDLE:
			_start("Idle", 1.0)
		Pose.WALK:
			_start("Walk", 1.0)
		Pose.SWEEP_WINDUP:
			var clip := RETURN_CLIP if mirrored else SWEEP_CLIP
			var contact := RETURN_CONTACT if mirrored else SWEEP_CONTACT
			_start(clip, _length(clip) * contact * 0.6 / maxf(seconds, 0.05))
		Pose.SWEEP:
			# Continues the windup clip: no restart.
			var clip := RETURN_CLIP if mirrored else SWEEP_CLIP
			_speed = _length(clip) * 0.45 / maxf(seconds, 0.05)
			model.animation_player.speed_scale = _speed
		Pose.DRAW:
			_draw_target = 1.0
			_start("Idle", 0.3)
		Pose.RELEASE:
			_draw_target = 1.0
			_recoil = 1.0
			_pull = 0.0
		Pose.STAGGER:
			_start("Hit_Chest", _length("Hit_Chest") / maxf(seconds, 0.6))
		Pose.COLLAPSE:
			_start("Death01", 1.0)
	_place_weapons_for(p)

## Holds the animation during hitstop.
func set_frozen(frozen: bool) -> void:
	model.animation_player.speed_scale = 0.0 if frozen else _speed
	_whip.set_process(not frozen)

func _start(clip: String, speed: float) -> void:
	_clip = clip
	_speed = speed
	model.animation_player.speed_scale = speed
	model.animation_player.play(clip, BLEND)
	model.animation_player.seek(0.0, false)

func _length(clip: String) -> float:
	return model.animation_player.get_animation(clip).length

# ---- per tick ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_time += delta
	_draw = move_toward(_draw, _draw_target, delta * (4.0 if _draw_target > _draw else 5.0))
	_recoil = maxf(_recoil - delta * 4.5, 0.0)
	if pose == Pose.DRAW:
		_pull = 0.3 * clampf(_time / maxf(_duration, 0.05), 0.0, 1.0)
	elif pose != Pose.RELEASE:
		_pull = move_toward(_pull, 0.0, delta * 3.0)
	model.bow_pose.set_state(_draw, _pull, _recoil, _bow_in_hand())
	if _bow_in_hand():
		_bow.set_pull(snappedf(_pull, 0.004))
	_drive_whip()

func _process(_delta: float) -> void:
	_mount_weapons()

func _bow_in_hand() -> bool:
	return pose == Pose.DRAW or pose == Pose.RELEASE

## 0..1 through the current pose.
func _progress() -> float:
	return clampf(_time / maxf(_duration, 0.05), 0.0, 1.0)

## Chain heading relative to her facing (positive = her left), then reach, curl, droop.
func _whip_shape() -> Array[float]:
	var side := -1.0 if _mirrored else 1.0
	match pose:
		Pose.SWEEP_WINDUP:
			var k := smoothstep(0.0, 0.7, _progress())
			return [lerpf(0.3, WHIP_WIND, k) * side, lerpf(0.35, 0.62, k), -1.5 * side * k, 0.55]
		Pose.SWEEP:
			var k := smoothstep(0.0, 1.0, _progress())
			return [lerpf(WHIP_WIND, -WHIP_FOLLOW, k) * side, 1.0, (1.0 - k * 0.5) * 0.9 * side, 0.45]
		Pose.STAGGER, Pose.COLLAPSE:
			return [-0.5, 0.45, 1.6, 1.4]
		_:
			return [-0.35, 0.14, 5.6, 0.35]

func _drive_whip() -> void:
	if _bow_in_hand():
		return
	var shape := _whip_shape()
	_whip.curl = shape[2]
	_whip.reach = shape[1]
	_whip.droop = shape[3]

func _mount_weapons() -> void:
	if not is_inside_tree():
		return
	var facing := -global_basis.z.normalized()
	if _bow_in_hand():
		var aim := facing
		var z := aim.cross(Vector3.UP).normalized()
		var basis := Basis(aim, z.cross(aim).normalized(), z)
		_bow.root.global_transform = Transform3D(basis * Basis.from_scale(Vector3.ONE * scale.x), model.palm_position(true))
		return
	var yaw := atan2(-facing.z, facing.x) + float(_whip_shape()[0])
	# A sweeping chain stays at world size whatever her size: its reach is the arc's.
	_whip.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -0.12), model.palm_position(false))

# ---- build ------------------------------------------------------------------

func _convert_materials() -> void:
	look.body = null
	for node: Node in model.visual.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var eyes := String(mi.name) == "Eyes"
		if not String(mi.name) in SHADOW_PARTS:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface: int in mi.mesh.get_surface_count():
			var src := mi.get_active_material(surface) as BaseMaterial3D
			if src == null:
				continue
			var m := _material_from(src)
			var tone := Color.WHITE
			if _named(src.resource_name, CLOTH):
				tone = CLOTH_DARK
			elif _named(src.resource_name, LEATHER):
				tone = LEATHER_DARK
			var human := src.albedo_color
			if eyes:
				m.set_shader_parameter(&"base_emission", EYE_COLOR)
			var record := {"mat": m, "human": human, "demon": human * tone, "rim": 0.0, "eye": eyes}
			if _named(src.resource_name, CLOTH):
				record["rim"] = 0.6
				m.set_shader_parameter(&"rim_color", BODY_RIM)
			_add_surface(record)
			mi.set_surface_override_material(surface, m)

static func _named(name: String, parts: Array) -> bool:
	for part: String in parts:
		if name.contains(part):
			return true
	return false

func _material_from(src: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"albedo_texture", src.albedo_texture)
	if src.normal_enabled and src.normal_texture != null:
		m.set_shader_parameter(&"use_normal", true)
		m.set_shader_parameter(&"normal_texture", src.normal_texture)
		m.set_shader_parameter(&"normal_scale", src.normal_scale)
	m.set_shader_parameter(&"roughness", src.roughness)
	m.set_shader_parameter(&"metallic", src.metallic)
	if src.roughness_texture != null:
		m.set_shader_parameter(&"roughness_texture", src.roughness_texture)
		m.set_shader_parameter(&"roughness_mask", _channel(src.roughness_texture_channel))
	if src.metallic_texture != null:
		m.set_shader_parameter(&"metallic_texture", src.metallic_texture)
		m.set_shader_parameter(&"metallic_mask", _channel(src.metallic_texture_channel))
	return m

static func _channel(channel: int) -> Vector4:
	var mask := Vector4.ZERO
	mask[mini(channel, 3)] = 1.0
	return mask

func _add_surface(record: Dictionary) -> void:
	var entry := {"mat": record["mat"], "base": record["demon"]}
	record["entry"] = entry
	_surfaces.append(record)
	look.mats.append(entry)
	look.all_mats.append(record["mat"])

## Two short black horns curving back through the hood, on the head bone.
func _build_demon_parts() -> void:
	var head := model.wearable_attachment("Head")
	var rest := model.skeleton.get_bone_global_rest(model.skeleton.find_bone("Head"))
	for side: float in [-1.0, 1.0]:
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"roughness", 0.35)
		m.set_shader_parameter(&"rim_color", HORN_RIM)
		_add_surface({"mat": m, "human": HORN_COLOR, "demon": HORN_COLOR, "rim": 3.0, "eye": false})
		var horn := MeshInstance3D.new()
		horn.name = "Horn" + ("L" if side > 0.0 else "R")
		# Skeleton space: +Z forward, +Y up. Root inside the hood, rising, then curving back.
		horn.mesh = _horn_mesh(Vector3(0.07 * side, 1.735, 0.05), Vector3(0.23 * side, 1.9, 0.09), Vector3(0.19 * side, 2.05, -0.05), 0.046)
		horn.material_override = m
		horn.transform = rest.affine_inverse()
		head.add_child(horn)
		_demon_parts.append(horn)

static func _horn_mesh(a: Vector3, b: Vector3, c: Vector3, radius: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 9
	const SIDES := 7
	var rings: Array[PackedVector3Array] = []
	for i: int in RINGS:
		var t := float(i) / (RINGS - 1)
		var at := a.lerp(b, t).lerp(b.lerp(c, t), t)
		var along := (b - a).lerp(c - b, t).normalized()
		var x := along.cross(Vector3.RIGHT).normalized()
		var y := along.cross(x)
		var ring := PackedVector3Array()
		for s: int in SIDES:
			var angle := TAU * s / SIDES
			ring.append(at + (x * cos(angle) + y * sin(angle)) * radius * (1.0 - t * 0.94))
		rings.append(ring)
	for i: int in RINGS - 1:
		for s: int in SIDES:
			var n := (s + 1) % SIDES
			for v: Vector3 in [rings[i][s], rings[i + 1][s], rings[i + 1][n], rings[i][s], rings[i + 1][n], rings[i][n]]:
				surface.add_vertex(v)
	surface.generate_normals()
	return surface.commit()

func _build_weapons() -> void:
	_whip = WHIP_SCENE.instantiate() as WhipRig
	add_child(_whip)
	_whip.top_level = true
	for node: Node in _whip.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bow = AshBowMesh.build()
	_back = model.wearable_attachment("spine_03")
	_hip = model.wearable_attachment("pelvis")
	_back.add_child(_bow.root)

func _place_weapons_for(p: Pose) -> void:
	var in_hand := p == Pose.DRAW or p == Pose.RELEASE
	if in_hand:
		if _bow.root.get_parent() != model.skeleton:
			_bow.root.reparent(model.skeleton, false)
		_bow.root.top_level = true
		_bow.set_pull(0.0)
		# The whip waits coiled on her right hip.
		_whip.top_level = false
		if _whip.get_parent() != _hip:
			_whip.reparent(_hip, false)
		var rest := model.skeleton.get_bone_global_rest(model.skeleton.find_bone("pelvis"))
		_whip.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(-0.2, 0.98, 0.02))
		_whip.reach = 0.2
		_whip.curl = 5.0
		_whip.droop = 0.4
	else:
		_bow.set_pull(0.0)
		if _bow.root.get_parent() != _back:
			_bow.root.reparent(_back, false)
		_bow.root.top_level = false
		var rest := model.skeleton.get_bone_global_rest(model.skeleton.find_bone("spine_03"))
		# Slung across the back, limbs on the diagonal, belly away from her.
		var sling := Basis(Vector3.BACK, deg_to_rad(38.0)) * Basis(Vector3.UP, PI * 0.5)
		_bow.root.transform = rest.affine_inverse() * Transform3D(sling, Vector3(0.0, 1.08, -0.2))
		if _whip.get_parent() != self:
			_whip.reparent(self, false)
		_whip.top_level = true
