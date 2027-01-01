class_name SkeletalAnimator
extends Node
## Plays the rigged model's own clips from the player's state. Read-only: it samples
## get_state_label(), the action runner snapshot and the motor velocity, and only ever writes
## to the model's AnimationPlayer. Attack clips are re-timed so the clip's strike frame lands on
## the CombatAction's first active tick (the tick the blow connects, and where hitstop freezes it)
## and the swing ends with the action. Actions with no hit window keep it mid active window.

## Crossfades come from AshAnimTuning (data); `K_*` are the state kinds its tables are keyed by.
const K_IDLE := &"idle"
const K_MOVE := &"move"
const K_GUARD := &"guard"
const K_ATTACK := &"attack"
const K_DODGE := &"dodge"
const K_AIR := &"air"
const K_LAND := &"land"
const K_HIT := &"hit"
const K_DEAD := &"dead"
## Blend argument meaning "look the crossfade up in the table".
const AUTO := -1.0
const RUN_SPEED := 5.0
const WALK_BELOW := 2.2
const LOOPED: Array[String] = ["Idle", "Walking_A", "Walking_B", "Walking_C", "Running_A", "Running_B", "Blocking", "Jump_Idle", "2H_Melee_Idle"]

const IDLE := "Idle"
const WALK := "Walking_A"
const RUN := "Running_A"
const GUARD := "Blocking"
const HIT := "Hit_A"
const DEATH := "Death_A"
const DODGE := "Dodge_Forward"
const AIR_RISE := "Jump_Start"
const AIR := "Jump_Idle"
const LAND := "Jump_Land"
const LAND_SECONDS := 0.3
const LAND_MIN_FALL := 3.0

## Authored windup-to-impact poses. Axes are in skeleton space (+Z forward).
## [main arm pitch/yaw/roll, off arm, chest pitch, blade-axis outward sweep].
const LAUNCH_POSES := {
	&"rising_cut": [Vector3(-136, 0, -17), Vector3(-32, 0, 10), -10.0, -0.18],
	&"high_kick": [Vector3(-52, 6, -23), Vector3(-38, 8, 20), -17.0, 0.0],
	&"twin_rise": [Vector3(-127, -9, -29), Vector3(-109, 10, 28), -6.0, -0.33],
	&"chain_snap": [Vector3(-111, -16, -39), Vector3(-38, 7, 22), -8.0, -0.27],
	&"free_hand": [Vector3(-127, 8, -6), Vector3(-15, 0, 29), -12.0, 0.0],
	&"spin_kick": [Vector3(-34, 0, -24), Vector3(-30, 0, 24), -8.0, 0.0],
	&"axe_kick": [Vector3(-62, 6, -26), Vector3(-48, 8, 24), -6.0, 0.0],
	&"uppercut": [Vector3(-127, 8, -6), Vector3(-15, 0, 29), -12.0, 0.0],
}
## Actions whose body is posed through the launcher layer (arms, chest twist and one leg driven on the bones) instead of a
## punch clip: the gauntlet chain's high kick (right leg), spin kick (left leg), overhead axe kick (right heel drop) and
## rising uppercut. Style names are LAUNCH_POSES rows; KICK_LEG says which leg kicks and how far the chest twists.
const CHAIN_POSES := {
	&"gauntlets_light_3": &"high_kick", &"gauntlets_light_4": &"spin_kick",
	&"gauntlets_chain_axe_kick": &"axe_kick", &"gauntlets_chain_uppercut": &"uppercut",
}
const KICK_LEG := {&"high_kick": &"right", &"axe_kick": &"right", &"spin_kick": &"left"}
const TWIST_SCALE := {&"spin_kick": 3.2}
## Overhead heel drop: [thigh, knee, ankle] raised straight up, held, then dropped through contact.
const AXE_RAISED := Vector3(-168, 6, -12)
const AXE_DROP := Vector3(-52, 8, -8)
const LAUNCH_CHAMBER := Vector3(19, 0, -9)
const LAUNCH_OFF_CHAMBER := Vector3(-9, 0, 10)
## [thigh lift, knee fold, ankle extension] in skeleton space. Left foot stays the planted pivot.
const KICK_CHAMBER := Vector3(-52, 98, -18)
const KICK_CONTACT := Vector3(-129, 19, -17)
const KICK_FOLD := Vector3(-70, 68, -15)
## Three beats remapped to authored action windows: load low, lift at first active frame, recover.
const LAUNCH_CONTACT := 0.45
const LAUNCH_APEX := 0.56
const LAUNCH_ACTIVE_END := 0.7

## Attack clip per action id: [clip, strike fraction (peak hand speed), end fraction (tail not played)].
## Re-measured with tests/tools/diagnostics/measure_strike_frames.gd (weapon tip / fastest hand, smoothed): the KayKit
## fractions hold. clip: table -> measured. Slice_Horizontal .25 -> .24, Slice_Diagonal .40 -> .42, Chop .56 -> .55,
## Stab .25 -> .24, 2H Chop .45 -> .44 (hand) / .51 (tip), 2H Spin .49 -> .48 (hand) / .30 (tip), 2H Slice .36 -> .36,
## 2H Spinning .40 -> .39. Spellcast_Shoot (enemy caster, .42) is left alone on purpose: its hands peak at .09 but the
## telegraph needs the arm raise spread across the windup.
const SLICE_H := ["1H_Melee_Attack_Slice_Horizontal", 0.25, 0.65]
const SLICE_D := ["1H_Melee_Attack_Slice_Diagonal", 0.40, 0.80]
const CHOP := ["1H_Melee_Attack_Chop", 0.56, 0.90]
const STAB := ["1H_Melee_Attack_Stab", 0.25, 0.60]
const HEAVY_CHOP := ["2H_Melee_Attack_Chop", 0.45, 0.85]
const HEAVY_SPIN := ["2H_Melee_Attack_Spin", 0.49, 0.90]
const SLICE_2H := ["2H_Melee_Attack_Slice", 0.36, 0.75]
const SPINNING := ["2H_Melee_Attack_Spinning", 0.40, 0.95]
const LIGHT_CYCLE := [SLICE_H, SLICE_D, CHOP, STAB]
## Bare-fist openers. The pack only throws Punch_A with the right hand, so the left jab is its mirror image (setup).
const CROSS_PUNCH := ["Unarmed_Melee_Attack_Punch_A", 0.32, 0.70]
const JAB_PUNCH := ["Unarmed_Jab_L", 0.32, 0.70]
const PUNCH_CLIPS := {&"jab": JAB_PUNCH, &"cross": CROSS_PUNCH}
const ACTION_CLIPS := {
	&"light_opener": SLICE_H, &"light_follow": SLICE_D, &"light_finish": CHOP,
	&"heavy_neutral": HEAVY_CHOP, &"heavy_finish": HEAVY_SPIN, &"dash_attack": STAB,
	&"launcher": SLICE_2H, &"slam": HEAVY_CHOP, &"air_light_1": SLICE_H, &"air_light_2": SLICE_D,
	&"air_light_3": CHOP, &"air_finisher": SPINNING,
	# Exact presentation choices for the new Training casts, not the unrelated numeric suffix fallback.
	&"katana_skill_epitaph_r2": SLICE_D, &"gauntlets_skill_anvil_gate_r2": HEAVY_CHOP,
	&"twin_blades_skill_cross_weave_r2": SLICE_D, &"chain_whip_skill_reave_line_r2": SLICE_H,
}

var animation_player: AnimationPlayer
var current_clip := ""
## State kind of the clip playing now (a K_* constant).
var current_kind: StringName = K_IDLE
## Crossfade table (AshAnimTuning.HERO / ENEMY); subclasses swap it.
var blend_table: Dictionary = AshAnimTuning.HERO
## Pose layer on the model's skeleton: snapshot crossfades, breathing and flinch. Null when the rig has no skeleton.
var pose_layer: AshPoseLayer
## Last state this animator resolved, for tests and capture tools.
var current_state := ""
var _player: Node
var _motor: Node
var _instance_id := -1
var _last_elapsed := -1.0
var _land_left := 0.0
var _last_label := ""
var _flinch_flip := 1.0
## Read by the real mounted weapon (launcher only). Zero outside the action.
var launcher_axis := Vector3.ZERO
var launcher_off_axis := Vector3.ZERO
var launcher_weight := 0.0
var _launcher_override := false
## Opt-in for exact Lab character assets; keeps other skins on their established clock.
var phase_locked_lab_motion := false

func setup(player: AnimationPlayer, owner_player: Node) -> void:
	animation_player = player
	_player = owner_player
	_motor = owner_player.get("motor") as Node if owner_player != null else null
	process_physics_priority = 1002
	for clip in LOOPED:
		if animation_player.has_animation(clip):
			var animation := animation_player.get_animation(clip)
			# Imported clips are shared; a no-op write can invalidate another rig's pose cache.
			if animation.loop_mode != Animation.LOOP_LINEAR:
				animation.loop_mode = Animation.LOOP_LINEAR
	_install_left_jab()
	_attach_pose_layer()
	if _player != null and _player.has_signal("landed"):
		_player.connect("landed", _on_landed)
	_play(IDLE, K_IDLE, 1.0)

func _install_left_jab() -> void:
	if animation_player.has_animation(CROSS_PUNCH[0]) and not animation_player.has_animation(JAB_PUNCH[0]):
		animation_player.get_animation_library(&"").add_animation(JAB_PUNCH[0], _mirrored(animation_player.get_animation(CROSS_PUNCH[0])))

## Left/right mirror of a clip on a symmetric rig whose sided bones end in ".l" / ".r".
static func _mirrored(source: Animation) -> Animation:
	var clip := source.duplicate(true) as Animation
	for track in clip.get_track_count():
		var path := String(clip.track_get_path(track))
		if path.ends_with(".l"):
			clip.track_set_path(track, NodePath(path.left(-2) + ".r"))
		elif path.ends_with(".r"):
			clip.track_set_path(track, NodePath(path.left(-2) + ".l"))
		for key in clip.track_get_key_count(track):
			match clip.track_get_type(track):
				Animation.TYPE_POSITION_3D:
					var p: Vector3 = clip.track_get_key_value(track, key)
					clip.track_set_key_value(track, key, Vector3(-p.x, p.y, p.z))
				Animation.TYPE_ROTATION_3D:
					var q: Quaternion = clip.track_get_key_value(track, key)
					clip.track_set_key_value(track, key, Quaternion(q.x, -q.y, -q.z, q.w))
	return clip

## Adds the AshPoseLayer as the first modifier on the clips' skeleton (so IK modifiers such as the bow pose run after it).
func _attach_pose_layer() -> void:
	animation_player.playback_default_blend_time = 0.0
	var anim_root := animation_player.get_node_or_null(animation_player.root_node)
	var skeleton := anim_root.find_child("Skeleton3D", true, false) as Skeleton3D if anim_root != null else null
	if skeleton == null:
		return
	pose_layer = AshPoseLayer.new()
	pose_layer.name = "PoseLayer"
	skeleton.add_child(pose_layer)
	skeleton.move_child(pose_layer, 0)

func _model_scale() -> float:
	return pose_layer.world_scale() if pose_layer != null else 1.0

## Marks a clip as playing right away with no crossfade (pooled enemy reuse, tests).
func snap_to(clip: String) -> void:
	if pose_layer != null:
		pose_layer.cancel()
	current_clip = ""
	_play(clip, K_IDLE, 1.0, true, 0.0)

## Every clip name this animator can ask for.
static func required_clips() -> Array[String]:
	var clips: Array[String] = [IDLE, WALK, RUN, GUARD, HIT, DEATH, DODGE, AIR_RISE, AIR, LAND]
	var specs: Array = LIGHT_CYCLE.duplicate()
	specs.append_array(ACTION_CLIPS.values())
	for spec in specs:
		if not clips.has(spec[0]):
			clips.append(spec[0])
	return clips

## Clip spec for any action id (katana, aerial and the other weapons' sets).
static func attack_spec(action_id: String) -> Array:
	var key := StringName(action_id)
	if ACTION_CLIPS.has(key):
		return ACTION_CLIPS[key]
	var punch := _punch_spec(action_id)
	if not punch.is_empty():
		return punch
	if action_id.contains("dash") or action_id.contains("counter"):
		return STAB
	if action_id.contains("spin") or action_id.contains("orbit"):
		return HEAVY_SPIN
	if action_id.contains("heavy") or action_id.contains("charge") or action_id.contains("dive"):
		return HEAVY_CHOP
	var digits := ""
	for i in range(action_id.length() - 1, -1, -1):
		if action_id[i] < "0" or action_id[i] > "9":
			break
		digits = action_id[i] + digits
	if digits != "":
		return LIGHT_CYCLE[(int(digits) - 1) % LIGHT_CYCLE.size()]
	return SLICE_H

## Light hits of a bare-fist weapon (its body clips are only jabs and crosses) follow the weapon's hand order.
static func _punch_spec(action_id: String) -> Array:
	for id in WeaponRegistry.owned_ids():
		if not action_id.begins_with(String(id) + "_light_"):
			continue
		var def := WeaponRegistry.get_def(id)
		if def == null or def.body_light_clips.is_empty() or not def.body_light_clips.all(func(kind: StringName) -> bool: return PUNCH_CLIPS.has(kind)):
			break
		return PUNCH_CLIPS[def.body_light_clips[(maxi(action_id.to_int(), 1) - 1) % def.body_light_clips.size()]]
	return []

func _on_landed(fall_speed: float) -> void:
	if absf(fall_speed) >= LAND_MIN_FALL:
		_land_left = LAND_SECONDS

func _physics_process(delta: float) -> void:
	if animation_player == null or _player == null or not is_instance_valid(_player):
		return
	var label := String(_player.call("get_state_label"))
	current_state = label
	_land_left = maxf(_land_left - delta, 0.0)
	var vel := Vector3.ZERO
	if _motor != null and is_instance_valid(_motor):
		vel = _motor.get("velocity")
	var speed := Vector2(vel.x, vel.z).length()
	if _try_launcher(label, IDLE):
		return
	_drive_legs(label, vel)
	if label.begins_with("attack:") or label == "slam":
		if _rig_drives_attack():
			# Archery: the base pose holds still and SkeletalBowPose raises, draws and releases the arms.
			_instance_id = -1
			_play(IDLE, K_IDLE, 1.0)
			return
		_attack(label)
		return
	_instance_id = -1
	_step_layers(label, speed)
	match label:
		"dead":
			_play(DEATH, K_DEAD, _death_speed(DEATH))
		"hitstun":
			_play(HIT, K_HIT, 1.0)
		"dodge":
			_play(DODGE, K_DODGE, 1.0)
		"guard":
			_play(GUARD, K_GUARD, 1.0)
		"issen":
			_play(STAB[0], K_ATTACK, 2.0)
		"zip", "air":
			_land_left = 0.0
			var rising := float(_player.call("vertical_velocity")) > 1.0 if _player.has_method("vertical_velocity") else vel.y > 1.0
			_play(AIR_RISE if label == "air" and rising else AIR, K_AIR, 1.0)
		_:
			if _land_left > 0.0 and speed < WALK_BELOW:
				_play(LAND, K_LAND, 1.0)
			elif speed > 0.1:
				var walking := speed < WALK_BELOW
				var clip := WALK if walking else RUN
				_play(clip, K_MOVE, AshAnimTuning.pace_scale(clip, speed, 1.6 if walking else RUN_SPEED, _model_scale()))
			else:
				_play(IDLE, K_IDLE, 1.0)

## Walk and run clip names the leg override samples; rigs with another clip set override this.
func _leg_clips() -> Array[String]:
	return [WALK, RUN]

## While the body clip holds the legs still (guard stance, attack clips) but the body travels, the pose layer swaps the leg
## bones for a walk/run clip so the feet step (strafe while guarding, dash attack, the attack after a dodge).
## Moving backwards against the facing plays the clip in reverse. Presentation only: reads velocity and facing.
func _drive_legs(label: String, vel: Vector3) -> void:
	if pose_layer == null:
		return
	var guard := label == "guard"
	var attack := label.begins_with("attack:") or label == "slam"
	var flat := Vector3(vel.x, 0.0, vel.z)
	var speed := flat.length()
	var min_speed := AshAnimTuning.LEG_MOVE_SPEED if guard else AshAnimTuning.LEG_ATTACK_SPEED
	if not (guard or attack) or speed < min_speed or _launcher_override or _rig_drives_attack():
		pose_layer.leg_target = 0.0
		return
	var names := _leg_clips()
	var walking := speed < WALK_BELOW
	var clip := names[0] if walking else names[1]
	if not animation_player.has_animation(clip):
		pose_layer.leg_target = 0.0
		return
	var anim := animation_player.get_animation(clip)
	# Walk and run have different phases: once the override is showing, keep its clip (a swap would pop the feet).
	if pose_layer.leg_clip != null and pose_layer.leg_weight() > 0.0:
		anim = pose_layer.leg_clip
		clip = names[0] if anim == animation_player.get_animation(names[0]) else names[1]
		walking = clip == names[0]
	elif pose_layer.leg_clip != anim:
		pose_layer.leg_clip = anim
		pose_layer.leg_time = 0.0
	var pace := AshAnimTuning.pace_scale(clip, speed, 1.6 if walking else RUN_SPEED, _model_scale())
	var facing := Vector3.ZERO
	if _motor != null and is_instance_valid(_motor):
		var f: Variant = _motor.get("facing")
		if f is Vector3:
			facing = Vector3((f as Vector3).x, 0.0, (f as Vector3).z)
	var dir := 1.0
	if facing.length_squared() > 0.01 and facing.normalized().dot(flat / speed) < -0.3:
		dir = -1.0
	pose_layer.leg_time += get_physics_process_delta_time() * pace * dir
	pose_layer.leg_target = 1.0

## Visual clock mapped to this slot's startup, active and recovery. No hit result is needed to lift.
static func launcher_progress(action: CombatAction, elapsed: float) -> float:
	if elapsed < action.startup_seconds:
		return LAUNCH_CONTACT * elapsed / maxf(action.startup_seconds, 0.001)
	var active_end := action.startup_seconds + action.active_seconds
	if elapsed <= active_end:
		return lerpf(LAUNCH_CONTACT, LAUNCH_ACTIVE_END, (elapsed - action.startup_seconds) / maxf(action.active_seconds, 0.001))
	return lerpf(LAUNCH_ACTIVE_END, 1.0, clampf((elapsed - active_end) / maxf(action.recovery_seconds, 0.001), 0.0, 1.0))

static func launcher_rise(progress: float) -> float:
	return smoothstep(0.18, LAUNCH_CONTACT, progress) * (1.0 - smoothstep(LAUNCH_APEX, 0.98, progress))

## Launcher-layer pose style for this state label, or &"" when the body plays a clip.
func _launcher_style(label: String) -> StringName:
	if label == "attack:launcher":
		var weapon: WeaponDef = _player.call("active_weapon") as WeaponDef if _player.has_method("active_weapon") else null
		return weapon.launcher_pose if weapon != null else &"rising_cut"
	if label.begins_with("attack:"):
		return CHAIN_POSES.get(StringName(label.substr(7)), &"") as StringName
	return &""

func _try_launcher(label: String, idle_clip: String) -> bool:
	var style := _launcher_style(label)
	if style == &"":
		if _launcher_override:
			_launcher_override = false
			launcher_axis = Vector3.ZERO
			launcher_off_axis = Vector3.ZERO
			launcher_weight = 0.0
			pose_layer.clear_launcher()
			current_clip = ""  # re-enter the next clip even when its name is also Idle
		return false
	if pose_layer == null:
		return false
	pose_layer.leg_target = 0.0 # the early return skips _drive_legs: a walking stride must not stay frozen under the pose
	var runner: ActionRunner = _player.get("action_runner") as ActionRunner
	if runner == null or runner.current_action == null:
		return false
	var rows: Array = LAUNCH_POSES.get(style, LAUNCH_POSES[&"rising_cut"])
	var authored_spec: Array = _spec_for("launcher") if label == "attack:launcher" else []
	var authored := _first_active_clip(authored_spec) and animation_player.has_animation(authored_spec[0])
	if not _launcher_override and not authored:
		_play(idle_clip, K_ATTACK, 0.0, true)
		animation_player.seek(0.0, true)
		_launcher_override = true
	var progress := launcher_progress(runner.current_action, float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND)
	var prepare := smoothstep(0.0, 0.18, progress) * (1.0 - smoothstep(0.18, LAUNCH_CONTACT, progress))
	var rise := launcher_rise(progress)
	var sweep := float(rows[3])
	launcher_weight = maxf(prepare, rise) if not is_zero_approx(sweep) else 0.0
	launcher_axis = Vector3(sweep, lerpf(-0.7, 0.92, rise), lerpf(0.45, 0.42, rise)).normalized()
	launcher_off_axis = Vector3(-sweep, lerpf(-0.54, 0.84, rise), 0.54).normalized() if style == &"twin_rise" else Vector3.ZERO
	if authored:
		# The Lab skeleton clip owns the arm, chest and legs. The existing
		# weapon-axis layer remains responsible only for the held prop.
		pose_layer.clear_launcher()
		pose_layer.leg_target = 0.0
		_launcher_override = true
		_attack(label)
		return true
	_instance_id = -1
	_step_layers("attack", 0.0)
	pose_layer.launcher_right = LAUNCH_CHAMBER * prepare + (rows[0] as Vector3) * rise
	pose_layer.launcher_left = LAUNCH_OFF_CHAMBER * prepare + (rows[1] as Vector3) * rise
	pose_layer.launcher_chest = 14.0 * prepare + float(rows[2]) * rise
	var unwind := smoothstep(0.14, LAUNCH_CONTACT, progress) * (1.0 - smoothstep(LAUNCH_APEX, 0.92, progress))
	var twist_scale: float = TWIST_SCALE.get(style, 1.0)
	pose_layer.launcher_twist = (-17.0 * prepare + 19.0 * unwind) * twist_scale
	pose_layer.launcher_elbow_right = -24.0 * prepare + 25.0 * rise
	pose_layer.launcher_elbow_left = -14.0 * prepare + 12.0 * rise
	var kick := _kick_for(style, progress)
	var left: bool = KICK_LEG.get(style, &"right") == &"left"
	pose_layer.launcher_leg = Vector3.ZERO if left else kick
	pose_layer.launcher_leg_left = kick if left else Vector3.ZERO
	return true

static func _kick_for(style: StringName, progress: float) -> Vector3:
	if style == &"axe_kick":
		return _axe_kick(progress)
	return _launcher_kick(progress) if KICK_LEG.has(style) else Vector3.ZERO

## Raise the heel overhead, hold, drop through contact, recover.
static func _axe_kick(progress: float) -> Vector3:
	if progress <= 0.3:
		return Vector3.ZERO.lerp(AXE_RAISED, smoothstep(0.0, 0.3, progress))
	if progress <= LAUNCH_CONTACT:
		return AXE_RAISED
	if progress <= LAUNCH_ACTIVE_END:
		return AXE_RAISED.lerp(AXE_DROP, smoothstep(LAUNCH_CONTACT, LAUNCH_APEX, progress))
	return AXE_DROP.lerp(Vector3.ZERO, smoothstep(LAUNCH_ACTIVE_END, 0.98, progress))

## Four continuous beats: chamber, drive through contact, recoil under control, plant.
static func _launcher_kick(progress: float) -> Vector3:
	if progress <= 0.19:
		return Vector3.ZERO.lerp(KICK_CHAMBER, smoothstep(0.0, 0.19, progress))
	if progress <= LAUNCH_CONTACT:
		return KICK_CHAMBER.lerp(KICK_CONTACT, smoothstep(0.19, LAUNCH_CONTACT, progress))
	if progress <= LAUNCH_ACTIVE_END:
		return KICK_CONTACT.lerp(KICK_FOLD, smoothstep(LAUNCH_APEX, LAUNCH_ACTIVE_END, progress))
	return KICK_FOLD.lerp(Vector3.ZERO, smoothstep(LAUNCH_ACTIVE_END, 0.98, progress))

## Clip spec for an action id; rigs with another clip set override this.
func _spec_for(action_id: String) -> Array:
	return attack_spec(action_id)

## True when the equipped weapon's rig animates the attack itself (WeaponDef.rig_drives_attack).
func _rig_drives_attack() -> bool:
	if not _player.has_method("active_weapon"):
		return false
	var def: Variant = _player.call("active_weapon")
	return def != null and bool(def.get("rig_drives_attack"))

## An optional matched hand socket for a reviewed character/weapon pair.
func has_reviewed_weapon_grip() -> bool:
	return false

func reviewed_weapon_grip(_left: bool) -> Transform3D:
	return Transform3D.IDENTITY

## Optional Lab clip spec element 3 marks the artist's first-contact frame.
static func _first_active_clip(spec: Array) -> bool:
	return spec.size() > 3 and bool(spec[3])

## Optional presentation transition; never changes clip phase or action timing.
func _attack_entry_blend(_from_clip: String, _action_id: String) -> float:
	return AUTO

func _attack(label: String) -> void:
	var runner: Variant = _player.get("action_runner")
	var action: CombatAction = runner.get("current_action") as CombatAction if runner != null else null
	var action_id := label.substr(7) if label.begins_with("attack:") else "slam"
	var spec := _spec_for(action_id)
	var clip: String = spec[0]
	if not animation_player.has_animation(clip):
		_play(IDLE, K_IDLE, 1.0)
		return
	_step_layers("attack", 0.0)
	var length := animation_player.get_animation(clip).length
	var snap: Dictionary = runner.call("snapshot") if runner != null else {}
	var elapsed := float(snap.get("elapsed_seconds", 0.0))
	var instance := int(snap.get("instance_id", 0))
	var total := 0.0
	var strike_t := 0.0
	if action != null:
		total = action.startup_seconds + action.active_seconds + action.recovery_seconds
		if _first_active_clip(spec) or not action.hit_windows.is_empty():
			# A blow connects on the first active tick and hitstop holds that pose. Respect
			# the exact simulation tick, including fractional authored windows.
			var ticks: float = ActionRunner.TICKS_PER_SECOND
			strike_t = maxf(1.0, ceilf(action.startup_seconds * ticks - 1e-6)) / ticks
		else:
			# Charges, slams and other moves without a hit window: a held charge must not sit on contact.
			strike_t = maxf(action.startup_seconds + action.active_seconds * 0.5, 0.001)
	if total <= 0.0:
		_play(clip, K_ATTACK, 1.0)
		return
	var strike: float = spec[1]
	var end: float = spec[2]
	var fresh := current_clip != clip or instance != _instance_id or elapsed < _last_elapsed
	_instance_id = instance
	if phase_locked_lab_motion or _first_active_clip(spec):
		if fresh:
			_play(clip, K_ATTACK, 0.0, true, _attack_entry_blend(current_clip, action_id))
		# Element 4 optionally starts at a slice within the same continuous
		# artist clip. Keep phase sampling relative to that slice's origin.
		var start := float(spec[4]) if spec.size() > 4 else 0.0
		var sample := (start + AshAnimTuning.lab_attack_fraction(elapsed, strike_t, total, strike - start, end - start)) * length
		if fresh or not is_equal_approx(elapsed, _last_elapsed):
			# Pose-only seek from the runner. No animation events, root motion,
			# or second clock to catch up (including when hitstop freezes time).
			animation_player.seek(clampf(sample, 0.0, length), true, true)
		_last_elapsed = elapsed
		return
	var before := elapsed <= strike_t
	var seg_clip := (strike * length) / strike_t if before else ((end - strike) * length) / maxf(total - strike_t, 0.001)
	var target := strike * length * (elapsed / strike_t) if before else (strike + (end - strike) * ((elapsed - strike_t) / maxf(total - strike_t, 0.001))) * length
	# Hitstop and any other stall freeze the runner's elapsed time; freeze the pose with it.
	var advancing := elapsed > _last_elapsed
	_last_elapsed = elapsed
	if fresh:
		_play(clip, K_ATTACK, seg_clip, true)
		animation_player.seek(clampf(target, 0.0, length), false)
		return
	animation_player.speed_scale = seg_clip if advancing else 0.0
	# A stall holds the runner's exact pose, not wherever playback had run on to before it.
	if not advancing or absf(animation_player.current_animation_position - target) > 0.06:
		animation_player.seek(clampf(target, 0.0, length), not advancing)

## Plays `clip` as state `kind`. A change of clip (or `restart`) crossfades from the pose on screen over the table's time
## for (previous kind -> kind); `seconds` overrides the table (0 = hard cut).
func _play(clip: String, kind: StringName, speed: float, restart := false, seconds := AUTO) -> void:
	if not animation_player.has_animation(clip):
		return
	animation_player.speed_scale = speed
	if current_clip == clip and not restart:
		return  # looped clips keep running; one-shots (hit, death, jump start) hold their last frame
	_begin(clip, kind, seconds)

func _begin(clip: String, kind: StringName, seconds := AUTO) -> void:
	var fade := AshAnimTuning.blend_seconds(blend_table, current_kind, kind) if seconds < 0.0 else seconds
	current_clip = clip
	current_kind = kind
	if pose_layer != null:
		pose_layer.begin_blend(fade)
		animation_player.play(clip, 0.0)
	else:
		animation_player.play(clip, fade)

## Breathing fades in while standing (or guarding); the flinch fires on the first tick of a hit stun.
func _step_layers(label: String, _speed: float) -> void:
	if pose_layer == null:
		return
	pose_layer.breath_weight = 1.0 if label == "idle" else (0.6 if label == "guard" else 0.0)
	if label == "hitstun" and _last_label != "hitstun":
		_flinch_flip = -_flinch_flip
		pose_layer.flinch(1.0, _flinch_flip)
	_last_label = label

## Death slows toward the end of the clip so the body settles instead of stopping dead.
func _death_speed(clip: String) -> float:
	if current_clip != clip or not animation_player.has_animation(clip):
		return 1.0
	var f := clampf(animation_player.current_animation_position / maxf(animation_player.get_animation(clip).length, 0.01), 0.0, 1.0)
	var t := clampf((f - 0.5) / 0.5, 0.0, 1.0)
	return lerpf(1.0, AshAnimTuning.DEATH_END_SPEED, t * t * (3.0 - 2.0 * t))
