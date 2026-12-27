extends RefCounted
## Presentation only. The route decides when a real interaction, broken plate or surrender has happened.
## Reaching a line, including the end of a skipped scene, must never advance a save or a fight.

const BEATS := {
	&"entry": [
		{"speaker": "KAGARI", "text": "At the well, I kept looking at his plate."},
		{"speaker": "KANE", "text": "His number?"},
		{"speaker": "KAGARI", "text": "No. The nick in the edge."},
	],
	&"witness": [
		{"speaker": "KANE", "text": "They kept the pieces that failed."},
		{"speaker": "KAGARI", "text": "So the next batch would fit."},
	],
	&"anvil": [
		{"speaker": "KAGARI", "text": "Two teeth on this clamp. One is short."},
		{"speaker": "KANE", "text": "The clamps at the Cradle bit our plates like that."},
	],
	&"first_plate": [
		{"speaker": "BRAGOR", "text": "That's my work. I filed that tooth short."},
	],
	&"last_plate": [
		{"speaker": "KANE", "text": "The same short notch. On the spine of my blade."},
	],
	&"yield": [
		{"speaker": "BRAGOR", "text": "I made the clasp."},
		{"speaker": "KANE", "text": "Could we open it from the inside?"},
		{"speaker": "BRAGOR", "text": "No."},
	],
	&"ending": [
		{"speaker": "KAGARI", "text": "Did you ever try it on?"},
		{"speaker": "BRAGOR", "text": "Once. I had to call someone back."},
	],
	&"nerissa_hook": [
		{"speaker": "KANE", "text": "That arch fell at Veyr."},
		{"speaker": "KAGARI", "text": "Not in the reflection."},
	],
}

static func lines(beat: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row: Dictionary in BEATS.get(beat, []):
		result.append(row.duplicate())
	return result
