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
const VESPER_LIGHT := {
	&"light_opener": ["KGR_Slash_Diag_LR_V1", 14.0 / 30.0, 1.0, true],
	&"light_follow": ["KGR_Slash_Diag_RL_V1", 13.0 / 31.0, 1.0, true],
}

const MOON_RISE := ["KGR_Kick_Rising_V1", 15.0 / 35.0, 1.0, true]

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

## The Studio's return slash ends high and across the body. The old Focus
## chamber begins on the other side; blend that one splice before contact.
const FOCUS_FROM_LAB_RETURN_SECONDS := 0.13

func _attack_entry_blend(from_clip: String, action_id: String) -> float:
	if from_clip == VESPER_LIGHT[&"light_follow"][0] and action_id == "katana_heavy_focus":
		return FOCUS_FROM_LAB_RETURN_SECONDS
	return super._attack_entry_blend(from_clip, action_id)
