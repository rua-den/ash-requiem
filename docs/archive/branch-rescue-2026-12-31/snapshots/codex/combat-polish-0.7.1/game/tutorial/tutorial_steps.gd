class_name AshTutorialSteps
extends RefCounted
## The ordered steps of the guided tutorial. Data only: edit text and order here.
## Written for a player who has never played the game or the genre: every term is explained the first time it
## appears, one idea per step, and each step says what the player should SEE when it works.
##
## Never write a key name in any text. Use {action} tokens (for example {attack}); they are replaced at draw time
## with the player's CURRENT keyboard key and gamepad button read from the InputMap, so rebinding is respected.
##
## Step fields
##   id, title
##   text      what to do now: one or two short sentences
##   note      plain-words explanation of the new term or idea (optional)
##   see       shown when the step is done: what the player should have seen happen
##   keys      what to press, drawn as key caps: action names plus connectors "then", "or", "x3".
##             "move" draws the four move keys / the left stick
##   setup     targets: none | dummy | dummy_kill | two_dummies | attacker | two_attackers | elite
##   done      completion rule, see AshTutorialDirector.report():
##             moved {meters} | zoom | hit {match, count, window} | aerial {kind} | damaged {outcomes}
##             issen {kinds} | issen_chain | absorbed | lock | lock_switch | weapon_switched | broken
##   fail      calm failure path: damaged outcome -> message, or [message, delay_ticks]. The step is reset
##             automatically (targets respawn) and the message explains what went wrong
##   hint      shown after about 8 s without progress
##   prompt2   replaces `text` once the dummy has been killed (absorb step)
##   optional  true: can be skipped without missing a core mechanic
##   clear_centre  true: the instruction panel sits at the right edge so the target's head and telegraph cue stay visible
##   needs     "two_weapons": the step is skipped automatically when the loadout has one weapon

const STEPS: Array[Dictionary] = [
	{
		"id": "move", "title": "WALK",
		"text": "Let us start with walking. Use these buttons to move your fighter around the arena.",
		"see": "Your fighter walks where you point. The camera stays put.",
		"keys": ["move"], "setup": "none", "done": {"on": "moved", "meters": 4.0},
		"hint": "Hold {move} to walk. Keep holding until the counter reaches the end.",
	},
	{
		"id": "zoom", "title": "ZOOM THE CAMERA",
		"text": "You can zoom the camera in or out, whichever feels better. Try both.",
		"see": "The view got closer or further away. You can do this at any time.",
		"keys": ["camera_zoom_in", "or", "camera_zoom_out"], "setup": "none", "done": {"on": "zoom"}, "optional": true,
		"hint": "Press {camera_zoom_in} or {camera_zoom_out}. Not needed? Skip this step.",
	},
	{
		"id": "light", "title": "LIGHT ATTACK",
		"text": "A practice dummy stands in front of you. It never hits back. Walk up to it and hit it three times in a row.",
		"note": "A light attack is quick and fairly weak. Three taps in a row form a chain.",
		"see": "Sparks and a number flew off the dummy each time you hit. The letter at the top left is your style rank: it climbs while you keep fighting.",
		"keys": ["attack", "x3"], "setup": "dummy", "done": {"on": "hit", "match": "light", "count": 3, "window": 150},
		"fail_window": "Too slow, the chain started over. Tap a little faster.",
		"hint": "Walk up to the dummy, then tap {attack} three times quickly.",
	},
	{
		"id": "heavy", "title": "HEAVY ATTACK",
		"text": "Now a heavy attack. Hit the dummy once with it.",
		"note": "It is slower than a light attack but hits much harder.",
		"see": "A bigger burst and a bigger number: heavy hits do more damage.",
		"keys": ["heavy_attack"], "setup": "dummy", "done": {"on": "hit", "match": "heavy", "count": 1, "window": 60},
		"hint": "Get close to the dummy and press {heavy_attack}.",
	},
	{
		"id": "dash", "title": "DASH ATTACK",
		"text": "Roll toward the dummy, then attack right away.",
		"note": "A dodge is a quick roll. For a moment you cannot be hurt while rolling.",
		"see": "You rolled and struck in one smooth move. That is a dash attack.",
		"keys": ["dodge", "then", "attack"], "setup": "dummy",
		"done": {"on": "hit", "match": "dash", "count": 1, "window": 60},
		"hint": "Press {dodge}, then press {attack} while you are still rolling or right after.",
	},
	{
		"id": "jump", "title": "JUMP",
		"text": "Jump. You will need it for the next steps.",
		"see": "Your fighter left the ground and landed again.",
		"keys": ["jump"], "setup": "none", "done": {"on": "aerial", "kind": "jump"},
		"hint": "Press {jump}.",
	},
	{
		"id": "launcher", "title": "LAUNCHER",
		"text": "Stand next to the dummy and knock it into the air. Then press the same button again to jump up after it.",
		"note": "A launcher is an upward strike that lifts an enemy off the ground.",
		"see": "The dummy flew up and you followed it. Both of you are in the air.",
		"keys": ["launcher", "then", "launcher"], "setup": "dummy", "done": {"on": "aerial", "kind": "follow_jump"},
		"hint": "Stand close to the dummy. Press {launcher}, and press {launcher} again right as it flies up.",
	},
	{
		"id": "air", "title": "AIR ATTACK",
		"text": "You are in the air next to the dummy. Attack it now.",
		"see": "You hit it while both of you were airborne. Air hits keep an enemy up until you land.",
		"keys": ["attack"], "setup": "dummy", "done": {"on": "hit", "match": "air", "count": 1, "window": 60},
		"hint": "Not in the air? Launch the dummy again with {launcher}, press {launcher} once more, then press {attack}.",
	},
	{
		"id": "slam", "title": "SLAM",
		"text": "Jump, and while you are in the air, dive back down with a slam.",
		"note": "A slam is a downward crash that hits everything where you land.",
		"see": "You crashed into the ground. Slam is a good way to finish an air combo.",
		"keys": ["jump", "then", "slam"], "setup": "dummy", "done": {"on": "aerial", "kind": "slam_land"},
		"hint": "Press {jump}, and while you are still in the air press {slam}.",
	},
	{
		"id": "dodge", "title": "DODGE AN ATTACK",
		"text": "The grunt's ground warning fills as the strike approaches. Roll just before the gold edge lights up to dodge through its strike.",
		"note": "That red warning before a hit is called a telegraph.",
		"see": "You rolled through its attack and took no damage. A well-timed dodge makes you untouchable.",
		"keys": ["dodge"], "setup": "attacker", "done": {"on": "damaged", "outcomes": ["dodge"]},
		"fail": {"hit": "It hit you. Nothing is lost here. Dodge a little later, just before the gold edge lights up. The grunt starts over."},
		"hint": "Watch the ground warning fill, then press {dodge} before its edge turns gold.",
	},
	{
		"id": "guard", "title": "GUARD",
		"text": "Face the grunt and hold guard while it attacks.",
		"note": "Guard blocks hits that come from the front.",
		"see": "The hit was blocked and you took no damage.",
		"keys": ["guard"], "setup": "attacker", "done": {"on": "damaged", "outcomes": ["guard", "perfect_guard"]},
		"fail": {"hit": "You were hit. Start holding guard when the ground warning first appears, and face it. The grunt starts over."},
		"hint": "Hold {guard} down as soon as the ground warning appears. Keep it held until it hits you.",
	},
	{
		"id": "perfect", "title": "PERFECT GUARD",
		"text": "Guard again, but this time with timing. Tap guard at the very last moment, when the ground warning gains its gold edge.",
		"note": "A perfect guard is a block tapped at the right instant. Do not hold the button early.",
		"see": "The edge lit up gold, your block rang out and the grunt reeled. That was a perfect guard.",
		"keys": ["guard"], "setup": "attacker", "done": {"on": "damaged", "outcomes": ["perfect_guard"]},
		"fail": {
			"guard": "You blocked, but too early, so it was an ordinary guard. Do not hold the button: tap it when the ground warning gains its gold edge.",
			"hit": "You were hit. Wait for the gold edge, then tap guard once. The grunt starts over.",
		},
		"hint": "Do not hold {guard}. Wait for the gold edge, then tap {guard} once.",
	},
	{
		"id": "issen", "title": "ISSEN",
		"text": "Stand close to the grunt. When the ground warning gains its gold edge, press dodge instead of guard. Instead of rolling away you cut straight through it.",
		"note": "Issen means one cut: a counter that needs the same perfect timing as a perfect guard.",
		"see": "You flashed through it, time slowed for a moment and the grunt took a heavy hit. That was an Issen.",
		"keys": ["dodge"], "setup": "attacker", "done": {"on": "issen", "kinds": ["true"]},
		"fail": {
			"dodge": "You dodged, but too early for an Issen. Wait for the gold edge and press dodge once, exactly then.",
			"hit": "You were hit. Press dodge once, at the gold edge. The grunt starts over.",
		},
		"hint": "Stay close. Wait for the gold edge, then press {dodge} once.",
	},
	{
		"id": "deflect", "title": "DEFLECT",
		"text": "A second kind of Issen. Perfect guard the grunt, then press attack straight away to strike back.",
		"note": "You have about a third of a second after the perfect guard.",
		"see": "You blocked perfectly and cut back in one move. That is a deflect Issen.",
		"keys": ["guard", "then", "attack"], "setup": "attacker", "done": {"on": "issen", "kinds": ["deflect", "counter"]},
		"fail": {
			"perfect_guard": ["Good perfect guard. This time press attack the instant it lands. The grunt starts over.", 36],
			"guard": "That was an ordinary block. Tap guard at the gold edge, then press attack.",
			"hit": "You were hit. Tap guard at the gold edge, then press attack. The grunt starts over.",
		},
		"hint": "Tap {guard} at the gold edge. As soon as it blocks, press {attack}.",
	},
	{
		"id": "chain", "title": "CHAIN ISSEN",
		"text": "Two grunts now. Issen one at its gold edge, then the other one right after.",
		"note": "Each Issen needs its own gold edge. Keep it up and the damage grows with every link.",
		"see": "Two Issens in a row, and the second hit harder. That is a chain.",
		"keys": ["dodge", "then", "dodge"], "setup": "two_attackers", "done": {"on": "issen_chain"}, "optional": true,
		"fail": {"hit": "You were hit. Press dodge at each grunt's gold edge. The grunts start over."},
		"hint": "Press {dodge} at the first grunt's gold edge, then at the second one's. This step is optional: you can skip it.",
	},
	{
		"id": "elite", "title": "BREAK AN ELITE",
		"text": "An elite is a tougher enemy with a posture bar under its health bar. Attack it and block its hits until the bar is full.",
		"note": "Posture is its balance: hits, perfect guards and Issen fill it, and a full bar breaks it. A red double mark means that attack cannot be blocked: dodge it.",
		"see": "Its posture broke and it is stunned. For a moment it takes double damage.",
		"keys": ["attack", "or", "guard", "or", "dodge"], "setup": "elite", "done": {"on": "broken"}, "clear_centre": true,
		"hint": "Keep hitting with {attack}. Perfect guards and Issen fill the bar faster.",
	},
	{
		"id": "absorb", "title": "ABSORB SOULS",
		"text": "Defeat the dummy. Beaten enemies leave a glowing soul behind.",
		"prompt2": "A soul is glowing where the dummy fell. Press absorb to take it in. You stand still for a moment.",
		"note": "Souls fade after a few seconds. Absorbing one heals you.",
		"see": "The soul flew into you. Absorbing heals you when you are hurt.",
		"keys": ["absorb_souls"], "setup": "dummy_kill", "done": {"on": "absorbed"},
		"hint": "Keep hitting the dummy until it falls, then press {absorb_souls}.",
	},
	{
		"id": "lock", "title": "LOCK ON",
		"text": "Two dummies stand in front of you. Lock onto one of them.",
		"note": "Locking on picks one enemy as your focus, so your attacks and your fighter keep facing it.",
		"see": "One dummy is now your locked focus. Press the same button again to let go.",
		"keys": ["target_lock"], "setup": "two_dummies", "done": {"on": "lock"},
		"hint": "Face a dummy and press {target_lock}.",
	},
	{
		"id": "switch_target", "title": "SWITCH TARGET",
		"text": "While locked on, jump your focus to the other dummy.",
		"see": "Your focus moved to the other dummy.",
		"keys": ["target_switch"], "setup": "two_dummies", "done": {"on": "lock_switch"},
		"hint": "Stay locked on, then press {target_switch}. Lost the lock? Press {target_lock} again first.",
	},
	{
		"id": "weapon", "title": "SWITCH WEAPON",
		"text": "Swap to your other weapon. You can do this at any moment, even in the middle of a combo.",
		"see": "Your fighter swapped weapons. The slot at the bottom left shows which one is active.",
		"keys": ["weapon_switch"], "setup": "dummy", "needs": "two_weapons", "done": {"on": "weapon_switched"},
		"hint": "Press {weapon_switch}.",
	},
]

## Control keys of the tutorial itself. They are raw keys, not InputMap actions: the first candidate that no
## gameplay action currently uses is taken (see AshTutorialKeys.free_key), so a rebind can never clash.
const SKIP_KEY_CANDIDATES: Array[Key] = [KEY_N, KEY_M, KEY_B]
const QUIT_KEY_CANDIDATES: Array[Key] = [KEY_BACKSPACE, KEY_DELETE]
const SKIP_PAD := JOY_BUTTON_DPAD_DOWN
## Gamepad quit: hold the skip button this long.
const QUIT_HOLD_SECONDS := 1.2

const COMPLETION_RECAP := "You can now move, attack, jump, launch, dodge, guard, Issen, absorb souls and lock on. Time to fight for real."

static func count() -> int:
	return STEPS.size()
