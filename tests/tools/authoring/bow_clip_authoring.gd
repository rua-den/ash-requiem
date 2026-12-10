extends SceneTree

# Authoring script for game/weapons/bow/bow_animations.tres (Ashen Longbow clips).
# Run: godot --headless --path . --script res://tests/tools/authoring/bow_clip_authoring.gd
# Pose units and row format: see tests/tools/authoring/weapon_clip_authoring.gd. Every clip starts and ends
# on the rest pose (the draw and release clips start/end on the aim pose so a held draw flows into the shot).

const OUT_PATH := "res://game/weapons/bow/bow_animations.tres"
const PRESENTER := preload("res://game/player/weapon_presenter.gd")
const SHOULDER := Vector3(0.28, 0.5, -0.05)
const AIM := Vector3(90.0, 4.0, 0.0)

func _initialize() -> void:
	var library := AnimationLibrary.new()
	for clip_name in CLIPS:
		library.add_animation(StringName(clip_name), _build(clip_name, CLIPS[clip_name]))
	var error := ResourceSaver.save(library, OUT_PATH)
	print("bow_clip_authoring saved %s error=%d clips=%s" % [OUT_PATH, error, str(library.get_animation_list())])
	quit(0 if error == OK else 1)

static func R() -> Dictionary:
	return PRESENTER.POSES["rest"]

static func row(t: float, a: Vector3, f := Vector2.ZERO, w := Vector3.ZERO, p := Vector3.ZERO, lean := 0.0, curve := 1.0) -> Dictionary:
	return {"t": t, "a": a, "f": f, "w": w, "p": SHOULDER + p, "lean": lean, "curve": curve}

static func aim(t: float, kick := 0.0, lean := -4.0, elev := 4.0) -> Dictionary:
	return row(t, Vector3(90.0, elev, 0.0), Vector2(0, 2), Vector3.ZERO, Vector3(0, 0, -0.1 + kick), lean)

static func rest_row(t: float) -> Dictionary:
	var pose: Dictionary = R()
	return {"t": t, "a": pose.a, "f": pose.f, "w": pose.w, "p": pose.p, "lean": pose.lean, "curve": 1.0}

static func rest_row_with(t: float, dy: float, de: float, lean: float, dyaw := 0.0) -> Dictionary:
	var pose: Dictionary = R()
	return {"t": t, "a": pose.a + Vector3(dyaw, de, 0.0), "f": pose.f, "w": pose.w, "p": pose.p + Vector3(0.0, dy, 0.0), "lean": pose.lean + lean, "curve": 1.0}

var CLIPS := {
	"idle_anim": {"length": 1.6, "loop": true, "interp": 2, "rows": [rest_row_with(0.0, 0.0, 0.0, 0.0), rest_row_with(0.8, 0.018, 3.0, 0.6), rest_row_with(1.6, 0.0, 0.0, 0.0)]},
	"move_anim": {"length": 0.5, "loop": true, "interp": 2, "rows": [rest_row_with(0.0, 0.0, -5.0, -5.0, -8.0), rest_row_with(0.25, 0.04, 6.0, -5.0, 8.0), rest_row_with(0.5, 0.0, -5.0, -5.0, -8.0)]},
	"bow_light_anim": {"length": 0.37, "rows": [
		rest_row(0.0),
		row(0.06, Vector3(40, -30, 0), Vector2(0, 30), Vector3.ZERO, Vector3(0, 0, 0.0), 2.0, 0.6),
		aim(0.12),
		aim(0.15, 0.05, 2.0),
		aim(0.24, 0.0, -2.0),
		rest_row(0.37)]},
	"bow_heavy_draw_anim": {"length": 0.33, "rows": [
		rest_row(0.0),
		row(0.08, Vector3(50, -25, 0), Vector2(0, 25), Vector3.ZERO, Vector3(0, 0, -0.04), 0.0, 0.6),
		aim(0.15, 0.0, -6.0),
		aim(0.22, 0.0, -6.0),
		aim(0.33, 0.0, -6.0)]},
	"bow_heavy_release_anim": {"length": 0.4, "rows": [
		aim(0.0, 0.0, -6.0),
		aim(0.06, 0.1, 6.0, 5.0),
		aim(0.16, 0.04, 0.0),
		row(0.28, Vector3(50, -30, 0), Vector2(0, 30), Vector3.ZERO, Vector3(0, 0, -0.02), 0.0, 0.5),
		rest_row(0.4)]},
	"bow_dash_anim": {"length": 0.45, "rows": [
		rest_row(0.0),
		row(0.05, Vector3(60, 20, 0), Vector2(0, 10), Vector3.ZERO, Vector3(0, 0.02, 0.0), 12.0, 0.6),
		aim(0.1, 0.0, 10.0, 12.0),
		aim(0.14, 0.06, 6.0, 12.0),
		aim(0.24, 0.0, 2.0, 8.0),
		rest_row(0.45)]},
	"bow_air_shot_anim": {"length": 0.37, "rows": [
		rest_row(0.0),
		row(0.06, Vector3(50, -40, 0), Vector2(0, 30), Vector3.ZERO, Vector3.ZERO, 4.0, 0.6),
		aim(0.1, 0.0, -10.0, -32.0),
		aim(0.14, 0.06, -4.0, -32.0),
		aim(0.26, 0.0, -8.0, -30.0),
		rest_row(0.37)]},
}

func _build(clip_name: String, spec: Dictionary) -> Animation:
	var animation := Animation.new()
	animation.resource_name = clip_name
	animation.length = float(spec.length)
	var looped := bool(spec.get("loop", false))
	if looped:
		animation.loop_mode = Animation.LOOP_LINEAR
	var interp: int = int(spec.get("interp", 1))
	var rows: Array = spec.rows
	var targets := {
		"Motor/ArmRig:rotation": "arm_rot",
		"Motor/ArmRig:position": "arm_pos",
		"Motor/ArmRig/Forearm:rotation": "fore_rot",
		"Motor/ArmRig/Forearm/Sword:rotation": "sword_rot",
		"Motor/MeshInstance3D:rotation": "body_rot",
	}
	for path in targets:
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, NodePath(path))
		animation.track_set_interpolation_type(track, interp)
		animation.track_set_interpolation_loop_wrap(track, looped)
		for entry in rows:
			var pose := {"a": entry.a, "f": entry.f, "w": entry.w, "p": entry.p, "lean": entry.lean}
			var values: Dictionary = PRESENTER.to_values(pose)
			animation.track_insert_key(track, float(entry.t), values[targets[path]], float(entry.curve))
	var swing := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(swing, NodePath("Motor/SwingMarker:rotation"))
	animation.track_set_interpolation_loop_wrap(swing, looped)
	for entry in rows:
		animation.track_insert_key(swing, float(entry.t), Vector3(0.0, 0.0, deg_to_rad((entry.a as Vector3).x * 0.1 + (entry.a as Vector3).y)))
	return animation
