extends RefCounted
## Part I. The route, not these subtitles, owns the last strike, the order and the Cradle release.
## At the steps there are only two people, two apples, and time to sit. There is deliberately no line.

const APPLE_HOLD_SECONDS := 4.0
const ORDER_ACTION_LABEL := "Order the withdrawal"
enum Road { UNKNOWN, WASHOUT, REPAIRED }
const BEATS := {
	&"grooves": [
		{"speaker": "KAGARI", "text": "That's all eight. There's no one between us now."},
	],
	&"shield": [
		{"speaker": "MALACHAR", "text": "Can you see the windows behind me?"},
		{"speaker": "KANE", "text": "They're lit."},
		{"speaker": "MALACHAR", "text": "Keep them that way."},
	],
	&"stone": [
		{"speaker": "KAGARI", "text": "His sword hand changed. His other hand hasn't moved."},
	],
	&"ward": [
		{"speaker": "KAGARI", "text": "Only this patch, Kane. I can't hold the roof."},
	],
	&"crown": [
		{"speaker": "MALACHAR", "text": "My left arm hasn't been down in years."},
		{"speaker": "KANE", "text": "You can lower it now."},
	],
	&"await_order": [
		{"speaker": "SOLDIER", "text": "Your orders?"},
	],
	&"withdrawal": [
		{"speaker": "KANE", "text": "Withdraw. Bring all the wounded home."},
	],
	&"cradle": [
		{"speaker": "SOLDIER", "text": "It opens from this side."},
	],
	&"farewell": [
		{"speaker": "TUR", "text": "Now try living."},
	],
}

static func lines(beat: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(BEATS.get(beat, []).duplicate(true))
	return result

static func order_report(road: Road) -> String:
	match road:
		Road.REPAIRED: return "The road you mended still holds. We can carry them."
		Road.WASHOUT: return "We can carry them round the washout."
		_: return BEATS[&"await_order"][0].text
