class_name SuperheroAnimator
extends SkeletalAnimator
## Combat-state to clip mapping for the Quaternius Superhero body, which plays the CC0 Universal Animation Library
## (UAL1 Standard) clips. Same contract as SkeletalAnimator (read-only on combat state, writes only the
## AnimationPlayer, attack clips re-timed so the strike frame lands mid active window) with the UAL clip names.
## SuperheroCharacterModel loads the clips into the AnimationPlayer with the "_Loop" suffix stripped.
##
## The library has one sword swing, two punches, a roll, a spell cast and no block or heavy two-handed clips, so
## several actions share a clip; see CLIP_NOTES in docs/CHARACTER_MODEL_OPTIONS.md.

const S_IDLE := "Idle"
const S_WALK := "Walk"
const S_RUN := "Jog_Fwd"
const S_GUARD := "Sword_Idle"
const S_HIT := "Hit_Chest"
const S_DEATH := "Death01"
const S_DODGE := "Roll"
const S_AIR_RISE := "Jump_Start"
const S_AIR := "Jump"
const S_LAND := "Jump_Land"
const S_LOOPED: Array[String] = ["Idle", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint", "Sword_Idle", "Jump", "Crouch_Idle", "Crouch_Fwd", "Spell_Simple_Idle"]

## STRIKE TABLE: [clip, strike fraction, end fraction (tail not played)]. The strike fraction is MEASURED, not estimated:
## tests/tools/diagnostics/measure_strike_frames.gd samples the skeleton at 120 Hz straight from the clip tracks and takes
## the fastest point of the swing (weapon tip 1 m along the grip for the blade, leading fist for punches, whole-pose speed
## for the cast), smoothed over 5 samples. anim_polish_smoke.gd re-measures every row and fails if one drifts.
##   clip                 length   peak (m/s)          measured   was (estimate)   motion span (>25% of peak)
##   Sword_Attack         1.533 s  tip 86 @ 0.392 s    0.255      0.45             0.22 .. 0.58 (tail settles to 0.78)
##   Punch_Jab            0.867 s  hand_l 10.5 @ .158  0.183      0.40             0.14 .. 0.23 (hand_r tail to 0.61)
##   Punch_Cross          1.000 s  hand_r 8.6 @ .192   0.192      0.45             0.16 .. 0.26
##   Spell_Simple_Shoot   0.500 s  pose 0.5 @ 0.025    0.12       0.55             whole clip moves <1.5 m/s: a held stance
## The cast clip barely moves (a stance pose reached in the first 12 percent), so its strike fraction only fixes how fast
## the stance is struck; the end fraction keeps the settle.
const SWORD := ["Sword_Attack", 0.255, 0.85]
const JAB := ["Punch_Jab", 0.183, 0.80]
const CROSS := ["Punch_Cross", 0.192, 0.85]
const CAST := ["Spell_Simple_Shoot", 0.12, 0.95]
## Clip kinds a WeaponDef names in body_light_clips / body_heavy_clip / body_counter_clip.
const CLIP_KINDS := {&"sword": SWORD, &"jab": JAB, &"cross": CROSS, &"cast": CAST}
const S_ACTION_CLIPS := {
	&"light_opener": SWORD, &"light_follow": SWORD, &"light_finish": SWORD,
	&"heavy_neutral": SWORD, &"heavy_finish": SWORD, &"dash_attack": SWORD,
	&"launcher": SWORD, &"slam": CAST, &"air_light_1": SWORD, &"air_light_2": SWORD,
	&"air_light_3": SWORD, &"air_finisher": SWORD,
}

func setup(player: AnimationPlayer, owner_player: Node) -> void:
	animation_player = player
	_player = owner_player
	_motor = owner_player.get("motor") as Node if owner_player != null else null
	process_physics_priority = 1002
	for clip in S_LOOPED:
		if animation_player.has_animation(clip):
			animation_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_attach_pose_layer()
	if _player != null and _player.has_signal("landed"):
		_player.connect("landed", _on_landed)
	_play(S_IDLE, K_IDLE, 1.0)

## Every UAL clip this animator can ask for.
static func superhero_clips() -> Array[String]:
	var clips: Array[String] = [S_IDLE, S_WALK, S_RUN, S_GUARD, S_HIT, S_DEATH, S_DODGE, S_AIR_RISE, S_AIR, S_LAND]
	var specs: Array = [SWORD, JAB, CROSS, CAST]
	for spec in specs:
		if not clips.has(spec[0]):
			clips.append(spec[0])
	return clips

## Clip spec for any action id (every weapon's sets).
static func superhero_spec(action_id: String) -> Array:
	var key := StringName(action_id)
	if S_ACTION_CLIPS.has(key):
		return S_ACTION_CLIPS[key]
	var digits := ""
	for i in range(action_id.length() - 1, -1, -1):
		if action_id[i] < "0" or action_id[i] > "9":
			break
		digits = action_id[i] + digits
	for id in WeaponRegistry.owned_ids():
		var def := WeaponRegistry.get_def(id)
		if def == null or def.body_light_clips.is_empty() or not action_id.begins_with(String(id)):
			continue
		if action_id.contains("heavy") or action_id.contains("dive") or action_id.contains("spin") or action_id.contains("orbit"):
			return CLIP_KINDS[def.body_heavy_clip]
		if action_id.contains("counter"):
			return CLIP_KINDS[def.body_counter_clip]
		var cycle := def.body_light_clips
		return CLIP_KINDS[cycle[(maxi(int(digits), 1) - 1) % cycle.size()] if digits != "" else cycle[0]]
	return SWORD

func _spec_for(action_id: String) -> Array:
	return superhero_spec(action_id)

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
	if label.begins_with("attack:") or label == "slam":
		if _rig_drives_attack():
			_instance_id = -1
			_play(S_IDLE, K_IDLE, 1.0)
			return
		_attack(label)
		return
	_instance_id = -1
	_step_layers(label, speed)
	match label:
		"dead":
			_play(S_DEATH, K_DEAD, _death_speed(S_DEATH))
		"hitstun":
			_play(S_HIT, K_HIT, 1.0)
		"dodge":
			_play(S_DODGE, K_DODGE, 1.0)
		"guard":
			_play(S_GUARD, K_GUARD, 1.0)
		"issen":
			_play(JAB[0], K_ATTACK, 2.0)
		"zip", "air":
			_land_left = 0.0
			var rising := float(_player.call("vertical_velocity")) > 1.0 if _player.has_method("vertical_velocity") else vel.y > 1.0
			_play(S_AIR_RISE if label == "air" and rising else S_AIR, K_AIR, 1.0)
		_:
			if _land_left > 0.0 and speed < WALK_BELOW:
				_play(S_LAND, K_LAND, 1.0)
			elif speed > 0.1:
				var walking := speed < WALK_BELOW
				var clip := S_WALK if walking else S_RUN
				_play(clip, K_MOVE, AshAnimTuning.pace_scale(clip, speed, 1.2 if walking else 6.0, _model_scale()))
			else:
				_play(S_IDLE, K_IDLE, 1.0)
