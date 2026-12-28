extends RefCounted
## VIII. The soldier under the falling hand is not Azrakar. Presentation never hands out the eighth seal.

const BEATS := {
	&"pillars": [
		{"speaker": "KAGARI", "text": "The dust is falling upwards."},
		{"speaker": "KANE", "text": "The prints on the floor haven't moved."},
	],
	&"paired_hands": [
		{"speaker": "KAGARI", "text": "Two hands at a time. See the dust between them?"},
	],
	&"slab": [
		{"speaker": "KANE", "text": "That split in the rim. We carried those at Veyr."},
		{"speaker": "KAGARI", "text": "Your horns weren't broken then, Tur."},
	],
	&"tur_truth": [
		{"speaker": "KANE", "text": "Whose order was that?"},
		{"speaker": "TUR", "text": "Mine."},
	],
	&"yield": [
		{"speaker": "KAGARI", "text": "He's let go of his weapon."},
		{"speaker": "KANE", "text": "There's still someone under his hand."},
	],
	&"missed": [
		{"speaker": "KAGARI", "text": "You're clear. He isn't."},
	],
	&"cover": [
		{"speaker": "KANE", "text": "Come out under my arm."},
		{"speaker": "KAGARI", "text": "I'll cover your back."},
	],
	&"eighth": [
		{"speaker": "SOLDIER", "text": "You had a way out."},
		{"speaker": "KANE", "text": "You didn't."},
	],
	&"sockets": [
		{"speaker": "KANE", "text": "Eight grooves. What goes in the middle?"},
		{"speaker": "TUR", "text": "Not another seal."},
	],
}

static func lines(beat: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(BEATS.get(beat, []).duplicate(true))
	return result
