extends SceneTree

# Measures the contact frame of every attack clip by sampling the skeleton at 120 Hz straight from the clip tracks:
# the strike fraction is where the swing is fastest (weapon tip for blades, leading hand for punches, upper-body pose
# speed for the cast). Speeds are smoothed over SMOOTH samples so a one-key spike cannot win. "moving" is the span where
# the metric stays above a quarter of its peak, which is what the "end" fraction is chosen from.
#   godot --headless --path . --script res://tests/tools/diagnostics/measure_strike_frames.gd
# Results are copied into the STRIKE TABLE comment in game/characters/models/superhero_animator.gd.

const SAMPLE_HZ := 120.0
const SMOOTH := 5
const BLADE_LENGTH := 1.0
const UE_CLIPS: Array[String] = ["Sword_Attack", "Punch_Jab", "Punch_Cross", "Spell_Simple_Shoot"]
const UE_SCENE := "res://game/characters/models/warden_rigged.tscn"
const KAYKIT_SCENE := "res://game/characters/models/kagari_rigged.tscn"
const KAYKIT_CLIPS: Array[String] = [
	"1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Chop", "1H_Melee_Attack_Stab",
	"2H_Melee_Attack_Chop", "2H_Melee_Attack_Spin", "2H_Melee_Attack_Slice", "2H_Melee_Attack_Spinning", "Spellcast_Shoot",
]

func _initialize() -> void:
	call_deferred("_run")

## Applies the clip at time t straight to the bones (no AnimationPlayer, so headless sampling is exact).
static func pose_at(skeleton: Skeleton3D, anim: Animation, t: float) -> void:
	for track in anim.get_track_count():
		var path := String(anim.track_get_path(track))
		var bone := skeleton.find_bone(path.get_slice(":", 1))
		if bone < 0:
			continue
		match anim.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				skeleton.set_bone_pose_position(bone, anim.position_track_interpolate(track, t))
			Animation.TYPE_ROTATION_3D:
				skeleton.set_bone_pose_rotation(bone, anim.rotation_track_interpolate(track, t))
			Animation.TYPE_SCALE_3D:
				skeleton.set_bone_pose_scale(bone, anim.scale_track_interpolate(track, t))

## Speed series (m/s per sample, 120 Hz) of the weapon tip, both hands and the whole pose for a clip.
static func speed_series(skeleton: Skeleton3D, anim: Animation, hand_r: int, hand_l: int, blade: Vector3) -> Dictionary:
	var series := {"tip": [], "hand_r": [], "hand_l": [], "pose": []}
	var last := {}
	var last_bones: Array[Vector3] = []
	var skip := ["root", "pelvis", "Root", "Hips"]
	for i in int(anim.length * SAMPLE_HZ) + 1:
		pose_at(skeleton, anim, minf(float(i) / SAMPLE_HZ, anim.length))
		var pr := skeleton.get_bone_global_pose(hand_r)
		var samples := {"tip": pr.origin + pr.basis * blade, "hand_r": pr.origin, "hand_l": skeleton.get_bone_global_pose(hand_l).origin}
		for key in samples:
			(series[key] as Array).append(((samples[key] as Vector3) - (last[key] as Vector3)).length() * SAMPLE_HZ if last.has(key) else 0.0)
			last[key] = samples[key]
		var bones: Array[Vector3] = []
		var moved := 0.0
		for b in skeleton.get_bone_count():
			var p := skeleton.get_bone_global_pose(b).origin
			bones.append(p)
			if not last_bones.is_empty() and not skip.has(skeleton.get_bone_name(b)):
				moved += (p - last_bones[b]).length()
		(series["pose"] as Array).append(moved * SAMPLE_HZ / maxf(skeleton.get_bone_count(), 1) if not last_bones.is_empty() else 0.0)
		last_bones = bones
	return series

## Fraction of the clip (0..1) where the smoothed series peaks.
static func peak_fraction(raw: Array, length: float) -> float:
	var best := 0.0
	var best_i := 0
	for i in raw.size():
		var acc := 0.0
		var n := 0
		for k in range(maxi(0, i - SMOOTH / 2), mini(raw.size(), i + SMOOTH / 2 + 1)):
			acc += raw[k]
			n += 1
		if acc / n > best:
			best = acc / n
			best_i = i
	return best_i / SAMPLE_HZ / length

func _smooth(s: Array) -> Array:
	var out: Array = []
	for i in s.size():
		var acc := 0.0
		var n := 0
		for k in range(maxi(0, i - SMOOTH / 2), mini(s.size(), i + SMOOTH / 2 + 1)):
			acc += s[k]
			n += 1
		out.append(acc / n)
	return out

func _report(label: String, raw: Array, length: float) -> void:
	var s := _smooth(raw)
	var peak := 0.0
	var peak_i := 0
	for i in s.size():
		if s[i] > peak:
			peak = s[i]
			peak_i = i
	var from := -1
	var to := 0
	for i in s.size():
		if s[i] > peak * 0.25:
			if from < 0:
				from = i
			to = i
	print("  %-8s peak %6.2f m/s at %.3f s = fraction %.3f | moving %.3f..%.3f" % [label, peak, peak_i / SAMPLE_HZ, peak_i / SAMPLE_HZ / length, from / SAMPLE_HZ / length, to / SAMPLE_HZ / length])

func _measure(scene_path: String, clips: Array[String], hand: String, offhand: String, grip_deg: Vector3) -> void:
	var model := (load(scene_path) as PackedScene).instantiate() as SkeletalCharacterModel
	root.add_child(model)
	await process_frame
	await process_frame
	print("== ", scene_path.get_file(), " ==")
	model.animator.set_physics_process(false)
	var skeleton := model.skeleton
	var grip := Basis.from_euler(grip_deg * (PI / 180.0))
	var blade := grip * Vector3.RIGHT * BLADE_LENGTH
	var hand_r := skeleton.find_bone(hand)
	var hand_l := skeleton.find_bone(offhand)
	for clip in clips:
		if not model.animation_player.has_animation(clip):
			print("  (missing ", clip, ")")
			continue
		var anim := model.animation_player.get_animation(clip)
		var length := anim.length
		var series := speed_series(skeleton, anim, hand_r, hand_l, blade)
		print("%s length %.3f s" % [clip, length])
		for key in series:
			_report(key, series[key], length)
	model.queue_free()
	await process_frame

## Ground speed (m/s at model scale 1) a locomotion clip covers: the mean horizontal speed of the planted foot relative to
## the pelvis, i.e. the speed at which the clip plays without the feet sliding.
func _pace(scene_path: String, clips: Array[String], foot_l: String, foot_r: String, pelvis: String) -> void:
	var model := (load(scene_path) as PackedScene).instantiate() as SkeletalCharacterModel
	root.add_child(model)
	await process_frame
	await process_frame
	print("== pace ", scene_path.get_file(), " (skeleton units) ==")
	model.animator.set_physics_process(false)
	var skeleton := model.skeleton
	var feet := [skeleton.find_bone(foot_l), skeleton.find_bone(foot_r)]
	var hips := skeleton.find_bone(pelvis)
	for clip in clips:
		if not model.animation_player.has_animation(clip):
			print("  (missing ", clip, ")")
			continue
		var anim := model.animation_player.get_animation(clip)
		var steps := int(anim.length * SAMPLE_HZ)
		var speeds: Array[float] = []
		var last_p := [Vector3.ZERO, Vector3.ZERO]
		var last_hip := Vector3.ZERO
		for i in steps + 1:
			pose_at(skeleton, anim, minf(float(i) / SAMPLE_HZ, anim.length))
			var hip := skeleton.get_bone_global_pose(hips).origin
			var p: Array = [skeleton.get_bone_global_pose(feet[0]).origin, skeleton.get_bone_global_pose(feet[1]).origin]
			if i > 0:
				var low := 0 if p[0].y < p[1].y else 1
				var rel_now := Vector2(p[low].x - hip.x, p[low].z - hip.z)
				var rel_prev := Vector2(last_p[low].x - last_hip.x, last_p[low].z - last_hip.z)
				speeds.append((rel_now - rel_prev).length() * SAMPLE_HZ)
			last_p = p
			last_hip = hip
		speeds.sort()
		var median := speeds[speeds.size() / 2] if not speeds.is_empty() else 0.0
		var total := median
		var n := speeds.size()
		print("  %-26s length %.3f s  low-foot median pace %.2f m/s (%d samples)" % [clip, anim.length, total, n])
	model.queue_free()
	await process_frame

func _run() -> void:
	await _measure(UE_SCENE, UE_CLIPS, "hand_r", "hand_l", Vector3(0, 0, 90))
	await _measure(KAYKIT_SCENE, KAYKIT_CLIPS, "handslot.r", "handslot.l", Vector3(0, 0, 90))
	await _pace(UE_SCENE, ["Idle", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint"], "foot_l", "foot_r", "pelvis")
	await _pace(KAYKIT_SCENE, ["Idle", "Walking_A", "Walking_B", "Walking_C", "Running_A", "Running_B", "Walking_D_Skeletons", "Walking_Backwards", "Running_Strafe_Left"], "foot.l", "foot.r", "hips")
	quit(0)
