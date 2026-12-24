extends RefCounted
## The chapter's spoken lines (PLAN section 6), as [speaker, text] in the order they are said. Words read off a
## thing have no speaker's voice; they carry the thing's name.

const LINES: Dictionary[String, Array] = {
	"opening": [["KAGARI", "You can still move in my time. So move."]],
	"first_fall": [["KANE", "I cut him down."], ["KAGARI", "Someone is holding him up."]],
	"stair": [
		["KAGARI", "When the water fell, the arch fell too."], ["KANE", "I know."],
		["KAGARI", "You did not ask me before you broke it."], ["KANE", "No."],
		["KAGARI", "The dead go down to Morthis. So do I."], ["KANE", "I need his seal."],
		["KAGARI", "Then we share a road. Nothing more."],
	],
	"tombs": [["KANE", "They are in the way."], ["KAGARI", "So was I."]],
	"first_cut": [["KAGARI", "There. He was tired."]],
	"holder": [["KAGARI", "That one is holding the others."]],
	"two_near": [["KAGARI", "They are holding each other up."]],
	"two_cut": [["KAGARI", "They fell the same way. Together."]],
	"two_passed": [["KAGARI", "You looked, at least."]],
	"zone": [["KAGARI", "Show me where. I will hold them."]],
	"hearts": [
		["KAGARI", "There are two heartbeats in you."], ["KANE", "One was given to me."],
		["KAGARI", "And mine?"], ["KANE", "Part of the same gift."],
	],
	"plate_688": [["PLATE", "K-ANE-0688. The strap was cut, not broken."]],
	"plate_702": [
		["PLATE", "K-ANE-0702. Someone polished it."], ["KAGARI", "The same letters as your name."],
		["KANE", "They are the batch. I kept them."],
	],
	"small_bell": [["BELL", "One stroke for each body. It is worn smooth."]],
	"no_plate": [["KAGARI", "What is written on your plate?"], ["KANE", "K-ANE-0731. I kept the letters."]],
	"bell_court": [
		["MORTHIS", "Softly. Some of them have only just stood up."], ["KANE", "That plate. K-ANE-0730."],
		["KANE", "He stood on my left."],
	],
	"phase_one": [["MORTHIS", "You cut them down. Who comes back for them?"]],
	"those_two": [["KAGARI", "Those two again."]],
	"phase_two": [["MORTHIS", "Girl from the garden. You held two."], ["MORTHIS", "I hold everyone they left behind."]],
	"not_him": [["KANE", "Not him. Cut the string."]],
	"knot_asked": [
		["MORTHIS", "Your two came to me. Ask, and they will stand."], ["KAGARI", "Would they know me?"],
		["MORTHIS", "No. They would only stand."],
	],
	"knot_marked": [["KAGARI", "Mine are on that string."]],
	"knot_let_go": [["KAGARI", "Then let them fall."]],
}
