extends SceneTree

# Authoring script for game/combat/moveset/player_animations.tres (sword clips).
# Run: godot --headless --path . --script res://tests/tools/authoring/weapon_clip_authoring.gd
# Poses are degrees; see game/player/weapon_presenter.gd for the unit conventions.
# Row: [time, arm(yaw, elev, roll), forearm(yaw, elev), wrist(yaw, elev, roll), shoulder offset, lean, curve]
# Every clip starts and ends on the rest pose so recovery returns to rest and chains do not pop.

const OUT_PATH := "res://game/combat/moveset/player_animations.tres"
const PRESENTER := preload("res://game/player/weapon_presenter.gd")
const SHOULDER := Vector3(0.28, 0.5, -0.05)

func _initialize() -> void:
	var library := AnimationLibrary.new()
	for clip_name in CLIPS:
		library.add_animation(StringName(clip_name), _build(clip_name, CLIPS[clip_name]))
	var error := ResourceSaver.save(library, OUT_PATH)
	print("weapon_clip_authoring saved %s error=%d clips=%s" % [OUT_PATH, error, str(library.get_animation_list())])
	quit(0 if error == OK else 1)

static func R() -> Dictionary:
	return PRESENTER.POSES["rest"]

static func row(t: float, a: Vector3, f := Vector2.ZERO, w := Vector3.ZERO, p := Vector3.ZERO, lean := 0.0, curve := 1.0) -> Dictionary:
	return {"t": t, "a": a, "f": f, "w": w, "p": SHOULDER + p, "lean": lean, "curve": curve}

static func rest_row(t: float) -> Dictionary:
	var pose: Dictionary = R()
	return {"t": t, "a": pose.a, "f": pose.f, "w": pose.w, "p": pose.p, "lean": pose.lean, "curve": 1.0}

static func rest_row_with(t: float, dy: float, de: float, lean: float, dyaw := 0.0) -> Dictionary:
	var pose: Dictionary = R()
	return {"t": t, "a": pose.a + Vector3(dyaw, de, 0.0), "f": pose.f, "w": pose.w, "p": pose.p + Vector3(0.0, dy, 0.0), "lean": pose.lean + lean, "curve": 1.0}

# Swings aim a straight arm (forearm and wrist neutral) so the blade direction is the arm direction.
var CLIPS := {
	"idle_anim": {"length": 1.6, "loop": true, "interp": 2, "rows": [rest_row_with(0.0, 0.0, 0.0, 0.0), rest_row_with(0.8, 0.018, 3.0, 0.6), rest_row_with(1.6, 0.0, 0.0, 0.0)]},
	"move_anim": {"length": 0.5, "loop": true, "interp": 2, "rows": [rest_row_with(0.0, 0.0, -5.0, -5.0, -8.0), rest_row_with(0.25, 0.04, 6.0, -5.0, 8.0), rest_row_with(0.5, 0.0, -5.0, -5.0, -8.0)]},
	"light_opener_anim": {"length": 0.4, "rows": [
		rest_row(0.0),
		row(0.06, Vector3(-40, 10, 0), Vector2(20, -20), Vector3(0, 0, 0), Vector3(0, 0.02, 0.12), 8.0, 0.6),
		row(0.1, Vector3(-30, -6, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, 0.1), 8.0),
		row(0.2, Vector3(185, -8, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.12), -10.0, 1.0),
		row(0.27, Vector3(205, -12, 0), Vector2(-10, 0), Vector3.ZERO, Vector3(0, 0, -0.1), -8.0, 0.5),
		rest_row(0.4)]},
	"light_follow_anim": {"length": 0.4, "rows": [
		rest_row(0.0),
		row(0.06, Vector3(165, -22, 0), Vector2(15, -10), Vector3.ZERO, Vector3(-0.05, -0.05, 0.1), 6.0, 0.6),
		row(0.1, Vector3(175, -25, 0), Vector2.ZERO, Vector3.ZERO, Vector3(-0.05, -0.05, 0.08), 6.0),
		row(0.2, Vector3(-20, 48, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0.05, 0.05, -0.12), -10.0, 1.0),
		row(0.27, Vector3(-35, 58, 0), Vector2(-10, 0), Vector3.ZERO, Vector3(0.05, 0.05, -0.08), -6.0, 0.5),
		rest_row(0.4)]},
	"light_finish_anim": {"length": 0.4, "rows": [
		rest_row(0.0),
		row(0.06, Vector3(-30, 60, 0), Vector2(20, 10), Vector3.ZERO, Vector3(0, 0.12, 0.1), 10.0, 0.6),
		row(0.1, Vector3(-10, 84, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0.15, 0.08), 10.0),
		row(0.2, Vector3(115, -30, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, -0.12, -0.2), -18.0, 1.0),
		row(0.27, Vector3(120, -36, 0), Vector2(-5, 0), Vector3.ZERO, Vector3(0, -0.12, -0.18), -16.0, 0.5),
		rest_row(0.4)]},
	"heavy_finish_anim": {"length": 0.6, "rows": [
		rest_row(0.0),
		row(0.1, Vector3(-60, -15, 0), Vector2(10, 10), Vector3.ZERO, Vector3(-0.05, 0, 0.18), 14.0, 0.6),
		row(0.2, Vector3(-95, -8, 0), Vector2.ZERO, Vector3.ZERO, Vector3(-0.1, 0, 0.22), 16.0),
		row(0.3, Vector3(190, -10, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0.05, 0, -0.2), -16.0, 1.0),
		row(0.42, Vector3(215, -25, 0), Vector2(-15, 0), Vector3.ZERO, Vector3(0.05, 0, -0.15), -10.0, 0.5),
		rest_row(0.6)]},
	# Air Heavy dive: blade raised overhead, then cleaved straight down (held while the body falls).
	"air_dive_anim": {"length": 1.0, "rows": [
		rest_row(0.0),
		row(0.12, Vector3(40, 70, 0), Vector2(20, 10), Vector3.ZERO, Vector3(-0.05, 0.1, 0.1), 6.0, 0.6),
		row(0.22, Vector3(60, 110, 0), Vector2.ZERO, Vector3.ZERO, Vector3(-0.05, 0.25, 0.2), 14.0),
		row(0.3, Vector3(95, -80, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0.0, -0.2, -0.3), -26.0, 1.0),
		row(0.7, Vector3(98, -84, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0.0, -0.2, -0.3), -24.0, 0.5),
		rest_row(1.0)]},
	"heavy_neutral_anim": {"length": 0.65, "rows": [
		rest_row(0.0),
		row(0.12, Vector3(40, 60, 0), Vector2(20, 10), Vector3.ZERO, Vector3(-0.05, 0.1, 0.1), 8.0, 0.6),
		row(0.25, Vector3(60, 100, 0), Vector2.ZERO, Vector3.ZERO, Vector3(-0.05, 0.22, 0.2), 14.0),
		row(0.35, Vector3(100, -32, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0.0, -0.15, -0.3), -22.0, 1.0),
		row(0.47, Vector3(105, -38, 0), Vector2(-10, 0), Vector3.ZERO, Vector3(0.0, -0.15, -0.28), -20.0, 0.5),
		rest_row(0.65)]},
	"dash_attack_anim": {"length": 0.65, "rows": [
		rest_row(0.0),
		row(0.1, Vector3(-35, -5, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, 0.2), 10.0, 0.6),
		row(0.22, Vector3(78, 0, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.35), -16.0, 1.0),
		row(0.4, Vector3(205, -5, 0), Vector2.ZERO, Vector3.ZERO, Vector3(0, 0, -0.15), -10.0, 1.0),
		row(0.5, Vector3(225, -15, 0), Vector2(-10, 0), Vector3.ZERO, Vector3(0, 0, -0.1), -6.0, 0.5),
		rest_row(0.65)]},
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
