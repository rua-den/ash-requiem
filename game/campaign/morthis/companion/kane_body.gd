class_name AshCompanionKaneBody
extends KaneR4GraphiteModel
## Kane in the companion's role while Kagari is the player: the same whip, bow and poses as her companion body
## (AshGardenKagariBody.present), on the clips Kane's rig has. Presentation only.

const WHIP_SCENE := preload("res://game/weapons/chain_whip/whip_rig.tscn")
const CAST_CLIP := "Spell_Simple_Shoot"
## One clip serves the windup (its first part) and the swing (the rest).
const SWING_CLIP := "Sword_Attack"

var _whip: WhipRig
var _bow: AshBowMesh
var _pose := &"idle"
var _progress := 0.0
var _clip := ""

## He is not the player here: without this the model would follow any ancestor that has a state label.
func _find_player() -> Node:
	return null

func _ready() -> void:
	super._ready()
	_whip = WHIP_SCENE.instantiate() as WhipRig
	_whip.name = "Whip"
	add_child(_whip)
	_bow = AshBowMesh.build()
	_bow.root.name = "Bow"
	add_child(_bow.root)
	_bow.root.visible = false
	skeleton.skeleton_updated.connect(_place_weapons)

## `progress` is 0..1 through a scrubbed pose. `jog_rate` sets the jog playback speed. Call once per physics tick.
func present(pose: StringName, progress: float, jog_rate: float = 1.0) -> void:
	var changed := pose != _pose or _clip == ""
	_pose = pose
	_progress = clampf(progress, 0.0, 1.0)
	match pose:
		&"walk":
			_loop("Walk", changed)
		&"run":
			_loop("Jog_Fwd", changed)
			animation_player.speed_scale = jog_rate
		&"arc_windup":
			_scrub(SWING_CLIP, lerpf(0.0, 0.3, _progress), changed)
		&"arc_swing":
			_scrub(SWING_CLIP, lerpf(0.3, 0.9, _progress), changed)
		&"cast":
			_scrub(CAST_CLIP, lerpf(0.0, 0.3, _progress), changed)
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

## Hold the frame at `fraction` of the clip, so the pose follows the companion's own clock.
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
	_whip.visible = not aiming and _pose != &"cast"
	# His facing is the parent's -Z (the model itself is not turned).
	var parent := get_parent() as Node3D
	var front := AshGardenShape.flat_dir(-(parent if parent != null else self as Node3D).global_basis.z)
	if aiming:
		var aim := (skeleton.global_basis * SkeletalBowPose.aim_dir()).normalized()
		var side := aim.cross(Vector3.UP).normalized()
		_bow.root.global_transform = Transform3D(Basis(aim, side.cross(aim).normalized(), side), palm_position(true))
		return
	# The chain grows along the rig's +X. `swing` is degrees from his front, positive to his right.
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
	var out := front.rotated(Vector3.UP, -deg_to_rad(swing))
	_whip.global_transform = Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), palm_position(false))
