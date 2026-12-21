class_name SuperheroAnimator
extends SkeletalAnimator
## Combat-state to clip mapping for the Quaternius Superhero body, which plays the CC0 Universal Animation Library
## (UAL1 Standard) clips. Same contract as SkeletalAnimator (read-only on combat state, writes only the
## AnimationPlayer, attack clips re-timed so the strike frame lands mid active window) with the UAL clip names.
## SuperheroCharacterModel loads the clips into the AnimationPlayer with the "_Loop" suffix stripped.
##
## The library has one sword swing. Retimed sections of that swing form the return cut and the held finishing cut.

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
const SWORD_STRIKE := 0.255
const SWORD := ["Sword_Attack", SWORD_STRIKE, 0.85]
const OPENING_CUT := ["Sword_Attack", SWORD_STRIKE, 0.52]
const RETURN_CUT := ["Sword_Return_Cut", 0.48, 0.94]
const FINISHING_CUT := ["Sword_Finishing_Cut", 0.48, 1.0]
## Output fraction -> source fraction. Both variants traverse the source strike frame. The return cut goes
## from the opener's follow-through back to a high chamber. The finisher brings the blade down and holds it low.
const RETURN_ARC: Array[Vector2] = [
	Vector2(0.0, OPENING_CUT[2]), Vector2(RETURN_CUT[1], SWORD_STRIKE), Vector2(RETURN_CUT[2], 0.18),
	Vector2(1.0, 0.18),
]
const FINISHING_ARC: Array[Vector2] = [
	Vector2(0.0, 0.18), Vector2(FINISHING_CUT[1], SWORD_STRIKE), Vector2(0.74, 0.38), Vector2(1.0, 0.38),
]
const ARC_SAMPLES := 12
const JAB := ["Punch_Jab", 0.183, 0.80]
const CROSS := ["Punch_Cross", 0.192, 0.85]
const CAST := ["Spell_Simple_Shoot", 0.12, 0.95]
## Clip kinds a WeaponDef names in body_light_clips / body_heavy_clip / body_counter_clip.
const CLIP_KINDS := {
	&"sword": SWORD, &"return_cut": RETURN_CUT, &"finishing_cut": FINISHING_CUT,
	&"jab": JAB, &"cross": CROSS, &"cast": CAST,
}
const S_ACTION_CLIPS := {
	&"light_opener": OPENING_CUT, &"light_follow": RETURN_CUT, &"light_finish": FINISHING_CUT,
	&"heavy_neutral": SWORD, &"heavy_finish": SWORD, &"dash_attack": SWORD,
	&"katana_heavy_focus": FINISHING_CUT,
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
	_install_sword_chain()
	_attach_pose_layer()
	if _player != null and _player.has_signal("landed"):
		_player.connect("landed", _on_landed)
	_play(S_IDLE, K_IDLE, 1.0)

func _install_sword_chain() -> void:
	var source := animation_player.get_animation(SWORD[0])
	var library := animation_player.get_animation_library(&"")
	library.add_animation(RETURN_CUT[0], _sample_sword_arc(source, RETURN_ARC))
	library.add_animation(FINISHING_CUT[0], _sample_sword_arc(source, FINISHING_ARC))

static func _sample_sword_arc(source: Animation, arc: Array[Vector2]) -> Animation:
	var clip := Animation.new()
	clip.length = source.length
	for track in source.get_track_count():
		var type := source.track_get_type(track)
		if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_SCALE_3D:
			continue
		var new_track := clip.add_track(type)
		clip.track_set_path(new_track, source.track_get_path(track))
		for segment in arc.size() - 1:
			var start: Vector2 = arc[segment]
			var end: Vector2 = arc[segment + 1]
			var samples := ARC_SAMPLES + (1 if segment == arc.size() - 2 else 0)
			for sample in samples:
				var frame := start.lerp(end, float(sample) / ARC_SAMPLES) * source.length
				match type:
					Animation.TYPE_POSITION_3D:
						clip.position_track_insert_key(new_track, frame.x, source.position_track_interpolate(track, frame.y))
					Animation.TYPE_ROTATION_3D:
						clip.rotation_track_insert_key(new_track, frame.x, source.rotation_track_interpolate(track, frame.y))
					Animation.TYPE_SCALE_3D:
						clip.scale_track_insert_key(new_track, frame.x, source.scale_track_interpolate(track, frame.y))
	return clip

## Every clip this animator can ask for.
static func superhero_clips() -> Array[String]:
	var clips: Array[String] = [S_IDLE, S_WALK, S_RUN, S_GUARD, S_HIT, S_DEATH, S_DODGE, S_AIR_RISE, S_AIR, S_LAND]
	var specs: Array = CLIP_KINDS.values()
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

func _leg_clips() -> Array[String]:
	return [S_WALK, S_RUN]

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
	if _try_launcher(label, S_IDLE):
		return
	_drive_legs(label, vel)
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
