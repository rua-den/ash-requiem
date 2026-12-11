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

## [clip, strike fraction (fastest hand), end fraction (tail not played)].
const SWORD := ["Sword_Attack", 0.45, 0.85]
const JAB := ["Punch_Jab", 0.40, 0.80]
const CROSS := ["Punch_Cross", 0.45, 0.85]
const CAST := ["Spell_Simple_Shoot", 0.55, 0.95]
const LIGHTS_BY_WEAPON := {
	"gauntlets": [JAB, CROSS],
	"twin_blades": [SWORD, JAB, SWORD, CROSS],
	"chain_whip": [SWORD],
}
const S_ACTION_CLIPS := {
	&"light_opener": SWORD, &"light_follow": SWORD, &"light_finish": SWORD,
	&"heavy_neutral": SWORD, &"heavy_finish": SWORD, &"dash_attack": JAB,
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
	animation_player.playback_default_blend_time = BLEND_LOCOMOTION
	if _player != null and _player.has_signal("landed"):
		_player.connect("landed", _on_landed)
	_play(S_IDLE, BLEND_LOCOMOTION, 1.0)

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
	for weapon in LIGHTS_BY_WEAPON:
		if action_id.begins_with(weapon):
			if action_id.contains("heavy") or action_id.contains("dive") or action_id.contains("spin") or action_id.contains("orbit"):
				return SWORD if weapon != "gauntlets" else CAST
			if action_id.contains("counter"):
				return JAB
			var cycle: Array = LIGHTS_BY_WEAPON[weapon]
			return cycle[(maxi(int(digits), 1) - 1) % cycle.size()] if digits != "" else cycle[0]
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
		if _bow_equipped():
			_instance_id = -1
			_play(S_IDLE, BLEND_ATTACK, 1.0)
			return
		_attack(label)
		return
	_instance_id = -1
	match label:
		"dead":
			_play(S_DEATH, BLEND_REACT, 1.0)
		"hitstun":
			_play(S_HIT, BLEND_REACT, 1.0)
		"dodge":
			_play(S_DODGE, 0.05, 1.0)
		"guard":
			_play(S_GUARD, BLEND_LOCOMOTION, 1.0)
		"issen":
			_play(JAB[0], BLEND_ATTACK, 2.0)
		"zip", "air":
			_land_left = 0.0
			var rising := float(_player.call("vertical_velocity")) > 1.0 if _player.has_method("vertical_velocity") else vel.y > 1.0
			_play(S_AIR_RISE if label == "air" and rising else S_AIR, BLEND_LOCOMOTION, 1.0)
		_:
			if _land_left > 0.0 and speed < WALK_BELOW:
				_play(S_LAND, BLEND_REACT, 1.0)
			elif speed > 0.1:
				# Jog_Fwd covers ~4 m/s, Walk ~1.5 m/s at clip speed 1.
				_play(S_WALK if speed < WALK_BELOW else S_RUN, BLEND_LOCOMOTION, clampf(speed / (1.5 if speed < WALK_BELOW else 4.0), 0.7, 1.5))
			else:
				_play(S_IDLE, BLEND_LOCOMOTION, 1.0)
