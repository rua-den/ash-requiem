extends RefCounted
## VI: the cart carries the next day's food, not a chest for Kane. No line operates the cart or grants the seed seal.

const BEATS := {
	&"cart": [
		{"speaker": "KANE", "text": "Leave the cart. I can get you out."},
		{"speaker": "CARTER", "text": "And what do we eat tomorrow?"},
	],
	&"wrong_root": [
		{"speaker": "CARTER", "text": "That's the cart rope. The root's underneath."},
	],
	&"cart_free": [
		{"speaker": "CARTER", "text": "The little one put down his bowl to push."},
	],
	&"road_repaired": [
		{"speaker": "KAGARI", "text": "Another wagon will be able to take this way home."},
	],
	&"ration_station": [
		{"speaker": "KANE", "text": "A torn strap, an empty bowl. One sack left."},
		{"speaker": "KAGARI", "text": "Leave it. The next wagon can bring food by this road."},
	],
	&"grove": [
		{"speaker": "KAGARI", "text": "Follow the pulse. It runs from the wagon to his ribs."},
	],
	&"far_knot": [
		{"speaker": "KAGARI", "text": "Show me the far knot. You keep the wheel clear."},
	],
	&"shell": [
		{"speaker": "KANE", "text": "I can hear the wheels again."},
		{"speaker": "KAGARI", "text": "They never stopped pushing."},
	],
	&"yield": [
		{"speaker": "KANE", "text": "There's a seed in the empty shell."},
	],
	&"ending": [
		{"speaker": "CHILD", "text": "Mine has a chip. Just there."},
		{"speaker": "CARTER", "text": "Then it's yours."},
	],
	&"tunnel_hook": [
		{"speaker": "CARTER", "text": "The tunnel by the split trunk. That way."},
		{"speaker": "KAGARI", "text": "Is there a light?"},
		{"speaker": "CARTER", "text": "Take yours. I lost mine in there."},
	],
}

static func lines(beat: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row: Dictionary in BEATS.get(beat, []):
		result.append(row.duplicate())
	return result
