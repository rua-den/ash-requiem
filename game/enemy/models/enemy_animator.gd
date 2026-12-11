class_name AshEnemyAnimator
extends SkeletalAnimator
## Plays a KayKit rig's own clips from an enemy's state. Same clip set, looping and attack re-timing
## as the player's SkeletalAnimator (the strike frame of the clip lands on the end of the windup, the
## rest plays out over the active and recovery time), but it samples the enemy's presentation_info()
## and its own measured movement instead of the player's action runner. Read-only: it only ever writes
## to the model's AnimationPlayer.

const WALK_CLIP := "Walking_D_Skeletons"
const BACK_CLIP := "Walking_Backwards"
const STRAFE_L := "Running_Strafe_Left"
const STRAFE_R := "Running_Strafe_Right"
const STAGGER_CLIP := "Hit_B"
const GETUP_CLIP := "Lie_StandUp"
const WALK_PACE := 1.4 # m/s the walk clip covers at speed 1.0
const RUN_FROM := 3.0
const TELEPORT_STEP := 1.5 # a bigger single-frame jump is a spawn / yank, not movement
const MOVE_EPS := 0.2
const HIT_SPEED := 1.6
const AFTER_STRIKE_SECONDS := 0.55
const CASTER_SHOOT := ["Spellcast_Shoot", 0.42, 1.0]
## Attack clip per attack tag from the enemy; the strike fraction is where the blow lands.
const MELEE_ATTACKS := {
	&"strike_1": SkeletalAnimator.CHOP,
	&"strike_2": SkeletalAnimator.SLICE_D,
	&"combo_1": SkeletalAnimator.CHOP,
	&"combo_2": SkeletalAnimator.SLICE_H,
	&"combo_3": SkeletalAnimator.SLICE_D,
	&"sweep": SkeletalAnimator.SPINNING,
	&"lunge": SkeletalAnimator.STAB,
}

var clip_set := &"melee"
var _owner_enemy: Node
var _last_pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _hits := -1
var _attack_key := ""
var _getup_speed := 1.0

func setup(player: AnimationPlayer, owner_enemy: Node) -> void:
	super.setup(player, owner_enemy)
	_owner_enemy = owner_enemy
	for clip in [WALK_CLIP, BACK_CLIP, STRAFE_L, STRAFE_R]:
		if animation_player.has_animation(clip):
			animation_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if owner_enemy is Node3D and (owner_enemy as Node3D).is_inside_tree():
		_last_pos = (owner_enemy as Node3D).global_position

## Every clip the animator can ask for (the model smoke checks the rig has them all).
static func enemy_clips(for_set: StringName) -> Array[String]:
	var clips: Array[String] = [IDLE, RUN, HIT, DEATH, WALK_CLIP, BACK_CLIP, STRAFE_L, STRAFE_R, STAGGER_CLIP, GETUP_CLIP, AIR]
	if for_set == &"caster":
		clips.append(CASTER_SHOOT[0])
	else:
		for spec in MELEE_ATTACKS.values():
			if not clips.has(spec[0]):
				clips.append(spec[0])
	return clips

## Idle pose, no blend: the enemy is being reused from the pool.
func reset() -> void:
	_attack_key = ""
	_hits = -1
	_vel = Vector3.ZERO
	if _owner_enemy is Node3D and (_owner_enemy as Node3D).is_inside_tree():
		_last_pos = (_owner_enemy as Node3D).global_position
	if animation_player == null:
		return
	current_clip = ""
	_play(IDLE, 0.0, 1.0, true)
	animation_player.seek(0.0, true)

func _physics_process(delta: float) -> void:
	if animation_player == null or _owner_enemy == null or not is_instance_valid(_owner_enemy):
		return
	var info: Dictionary = _owner_enemy.call("presentation_info")
	var phase := String(info.get("phase", "idle"))
	current_state = phase
	_track_motion(delta)
	if phase != "windup" and phase != "active" and phase != "recovery" and phase != "link":
		_attack_key = ""
	match phase:
		"dead":
			_play(DEATH, BLEND_REACT, 1.0)
		"hitstun":
			var hits := int(info.get("hits", 0))
			_play(HIT, BLEND_REACT, HIT_SPEED, hits != _hits)
			_hits = hits
		"stagger":
			_play(STAGGER_CLIP, BLEND_REACT, 1.0)
		"airborne":
			_play(AIR, BLEND_LOCOMOTION, 1.0)
		"getup":
			if current_clip != GETUP_CLIP and animation_player.has_animation(GETUP_CLIP):
				# Fit the whole stand-up into the remaining get-up window, once, on entry.
				_getup_speed = animation_player.get_animation(GETUP_CLIP).length / maxf(float(info.get("getup_left", 1.0)), 0.3)
			_play(GETUP_CLIP, BLEND_REACT, _getup_speed)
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
		_play(IDLE, BLEND_LOCOMOTION, 1.0)
		return
	var basis := (_owner_enemy as Node3D).global_transform.basis
	var forward := -basis.z
	var right := basis.x
	var f := _vel.dot(forward)
	var r := _vel.dot(right)
	if absf(r) > absf(f) * 1.2:
		_play(STRAFE_R if r > 0.0 else STRAFE_L, BLEND_LOCOMOTION, clampf(speed / 3.0, 0.55, 1.4))
	elif f < 0.0:
		_play(BACK_CLIP, BLEND_LOCOMOTION, clampf(speed / WALK_PACE, 0.7, 2.0))
	elif speed < RUN_FROM:
		_play(WALK_CLIP, BLEND_LOCOMOTION, clampf(speed / WALK_PACE, 0.7, 1.7))
	else:
		_play(RUN, BLEND_LOCOMOTION, clampf(speed / RUN_SPEED, 0.8, 1.5))

func _spec_for_tag(tag: String) -> Array:
	if clip_set == &"caster":
		return CASTER_SHOOT
	return MELEE_ATTACKS.get(StringName(tag), SkeletalAnimator.CHOP)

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
			current_clip = clip
			animation_player.play(clip, 0.0) # no blend: the pose is driven by seek() at speed 0
		# The pose follows the windup's own timer, so hitstop and chill freeze and slow it with the logic.
		animation_player.speed_scale = 0.0
		animation_player.seek(clampf(float(info.get("progress", 0.0)), 0.0, 1.0) * strike * length, true)
		return
	var post_key := tag + ":p"
	if _attack_key == post_key:
		return # the clip plays its tail on its own
	_attack_key = post_key
	current_clip = clip
	animation_player.play(clip, 0.0)
	animation_player.seek(strike * length, true)
	animation_player.speed_scale = ((end - strike) * length) / AFTER_STRIKE_SECONDS
