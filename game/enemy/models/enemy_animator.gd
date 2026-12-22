class_name AshEnemyAnimator
extends SkeletalAnimator
## Plays a baked enemy rig's clips (retargeted UAL1) from an enemy's state. Same looping and attack re-timing
## as the player's SkeletalAnimator (the strike frame of the clip lands on the end of the windup, the
## rest plays out over the active and recovery time), but it samples the enemy's presentation_info()
## and its own measured movement instead of the player's action runner. Read-only: it only ever writes
## to the model's AnimationPlayer. IDLE is inherited.

const WALK_CLIP := "Walk"
const BACK_CLIP := "Walk_Back"
const STRAFE_L := "Strafe_L"
const STRAFE_R := "Strafe_R"
const RUN_CLIP := "Jog_Fwd"
const HIT_CLIP := "Hit_Chest"
const DEATH_CLIP := "Death"
const AIR_CLIP := "Jump"
const STAGGER_CLIP := "Stagger"
const GETUP_CLIP := "GetUp"
const WALK_PACE := 1.0 # m/s the walk clip covers at speed 1.0 and model scale 1
const JOG_PACE := 6.0
const TELEPORT_STEP := 1.5 # a bigger single-frame jump is a spawn / yank, not movement
const MOVE_EPS := 0.2
const HIT_SPEED := 1.0
## An impact beat on the actual off-the-ground transition, before the suspended idle.
const LIFT_RECOIL_SECONDS := 0.21
const AFTER_STRIKE_SECONDS := 0.55
## [clip, strike fraction (where the blow lands), end fraction]. Checked against the clips by
## tests/tools/diagnostics/measure_enemy_strikes.gd.
const E_CHOP := SuperheroAnimator.SWORD
const E_RETURN := SuperheroAnimator.RETURN_CUT
const E_FINISH := SuperheroAnimator.FINISHING_CUT
const THRUST := ["Punch_Cross", 0.192, 0.85]
const BASH := ["Punch_Jab", 0.183, 0.80]
const SPIN := ["Spin_Slash", SuperheroAnimator.SWORD_STRIKE, 0.85]
## The arm raise (Spell_Simple_Enter) takes the whole windup; the shot leaves at its end.
const CASTER_SHOOT := ["Cast", 0.516, 1.0]
## Attack clip per attack tag from the enemy.
const MELEE_ATTACKS := {
	&"strike_1": E_CHOP,
	&"strike_2": E_RETURN,
	&"combo_1": E_CHOP,
	&"combo_2": E_RETURN,
	&"combo_3": E_FINISH,
	&"sweep": SPIN,
	&"lunge": THRUST,
}

var clip_set := &"melee"
# Snapshot of the authored Idle frame zero (bone-only clips). Sampling the imported 100+ tracks
# synchronously when several parked enemies spawn can take milliseconds per enemy.
var _idle_skeleton: Skeleton3D
var _idle_source: Animation
const IDLE_POSITION := 1
const IDLE_ROTATION := 2
const IDLE_SCALE := 4
var _idle_channels := PackedByteArray()
var _idle_positions := PackedVector3Array()
var _idle_rotations: Array[Quaternion] = []
var _idle_scales := PackedVector3Array()
var _owner_enemy: Node
var _last_pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _hits := -1
var _attack_key := ""
var _getup_speed := 1.0
var _lift_recoil_left := 0.0

func setup(player: AnimationPlayer, owner_enemy: Node) -> void:
	blend_table = AshAnimTuning.ENEMY
	super.setup(player, owner_enemy)
	_owner_enemy = owner_enemy
	if owner_enemy is Node3D and (owner_enemy as Node3D).is_inside_tree():
		_last_pos = (owner_enemy as Node3D).global_position
	_cache_idle_pose()

func _cache_idle_pose() -> void:
	if pose_layer == null or not animation_player.has_animation(IDLE):
		return
	var skeleton := pose_layer.get_parent() as Skeleton3D
	var anim_root := animation_player.get_node_or_null(animation_player.root_node)
	var clip := animation_player.get_animation(IDLE)
	if skeleton == null or anim_root == null or not animation_player.root_motion_track.is_empty():
		return
	var channels := PackedByteArray()
	channels.resize(skeleton.get_bone_count())
	for index in clip.get_track_count():
		if not clip.track_is_enabled(index):
			continue
		var channel: int
		match clip.track_get_type(index):
			Animation.TYPE_POSITION_3D: channel = IDLE_POSITION
			Animation.TYPE_ROTATION_3D: channel = IDLE_ROTATION
			Animation.TYPE_SCALE_3D: channel = IDLE_SCALE
			_: return # A non-bone effect requires full animation evaluation.
		var path := clip.track_get_path(index)
		if path.get_subname_count() != 1 or anim_root.get_node_or_null(NodePath(path.get_concatenated_names())) != skeleton:
			return
		var bone := skeleton.find_bone(path.get_subname(0))
		if bone < 0:
			return
		channels[bone] |= channel
	# Evaluate once while the rig is built, not while the wave is being spawned.
	snap_to(IDLE)
	animation_player.seek(0.0, true)
	_idle_skeleton = skeleton
	_idle_source = clip
	_idle_channels = channels
	_idle_positions.resize(channels.size())
	_idle_rotations.resize(channels.size())
	_idle_scales.resize(channels.size())
	for bone in channels.size():
		_idle_positions[bone] = skeleton.get_bone_pose_position(bone)
		_idle_rotations[bone] = skeleton.get_bone_pose_rotation(bone)
		_idle_scales[bone] = skeleton.get_bone_pose_scale(bone)
	clip.changed.connect(_invalidate_idle_pose)

func _invalidate_idle_pose() -> void:
	_idle_channels.clear()

## Every clip the animator can ask for (the model smoke checks the rig has them all).
static func enemy_clips(for_set: StringName) -> Array[String]:
	var clips: Array[String] = [IDLE, RUN_CLIP, HIT_CLIP, DEATH_CLIP, WALK_CLIP, BACK_CLIP, STRAFE_L, STRAFE_R, STAGGER_CLIP, GETUP_CLIP, AIR_CLIP]
	if for_set == &"caster":
		clips.append(CASTER_SHOOT[0])
	else:
		var specs: Array = MELEE_ATTACKS.values()
		if for_set == &"shield":
			specs.append(BASH)
		for spec in specs:
			if not clips.has(spec[0]):
				clips.append(spec[0])
	return clips

## Idle pose, no blend: the enemy is being reused from the pool.
func reset() -> void:
	_attack_key = ""
	_hits = -1
	_lift_recoil_left = 0.0
	current_state = ""
	_vel = Vector3.ZERO
	if _owner_enemy is Node3D and (_owner_enemy as Node3D).is_inside_tree():
		_last_pos = (_owner_enemy as Node3D).global_position
	if animation_player == null:
		return
	snap_to(IDLE)
	var cached := (
		not _idle_channels.is_empty()
		and animation_player.current_animation == IDLE
		and animation_player.get_animation(IDLE) == _idle_source
		and animation_player.root_motion_track.is_empty()
		and _idle_skeleton.get_bone_count() == _idle_channels.size()
	)
	if not cached:
		animation_player.seek(0.0, true)
		return
	animation_player.seek(0.0, false)
	# Apply only driven channels, just as the engine's seek does. Reapply them immediately:
	# waiting for the next animation tick could briefly show a death pose.
	for bone in _idle_channels.size():
		var channel := _idle_channels[bone]
		if channel & IDLE_POSITION:
			_idle_skeleton.set_bone_pose_position(bone, _idle_positions[bone])
		if channel & IDLE_ROTATION:
			_idle_skeleton.set_bone_pose_rotation(bone, _idle_rotations[bone])
		if channel & IDLE_SCALE:
			_idle_skeleton.set_bone_pose_scale(bone, _idle_scales[bone])

func _physics_process(delta: float) -> void:
	if animation_player == null or _owner_enemy == null or not is_instance_valid(_owner_enemy):
		return
	var info: Dictionary = _owner_enemy.call("presentation_info")
	var phase := String(info.get("phase", "idle"))
	var just_launched := phase == "airborne" and current_state != "airborne"
	current_state = phase
	_lift_recoil_left = maxf(_lift_recoil_left - delta, 0.0) if phase == "airborne" else 0.0
	_track_motion(delta)
	if phase != "windup" and phase != "active" and phase != "recovery" and phase != "link":
		_attack_key = ""
	match phase:
		"dead":
			_play(DEATH_CLIP, K_DEAD, 1.0)
		"hitstun":
			var hits := int(info.get("hits", 0))
			_play(HIT_CLIP, K_HIT, HIT_SPEED, hits != _hits)
			if hits != _hits and pose_layer != null:
				_flinch_flip = -_flinch_flip
				pose_layer.flinch(0.8, _flinch_flip)
			_hits = hits
		"stagger":
			_play(STAGGER_CLIP, K_HIT, 1.0)
		"airborne":
			if just_launched:
				_lift_recoil_left = LIFT_RECOIL_SECONDS
				if pose_layer != null:
					pose_layer.flinch(1.1, 1.0)
			if _lift_recoil_left > 0.0:
				_play(HIT_CLIP, K_HIT, HIT_SPEED, just_launched)
			else:
				_play(AIR_CLIP, K_AIR, 1.0)
		"getup":
			if current_clip != GETUP_CLIP and animation_player.has_animation(GETUP_CLIP):
				# Fit the whole stand-up into the remaining get-up window, once, on entry.
				_getup_speed = animation_player.get_animation(GETUP_CLIP).length / maxf(float(info.get("getup_left", 1.0)), 0.3)
			_play(GETUP_CLIP, &"getup", _getup_speed)
		"windup", "active", "recovery", "link":
			_play_attack(phase, info)
		_:
			_locomotion()
	_hits = int(info.get("hits", 0))

func _track_motion(delta: float) -> void:
	if not (_owner_enemy is Node3D):
		return
	var pos := (_owner_enemy as Node3D).global_position
	var step := pos - _last_pos
	step.y = 0.0
	_last_pos = pos
	var v := step / maxf(delta, 0.0001) if step.length() < TELEPORT_STEP else Vector3.ZERO
	_vel = _vel.lerp(v, 1.0 - exp(-14.0 * delta))

func _locomotion() -> void:
	var speed := _vel.length()
	if speed < MOVE_EPS:
		_play(IDLE, K_IDLE, 1.0)
		return
	var basis := (_owner_enemy as Node3D).global_transform.basis
	var forward := -basis.z.normalized()
	var right := basis.x.normalized()
	var f := _vel.dot(forward)
	var r := _vel.dot(right)
	var scale := _model_scale()
	if absf(r) > absf(f) * 1.2:
		var side := STRAFE_R if r > 0.0 else STRAFE_L
		_play(side, K_MOVE, AshAnimTuning.pace_scale(side, speed, WALK_PACE, scale))
	elif f < 0.0:
		_play(BACK_CLIP, K_MOVE, AshAnimTuning.pace_scale(BACK_CLIP, speed, WALK_PACE, scale))
	elif speed <= WALK_PACE * scale * AshAnimTuning.PACE_SCALE_MAX * 1.15:
		_play(WALK_CLIP, K_MOVE, AshAnimTuning.pace_scale(WALK_CLIP, speed, WALK_PACE, scale))
	else:
		_play(RUN_CLIP, K_MOVE, AshAnimTuning.pace_scale(RUN_CLIP, speed, JOG_PACE, scale))

func _spec_for_tag(tag: String) -> Array:
	if clip_set == &"caster":
		return CASTER_SHOOT
	if clip_set == &"assassin" and tag == "strike_2":
		return E_CHOP # blade drawn back through the windup, then a deep step-in slash that carries the lunge
	if clip_set == &"shield" and tag == "lunge":
		return BASH
	return MELEE_ATTACKS.get(StringName(tag), E_CHOP)

func _play_attack(phase: String, info: Dictionary) -> void:
	var tag := String(info.get("attack", ""))
	var spec := _spec_for_tag(tag)
	var clip: String = spec[0]
	if not animation_player.has_animation(clip):
		_locomotion()
		return
	var length := animation_player.get_animation(clip).length
	var strike: float = spec[1]
	var end: float = spec[2]
	if phase == "windup":
		var windup_key := tag + ":w"
		if _attack_key != windup_key:
			_attack_key = windup_key
			# Crossfade from the pose on screen into the first windup frame (the pose layer's blend runs on its own
			# clock, so it keeps going while the clip itself is driven by seek() at speed 0).
			_begin(clip, K_ATTACK)
		# The pose follows the windup's own timer, so hitstop and chill freeze and slow it with the logic.
		animation_player.speed_scale = 0.0
		animation_player.seek(clampf(float(info.get("progress", 0.0)), 0.0, 1.0) * strike * length, true)
		return
	var post_key := tag + ":p"
	if _attack_key == post_key:
		return # the clip plays its tail on its own
	var after_windup := _attack_key == tag + ":w"
	_attack_key = post_key
	if after_windup:
		# The windup ended on the strike frame: same pose, so continue without a fade.
		current_clip = clip
		current_kind = K_ATTACK
		animation_player.play(clip, 0.0)
	else:
		_begin(clip, K_ATTACK) # a linked attack or a strike with no windup: fade from whatever was showing
	animation_player.seek(strike * length, true)
	animation_player.speed_scale = ((end - strike) * length) / AFTER_STRIKE_SECONDS
