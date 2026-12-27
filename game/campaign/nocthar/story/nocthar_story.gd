extends RefCounted
## VII. Nocthar's letters show that people tried; they do not identify who knew or refused.
## Pure presentation: no hit, target selection, case interaction or entitlement happens in here.

const BEATS := {
	&"lamp": [
		{"speaker": "KANE", "text": "One lamp. Three shadows."},
		{"speaker": "KAGARI", "text": "And none of them fall away from the light."},
	],
	&"heel": [
		{"speaker": "KAGARI", "text": "There. His heel pushed the dust aside."},
	],
	&"balcony": [
		{"speaker": "KANE", "text": "A date for a truce. Folded small enough for a cuff."},
	],
	&"docket": [
		{"speaker": "KANE", "text": "Two roads. They end at the same place."},
		{"speaker": "KAGARI", "text": "If one road closed, the courier had another."},
	],
	&"docket_with_note": [
		{"speaker": "KANE", "text": "The note named a truce date. Two roads are marked here."},
		{"speaker": "KAGARI", "text": "They meet in the same place."},
	],
	&"columns": [
		{"speaker": "NOCTHAR", "text": "You keep watching the knives."},
		{"speaker": "KANE", "text": "I'd rather see who's carrying them."},
	],
	&"false_body": [
		{"speaker": "KANE", "text": "No print where he stood."},
	],
	&"true_body": [
		{"speaker": "NOCTHAR", "text": "So you do look down."},
	],
	&"case": [
		{"speaker": "KAGARI", "text": "They asked for a truce. More than once."},
		{"speaker": "KANE", "text": "Which letter got through?"},
		{"speaker": "NOCTHAR", "text": "Look at the wax."},
	],
	# Same three lines and beat duration as the ordinary case. An optional detail gains
	# meaning here without rewarding a detour or changing the required petition evidence.
	&"case_with_note": [
		{"speaker": "KAGARI", "text": "The cuff-note wasn't the only truce petition."},
		{"speaker": "KANE", "text": "Which letter got through?"},
		{"speaker": "NOCTHAR", "text": "Look at the wax."},
	],
	&"ending": [
		{"speaker": "KAGARI", "text": "Not one seal on these letters is broken."},
		{"speaker": "KANE", "text": "Someone waited for an answer to each one."},
	],
	&"rift_hook": [
		{"speaker": "KANE", "text": "You've gone quiet, Tur."},
		{"speaker": "TUR", "text": "I know what's below us."},
	],
}

static func lines(beat: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(BEATS.get(beat, []).duplicate(true))
	return result
