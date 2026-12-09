class_name WeaponPresenter
extends Node

## Poses the sword arm for states the AnimationPlayer does not author (guard, dodge, hitstun,
## dead) and cross-fades between pose sources. During attacks the AnimationPlayer owns the rig;
## this node only reads its output and smooths the hand-over between clips and poses.
##
## Pose units are degrees: a = (yaw, elevation, roll) of the upper arm, f = (yaw, elevation) of
## the forearm bend, w = (yaw, elevation, roll) of the sword/wrist, p = shoulder position,
## lean = body pitch (negative leans forward). Yaw 0 points right, 90 forward, -90 back.

const BASE_SHOULDER := Vector3(0.28, 0.5, -0.05)

const POSES := {
	"rest": {"a": Vector3(-33.0, -110.0, 0.0), "f": Vector2(2.0, 84.0), "w": Vector3(-37.0, -4.0, 0.0), "p": BASE_SHOULDER, "lean": 0.0},
	"guard": {"a": Vector3(42.0, -28.0, 0.0), "f": Vector2(73.0, -14.0), "w": Vector3(60.0, -8.0, 0.0), "p": BASE_SHOULDER, "lean": 0.0},
	"dodge": {"a": Vector3(-68.0, -74.0, 0.0), "f": Vector2(1.0, 60.0), "w": Vector3(-4.0, 5.0, 0.0), "p": BASE_SHOULDER, "lean": -22.0},
	"hitstun": {"a": Vector3(-24.0, -75.0, 0.0), "f": Vector2(0.0, 109.0), "w": Vector3(-7.0, 3.0, 0.0), "p": BASE_SHOULDER, "lean": 16.0},
	"dead": {"a": Vector3(8.0, -74.0, 0.0), "f": Vector2(-30.0, 0.0), "w": Vector3(-37.0, 3.0, 0.0), "p": BASE_SHOULDER, "lean": -28.0},
}

const OVERRIDE_BLEND := 0.12
const CLIP_BLEND := 0.06
const REST_BLEND := 0.15

var _player: Node
var _arm: Node3D
var _forearm: Node3D
var _sword: Node3D
var _body: Node3D
var _body_owned_elsewhere := false

## Body lean computed by the presenter. When a Locomotion animator exists it merges this into the
## single Body.rotation write; otherwise the presenter writes the body itself.
var body_rot_out := Vector3.ZERO
var _poses: Dictionary = POSES.duplicate(true)
var _mode := ""
var _from := {}
var _last := {}
var _fade_time := 0.0
var _fade_len := 0.0

## Converts a pose description to node property values.
static func to_values(pose: Dictionary) -> Dictionary:
	var a: Vector3 = pose.a
	var f: Vector2 = pose.f
	var w: Vector3 = pose.w
	return {
		"arm_rot": Vector3(deg_to_rad(a.z), deg_to_rad(a.x), deg_to_rad(a.y)),
		"arm_pos": pose.p,
		"fore_rot": Vector3(0.0, deg_to_rad(f.x), deg_to_rad(f.y)),
		"sword_rot": Vector3(deg_to_rad(w.z), deg_to_rad(w.x), deg_to_rad(w.y)),
		"body_rot": Vector3(deg_to_rad(float(pose.lean)), 0.0, 0.0),
	}

func _ready() -> void:
	process_physics_priority = 1000
	_player = owner if owner != null else get_parent()
	_arm = _player.get_node_or_null("Motor/ArmRig") as Node3D
	_forearm = _player.get_node_or_null("Motor/ArmRig/Forearm") as Node3D
	_sword = _player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	_body = (_player.get_node_or_null("Motor/Body") if _player.has_node("Motor/Body") else _player.get_node_or_null("Motor/MeshInstance3D")) as Node3D
	_body_owned_elsewhere = _player.get_node_or_null("Locomotion") != null
	if _arm == null or _forearm == null or _sword == null:
		set_physics_process(false)

func _read() -> Dictionary:
	return {
		"arm_rot": _arm.rotation,
		"arm_pos": _arm.position,
		"fore_rot": _forearm.rotation,
		"sword_rot": _sword.rotation,
		"body_rot": Vector3.ZERO,  # no clip animates the body; its rest pose is upright
	}

func _write(values: Dictionary) -> void:
	_arm.rotation = values.arm_rot
	_arm.position = values.arm_pos
	_forearm.rotation = values.fore_rot
	_sword.rotation = values.sword_rot
	body_rot_out = values.body_rot
	if _body != null and not _body_owned_elsewhere:
		_body.rotation = values.body_rot

static func _mix(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var result := {}
	for key in to:
		result[key] = (from[key] as Vector3).lerp(to[key], weight)
	return result

## Which pose name overrides the AnimationPlayer for a state label ("" = animation owns it).
static func override_pose_for(label: String) -> String:
	match label:
		"guard", "dodge", "hitstun", "dead":
			return label
	return ""

## Merges per-weapon pose entries (same format as POSES) over the defaults; {} restores the defaults.
func set_pose_overrides(overrides: Dictionary) -> void:
	_poses = POSES.duplicate(true)
	for key in overrides:
		if _poses.has(key) and overrides[key] is Dictionary:
			var merged: Dictionary = (_poses[key] as Dictionary).duplicate()
			merged.merge(overrides[key], true)
			_poses[key] = merged
		else:
			_poses[key] = overrides[key]

func current_mode() -> String:
	return _mode

func _physics_process(delta: float) -> void:
	var label := "idle"
	if _player.has_method("get_state_label"):
		label = String(_player.call("get_state_label"))
	var mode := label
	if mode == "move":
		mode = "idle"
	var animated := _read()
	var desired := animated
	var override_name := override_pose_for(label)
	if override_name != "":
		desired = to_values(_poses[override_name])
	if mode != _mode:
		var leaving_override := override_pose_for(_mode) != ""
		_from = _last if not _last.is_empty() else animated
		_fade_time = 0.0
		_fade_len = CLIP_BLEND if label.begins_with("attack") else REST_BLEND if leaving_override or _mode.begins_with("attack") else OVERRIDE_BLEND
		if override_name != "":
			_fade_len = OVERRIDE_BLEND
		_mode = mode
	var output := desired
	if _fade_time < _fade_len:
		_fade_time += delta
		output = _mix(_from, desired, smoothstep(0.0, 1.0, clampf(_fade_time / _fade_len, 0.0, 1.0)))
	_write(output)
	_last = output
