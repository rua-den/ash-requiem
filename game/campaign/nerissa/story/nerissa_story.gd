extends RefCounted
## Nerissa speaks to the person Kane was at Veyr; Kagari speaks to the one who can still move.
## Presentation only. The route owns the physical crossing, the actual boss and the Seal V transaction.

const BEATS := {
	&"shore": [
		{"speaker": "KAGARI", "text": "I know the sword in your hand. What about the one below?"},
		{"speaker": "KANE", "text": "My old army sword. It broke at Veyr."},
		{"speaker": "KAGARI", "text": "It still has its point down there."},
	],
	&"tower": [
		{"speaker": "NERISSA", "text": "Stay. Nobody has fallen yet."},
		{"speaker": "KANE", "text": "I know what comes next."},
	],
	&"survivor": [
		{"speaker": "A REMEMBERED VOICE", "text": "We carved our heights into the stone beside that window."},
		{"speaker": "KANE", "text": "The little marks are still there."},
	],
	&"wrong_step": [
		{"speaker": "NERISSA", "text": "There you are. Back in line."},
	],
	&"true_step": [
		{"speaker": "KAGARI", "text": "Here, Kane. This hand."},
	],
	&"boss_open": [
		{"speaker": "NERISSA", "text": "You could see them again."},
		{"speaker": "KANE", "text": "They never stood in this water."},
	],
	&"yield": [
		{"speaker": "NERISSA", "text": "There was a house below that tower."},
		{"speaker": "KANE", "text": "Yours?"},
		{"speaker": "NERISSA", "text": "The sill came up to here."},
	],
	&"ending": [
		{"speaker": "KAGARI", "text": "You can let go. You're on dry ground."},
		{"speaker": "KANE", "text": "Put your other hand on my shoulder."},
	],
	&"root_hook": [
		{"speaker": "KAGARI", "text": "That water's running uphill."},
		{"speaker": "KANE", "text": "Look at the roots."},
	],
}

static func lines(beat: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for line: Dictionary in BEATS.get(beat, []):
		result.append(line.duplicate())
	return result
