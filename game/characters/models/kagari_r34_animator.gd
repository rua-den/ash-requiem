class_name KagariR34Animator
extends SuperheroAnimator
## Plays the R34 Motion Studio clips already embedded in Kagari's production skin.
## Source: ASH Asset Lab b0c1383, docs/KAGARI_R34_MOTION.md and motion.json (30 fps).
## Entries are [clip, authored contact fraction, end fraction, first-active contact opt-in]. The inherited
## presenter aligns only the animation to the live action; gameplay data is untouched.

const STRIKES := {
	&"gauntlets_light_1": ["KGR_Punch_Lead_V1", 8.0 / 23.0, 1.0, true],
	&"gauntlets_light_2": ["KGR_Punch_Rear_V1", 11.0 / 28.0, 1.0, true],
	&"gauntlets_light_3": ["KGR_Kick_Front_V1", 16.0 / 35.0, 1.0, true],
}
## R34 Motion v1.0 extension: first high contact, not the later recoil.
const VESPER_RISE := ["KGR_Slash_Rising_V1", 15.0 / 34.0, 1.0, true]
## Second descending diagonal in Lab's two-hands-on-one-sword take. The
## upward return after frame 36 is a different beat, not a downward finisher.
const VESPER_CHAIN_SOURCE := "KGR_Slash_TwoHand_Chain_V1"
const VESPER_CHAIN_FPS := 30.0
const VESPER_DOWN_START := 19
const VESPER_DOWN_CONTACT := 27
const VESPER_DOWN_STOP := 36
const VESPER_DOWN_CLIP := "KGR_Vesper_Downward_Finish_Lab"
const VESPER_FINISH := [VESPER_DOWN_CLIP, float(VESPER_DOWN_CONTACT - VESPER_DOWN_START) / (VESPER_DOWN_STOP - VESPER_DOWN_START), 1.0, true]
const VESPER_LIGHT := {
	&"light_opener": ["KGR_Slash_Diag_LR_V1", 14.0 / 30.0, 1.0, true],
	&"light_follow": ["KGR_Slash_Diag_RL_V1", 13.0 / 31.0, 1.0, true],
	&"light_finish": VESPER_FINISH,
}

const MOON_RISE := ["KGR_Kick_Rising_V1", 15.0 / 35.0, 1.0, true]

func setup(player: AnimationPlayer, owner_player: Node) -> void:
	super.setup(player, owner_player)
	if player.has_animation(VESPER_CHAIN_SOURCE):
		var clip := _slice_vesper_downstroke(player.get_animation(VESPER_CHAIN_SOURCE))
		player.get_animation_library(&"").add_animation(VESPER_DOWN_CLIP, clip)

## Copy the authored keys in the selected window (bone tracks and cloth morphs).
## Evaluate only the two trim boundaries, never approximate the sword arc
## with a generic swing or attach the whole three-beat demo to one hit window.
static func _slice_vesper_downstroke(source: Animation) -> Animation:
	var clip := Animation.new()
	var from := VESPER_DOWN_START / VESPER_CHAIN_FPS
	var to := VESPER_DOWN_STOP / VESPER_CHAIN_FPS
	clip.length = to - from
	clip.step = source.step
	for t in source.get_track_count():
		var kind := source.track_get_type(t)
		if kind not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D, Animation.TYPE_BLEND_SHAPE] or source.track_get_key_count(t) == 0:
			continue
		var out := clip.add_track(kind)
		clip.track_set_path(out, source.track_get_path(t))
		clip.track_set_interpolation_type(out, source.track_get_interpolation_type(t))
		for k in source.track_get_key_count(t):
			var time := source.track_get_key_time(t, k)
			if time > from + 0.00001 and time < to - 0.00001:
				clip.track_insert_key(out, time - from, source.track_get_key_value(t, k), source.track_get_key_transition(t, k))
		for time: float in [from, to]:
			var sample: Variant = null
			match kind:
				Animation.TYPE_POSITION_3D:
					sample = source.position_track_interpolate(t, time)
				Animation.TYPE_ROTATION_3D:
					sample = source.rotation_track_interpolate(t, time)
				Animation.TYPE_SCALE_3D:
					sample = source.scale_track_interpolate(t, time)
				Animation.TYPE_BLEND_SHAPE:
					sample = source.blend_shape_track_interpolate(t, time)
			clip.track_insert_key(out, time - from, sample)
	return clip

func _spec_for(action_id: String) -> Array:
	var key := StringName(action_id)
	var spec: Array = STRIKES.get(key, VESPER_LIGHT.get(key, []))
	if key == &"launcher":
		match _launcher_style("attack:launcher"):
			&"rising_cut":
				spec = VESPER_RISE
			&"high_kick":
				spec = MOON_RISE
	if not spec.is_empty() and animation_player.has_animation(spec[0]):
		return spec
	return super._spec_for(action_id)

func _try_launcher(label: String, idle_clip: String) -> bool:
	# The stock pose layer also animates the third light as a kick. Don't apply
	# either procedural kick over the same leg when the authored clip is available.
	var moon_kick := (label == "attack:launcher" and _launcher_style(label) == &"high_kick" \
		and animation_player.has_animation(MOON_RISE[0])) or (label == "attack:gauntlets_light_3" \
		and animation_player.has_animation(STRIKES[&"gauntlets_light_3"][0]))
	if moon_kick:
		if _launcher_override:
			super._try_launcher("idle", idle_clip)
		if pose_layer != null:
			pose_layer.leg_target = 0.0
		_attack(label)
		return true
	return super._try_launcher(label, idle_clip)

## The Studio return ends across the body. Build the next chamber without a
## hard hand jump, and finish the blend before first active on either move.
const FINISH_FROM_LAB_RETURN_SECONDS := 0.11
const FOCUS_FROM_LAB_RETURN_SECONDS := 0.16

func _attack_entry_blend(from_clip: String, action_id: String) -> float:
	if from_clip == VESPER_LIGHT[&"light_follow"][0]:
		if action_id == "light_finish":
			return FINISH_FROM_LAB_RETURN_SECONDS
		if action_id == "katana_heavy_focus":
			return FOCUS_FROM_LAB_RETURN_SECONDS
	return super._attack_entry_blend(from_clip, action_id)
