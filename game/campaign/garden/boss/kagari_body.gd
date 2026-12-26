class_name AshGardenKagariBody
extends KagariR34Model
## Demon Kagari's look: the R34 body and red hood, plus two horns, red eyes and darker cloth, with her whip and bow.
## Presentation only; the boss tells it what to show. Materials are changed on this instance's surface overrides with
## copies, so the playable Kagari, who shares the meshes, keeps hers.

## Albedo multiplier per cloth mesh. The hood (K_Hood) keeps its red and glows faintly.
const DARK_CLOTH := {
	"K_Outfit": 0.55, "K_TunicPanels": 0.6, "K_Wraps": 0.55, "K_Cape_R2_Seamed": 0.7, "K_Collar": 0.6,
	"KGR_V4_Three_Panel_Mantle": 0.6, "K_MantleLap": 0.6, "K_Belt": 0.65, "K_Boots": 0.6, "K_BootWelts": 0.6,
	"K_LeatherRig": 0.6, "K_Pouch": 0.6, "K_Gloves": 0.6,
}
const HOOD_GLOW := Color(0.55, 0.015, 0.02)
const RIM_SHADER := preload("res://game/campaign/garden/boss/demon_rim.gdshader")
## Eye glints just clear of the hood's brow, from the head bone (skeleton metres).
const EYE_GLINT := Vector3(0.033, 0.098, 0.128)
const EYE_RED := Color(1.0, 0.04, 0.03)
const HORN_COLOR := Color(0.86, 0.8, 0.68)
## Horn root from the head bone, in skeleton space (metres, +Z is her front).
const HORN_ROOT := Vector3(0.085, 0.17, 0.035)
const HORN_SIZE := 1.2
const WHIP_SCENE := preload("res://game/weapons/chain_whip/whip_rig.tscn")

var demon := false
var _horns: Node3D
var _glints: Array[MeshInstance3D] = []
var _swaps: Array = []  # [mesh instance, surface, demon material]
var _whip: WhipRig
var _bow: AshBowMesh
var _whip_wake: WhipWake
var _pose := &"idle"
var _progress := 0.0
var _clip := ""

## She is not a player: without this the model would adopt any ancestor with get_state_label (an enemy has one) and
## hand it to the player animator.
func _find_player() -> Node:
	return null

func _ready() -> void:
	super._ready()
	_collect_swaps()
	_build_horns()
	_whip = WHIP_SCENE.instantiate() as WhipRig
	_whip.name = "Whip"
	add_child(_whip)
	_bow = AshBowMesh.build()
	_bow.root.name = "Bow"
	add_child(_bow.root)
	_bow.root.visible = false
	skeleton.skeleton_updated.connect(_place_weapons)

## Demon: horns, red eyes, dark cloth at `size`. Human: her own look at 1.0.
func set_demon(on: bool, size := 1.0) -> void:
	demon = on
	var sparks := _whip.get_node_or_null("Sparks") as Node3D
	if sparks != null:
		sparks.visible = not on
	if on and _whip_wake == null:
		_whip_wake = WhipWake.new()
		_whip_wake.name = "WhipWake"
		_whip_wake.base_path = ^"Whip/TrailBase"
		_whip_wake.tip_path = ^"Whip/TrailTip"
		add_child(_whip_wake)
	elif not on and _whip_wake != null:
		_whip_wake._clear_samples()
	model_scale = size if on else 1.0
	visual.scale = Vector3.ONE * model_scale
	_horns.visible = on
	for glint in _glints:
		glint.visible = on
	for swap: Array in _swaps:
		(swap[0] as MeshInstance3D).set_surface_override_material(swap[1], swap[2] if on else null)

func _collect_swaps() -> void:
	var eyes := StandardMaterial3D.new()
	eyes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eyes.albedo_color = EYE_RED
	eyes.emission_enabled = true
	eyes.emission = EYE_RED
	eyes.emission_energy_multiplier = 3.0
	var rim := ShaderMaterial.new()
	rim.shader = RIM_SHADER
	for node in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var mesh_name := String(mesh.name)
		var shade: float = DARK_CLOTH.get(mesh_name, 1.0)
		for surface in mesh.mesh.get_surface_count():
			if mesh_name == "Eyes":
				_swaps.append([mesh, surface, eyes])
				continue
			var source := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null or source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var copy := source.duplicate() as BaseMaterial3D
			copy.albedo_color = Color(source.albedo_color.r * shade, source.albedo_color.g * shade, source.albedo_color.b * shade, source.albedo_color.a)
			if mesh_name == "K_Hood":
				copy.emission_enabled = true
				copy.emission = HOOD_GLOW
				copy.emission_energy_multiplier = 0.35
			copy.next_pass = rim
			_swaps.append([mesh, surface, copy])

func _build_horns() -> void:
	var anchor := wearable_attachment("Head")
	var head := skeleton.get_bone_global_rest(skeleton.find_bone("Head"))
	_horns = Node3D.new()
	_horns.name = "Horns"
	anchor.add_child(_horns)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = HORN_COLOR
	mat.roughness = 0.6
	mat.emission_enabled = true
	mat.emission = HORN_COLOR
	mat.emission_energy_multiplier = 0.18
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow := AshGardenShape.material(EYE_RED, 4)
	var bead := SphereMesh.new()
	bead.radius = 0.022
	bead.height = 0.03
	bead.radial_segments = 8
	bead.rings = 4
	for side: float in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		horn.name = "HornR" if side < 0.0 else "HornL"
		horn.mesh = _horn_mesh(side)
		horn.material_override = mat
		var root := Transform3D(Basis.from_scale(Vector3.ONE * HORN_SIZE), head.origin + Vector3(HORN_ROOT.x * side, HORN_ROOT.y, HORN_ROOT.z))
		horn.transform = head.affine_inverse() * root
		_horns.add_child(horn)
		var glint := AshGardenShape.instance(bead, glow)
		glint.transform = head.affine_inverse() * Transform3D(Basis.IDENTITY, head.origin + Vector3(EYE_GLINT.x * side, EYE_GLINT.y, EYE_GLINT.z))
		anchor.add_child(glint)
		_glints.append(glint)
		glint.visible = false
	_horns.visible = false

## A tapering horn that curves out, up and slightly back. Skeleton axes.
static func _horn_mesh(side: float) -> ArrayMesh:
	var spine: Array[Vector3] = [Vector3.ZERO, Vector3(0.06 * side, 0.07, 0.01), Vector3(0.11 * side, 0.15, -0.005),
		Vector3(0.12 * side, 0.24, -0.035), Vector3(0.095 * side, 0.32, -0.085)]
	var radii: Array[float] = [0.05, 0.042, 0.031, 0.018, 0.002]
	var sides := 7
	var rings: Array = []
	for i in spine.size():
		var along: Vector3 = (spine[mini(i + 1, spine.size() - 1)] - spine[maxi(i - 1, 0)]).normalized()
		var x := along.cross(Vector3.BACK).normalized()
		var y := x.cross(along).normalized()
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * float(k) / float(sides)
			ring.append(spine[i] + (x * cos(a) + y * sin(a)) * radii[i])
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in spine.size() - 1:
		for k in sides:
			var n := (k + 1) % sides
			for v: Vector3 in [rings[i][k], rings[i + 1][k], rings[i + 1][n], rings[i][k], rings[i + 1][n], rings[i][n]]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()

# ---- poses -------------------------------------------------------------------

## pose: &"idle", &"walk", &"arc_windup", &"arc_swing", &"arc_windup_back", &"arc_swing_back", &"draw", &"loose",
## &"cast", &"recover", &"burst", &"hop" or &"kneel" (subdued).
## `progress` is 0..1 through that pose. Call once per physics tick.
func present(pose: StringName, progress: float) -> void:
	var changed := pose != _pose or _clip == ""
	_pose = pose
	_progress = clampf(progress, 0.0, 1.0)
	match pose:
		&"walk":
			_loop("Walk", changed)
		&"arc_windup":
			_scrub("KGR_Slash_Diag_LR_V1", lerpf(0.0, 0.4, _progress), changed)
		&"arc_swing":
			_scrub("KGR_Slash_Diag_LR_V1", lerpf(0.47, 0.95, _progress), changed)
		&"arc_windup_back":
			_scrub("KGR_Slash_Diag_RL_V1", lerpf(0.0, 0.4, _progress), changed)
		&"arc_swing_back":
			_scrub("KGR_Slash_Diag_RL_V1", lerpf(0.47, 0.95, _progress), changed)
		&"cast":
			_scrub("Spell_Simple_Shoot", lerpf(0.0, 0.3, _progress), changed)
		&"burst":
			_scrub("Jump_Start", lerpf(0.0, 0.32, _progress), changed)
		&"hop":
			_scrub("Jump", lerpf(0.12, 0.8, _progress), changed)
		&"kneel":
			_scrub("Fixing_Kneeling", lerpf(0.0, 0.2, _progress), changed)
		_:
			_loop("Idle", changed)
	var aiming := pose == &"draw" or pose == &"loose"
	if bow_pose != null:
		var draw := clampf(_progress * 3.0, 0.0, 1.0) if pose == &"draw" else 1.0
		var pull := 0.25 * _progress if pose == &"draw" else 0.0
		bow_pose.set_state(draw if aiming else 0.0, pull, 1.0 - _progress if pose == &"loose" else 0.0, false)
		_bow.set_pull(snappedf(pull, 0.004))
		_bow.arrow.visible = pose == &"draw"

func _loop(clip: String, changed: bool) -> void:
	if not changed and _clip == clip:
		return
	_begin(clip)
	animation_player.speed_scale = 1.0

## Hold the frame at `fraction` of the clip: the pose follows the boss's own clock, so hitstop and slow motion hold it.
func _scrub(clip: String, fraction: float, changed: bool) -> void:
	if changed or _clip != clip:
		_begin(clip)
	animation_player.speed_scale = 0.0
	animation_player.seek(animation_player.get_animation(clip).length * fraction, true)

func _begin(clip: String) -> void:
	_clip = clip
	if animator != null and animator.pose_layer != null:
		animator.pose_layer.begin_blend(0.14)
	animation_player.play(clip, 0.0)

func _process(delta: float) -> void:
	super._process(delta)
	_place_weapons()

func _place_weapons() -> void:
	if _whip == null or not is_inside_tree() or not skeleton.is_inside_tree():
		return
	var aiming := _pose == &"draw" or _pose == &"loose"
	_bow.root.visible = aiming
	_whip.visible = not aiming and _pose != &"cast" and _pose != &"kneel"
	# Her facing is the parent's -Z (the model itself is not turned).
	var parent := get_parent() as Node3D
	var front := AshGardenShape.flat_dir(-(parent if parent != null else self as Node3D).global_basis.z)
	if aiming:
		var aim := (skeleton.global_basis * SkeletalBowPose.aim_dir()).normalized()
		var side := aim.cross(Vector3.UP).normalized()
		_bow.root.global_transform = Transform3D(Basis(aim, side.cross(aim).normalized(), side), palm_position(true))
		return
	# The chain grows along the rig's +X. `swing` is degrees from her front, positive to her right.
	var swing := 70.0
	_whip.reach = 0.12
	_whip.droop = 2.7
	_whip.curl = 1.6
	_whip.wave = 0.0
	if _pose == &"arc_windup":
		swing = lerpf(70.0, 115.0, _progress)
		_whip.reach = lerpf(0.12, 0.55, _progress)
		_whip.droop = lerpf(2.7, 0.5, _progress)
		_whip.curl = lerpf(1.6, 1.9, _progress)
		_whip.wave = 0.3
	elif _pose == &"arc_swing":
		swing = lerpf(75.0, -75.0, _progress)
		_whip.reach = 1.0
		_whip.droop = 0.75
		_whip.curl = -0.5
	elif _pose == &"arc_windup_back":
		swing = lerpf(-70.0, -115.0, _progress)
		_whip.reach = lerpf(0.12, 0.55, _progress)
		_whip.droop = lerpf(2.7, 0.5, _progress)
		_whip.curl = -lerpf(1.6, 1.9, _progress)
		_whip.wave = 0.3
	elif _pose == &"arc_swing_back":
		swing = lerpf(-75.0, 75.0, _progress)
		_whip.reach = 1.0
		_whip.droop = 0.75
		_whip.curl = 0.5
	var out := front.rotated(Vector3.UP, -deg_to_rad(swing))
	_whip.global_transform = Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), palm_position(false))

## Reuse the blade ribbon sampler on the solved outer whip links. Only the boss's two release poses feed it.
class WhipWake extends SwordTrail:
	const GOLD := Color("#D39D55")
	var _pose_seconds: float = 0.0

	# Keep history in the same time domain as the boss pose, including slow motion and fixed-fps capture.
	func _process(delta: float) -> void:
		_pose_seconds += delta
		super._process(delta)

	func _sample_seconds() -> float:
		return _pose_seconds

	func _ready() -> void:
		super._ready()
		_default_material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_default_material.albedo_color.a = 0.65
		_inner = 0.93
		_fade_out = 0.075

	func _read_state() -> Dictionary:
		var pose: StringName = _player.get("_pose")
		var striking: bool = bool(_player.get("demon")) and pose in [&"arc_swing", &"arc_swing_back"]
		if striking:
			var alpha: float = 0.48 if GameSettings.effects_level() == 0 else 0.65
			if not is_equal_approx(_default_material.albedo_color.a, alpha):
				_default_material.albedo_color.a = alpha
		return {"emitting": striking, "instance": int(pose == &"arc_swing_back"), "color": GOLD}
