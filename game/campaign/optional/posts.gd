extends RefCounted
## Where each chapter's optional encounter stands, who holds it and what it says. Coordinates in metres, (x, z) rects.

const Post := preload("res://game/campaign/optional/optional_post.gd")
const AbyssPlan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const PROOF_BEARER := preload("res://game/campaign/bragor/boss/proof_bearer.tscn")
const BURSTER := preload("res://game/enemy/burster/burster.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const LANCER := preload("res://game/enemy/lancer/lancer.tscn")
const CHAIN := preload("res://game/enemy/chainbearer/chainbearer.tscn")
## The optional mini-bosses of V to VIII (R05-05, PROVISIONAL): one stands in for a body of that chapter's pair.
const SHORE_CALLER := preload("res://game/campaign/optional/mini_bosses/shore_caller.tscn")
const BYPASS_CHAINER := preload("res://game/campaign/optional/mini_bosses/bypass_chainer.tscn")
const WATCH_KNIFE := preload("res://game/campaign/optional/mini_bosses/watch_knife.tscn")
const POST_CAPTAIN := preload("res://game/campaign/optional/mini_bosses/post_captain.tscn")

## Side yards cut into a chapter's east edge: floor rect and the (far, near) z of the gap in that edge.
const FOUNDRY_YARD := Rect2(8.0, -40.0, 8.0, 9.5)
const FOUNDRY_MOUTH := Vector2(-37.0, -33.0)
const LAKE_SHELF := Rect2(8.0, -13.5, 8.0, 10.0)
const LAKE_MOUTH := Vector2(-10.5, -6.5)
## The vault's gap matches one span of its east curb, z -19 to -15.
const VAULT_ALCOVE := Rect2(8.0, -20.5, 7.6, 8.5)
const VAULT_MOUTH := Vector2(-19.0, -15.0)

## IV: the mini-boss (R05-05). A proof-bearer behind a shield, the one optional fight that asks for a posture break
## before Bragor's plates do, with a keg runner that keeps Kane from waiting in front of it.
static func foundry() -> Post.Spec:
	var spec := Post.Spec.new()
	spec.foes = [[PROOF_BEARER, Vector3(13.2, 0, -37.2)], [BURSTER, Vector3(13.8, 0, -32.2)]]
	spec.yaw = PI * 0.5
	spec.wake = Rect2(9.2, -40.0, 6.8, 9.5)
	spec.hold = Rect2(7.0, -40.0, 9.0, 9.5)
	spec.area = Rect2(8.2, -40.0, 7.8, 9.5)
	spec.near = Rect2(4.5, -37.5, 3.7, 5.0)
	spec.near_hint = "Optional: the proofing yard, east   /   a proof-bearer keeps it"
	spec.held_hint = "Proof-bearer: break its stance   /   walk back to the road to leave"
	spec.quiet_hint = "The yard is quiet   /   a tally board stands by the far wall"
	spec.read_prompt = "%s   ·   Read the proof tally"
	spec.read_hint = "Every plate on the rack is cut to one soldier's measure   /   this yard armoured the rank and file"
	spec.note = Vector3(14.6, 0, -38.9)
	return spec

## V: a shelf of the black shore. The spear holds the mouth while the mini-boss, a caster, works from behind it.
static func lake() -> Post.Spec:
	var spec := Post.Spec.new()
	spec.foes = [[LANCER, Vector3(12.8, 0, -11.6)], [SHORE_CALLER, Vector3(14.4, 0, -5.4)]]
	spec.yaw = PI * 0.5
	spec.wake = Rect2(9.2, -13.5, 6.8, 10.0)
	spec.hold = Rect2(6.5, -15.0, 9.5, 13.0)
	spec.area = Rect2(8.2, -13.5, 7.8, 10.0)
	spec.near = Rect2(4.5, -11.5, 3.7, 6.0)
	spec.near_hint = "Optional: a shelf of shore runs east   /   someone still watches it"
	spec.held_hint = "Shore Caller: one shot leaves three wide   /   walk back to the path to leave"
	spec.quiet_hint = "The shelf is quiet   /   a boat is hauled clear of the water"
	spec.read_prompt = "%s   ·   Look into the hauled boat"
	spec.read_hint = "Two oars, still lashed along the gunwale   /   nobody left this shore by it"
	spec.note = Vector3(14.0, 0, -8.6)
	return spec

## VI: the short way round the fallen trunk costs something. Running on into the grove leaves them behind.
static func grove() -> Post.Spec:
	var spec := Post.Spec.new()
	spec.foes = [[BYPASS_CHAINER, Vector3(6.4, 0, -30.4)], [BURSTER, Vector3(3.2, 0, -31.2)]]
	spec.yaw = PI
	spec.wake = Rect2(1.6, -31.0, 6.4, 4.6)
	spec.hold = Rect2(0.5, -32.0, 7.7, 8.0)
	spec.area = Rect2(1.2, -32.0, 6.8, 7.6)
	spec.held_hint = "Bypass Chainer: its chain comes round twice   /   turn back, or run on"
	spec.quiet_hint = "The bypass is quiet   /   a dropped load lies by the roots"
	spec.read_prompt = "%s   ·   Look over the dropped load"
	spec.read_hint = "A carrying pole and a torn ration sack   /   someone came this way with all they could lift"
	spec.note = Vector3(6.9, 0, -27.4)
	return spec

## VII: an alcove off the column gallery. The knife takes Kane's flank while he answers the caster.
static func vault() -> Post.Spec:
	var spec := Post.Spec.new()
	spec.foes = [[WATCH_KNIFE, Vector3(14.2, 0, -13.2)], [CASTER, Vector3(12.6, 0, -18.4)]]
	spec.yaw = PI * 0.5
	spec.wake = Rect2(9.4, -20.5, 6.2, 8.5)
	spec.hold = Rect2(7.0, -22.0, 8.6, 11.5)
	spec.area = Rect2(8.2, -20.5, 7.4, 8.5)
	spec.near = Rect2(4.5, -19.0, 3.7, 4.0)
	spec.near_hint = "Optional: an alcove off the gallery, east   /   its watch is still kept"
	spec.held_hint = "Watch Knife: a bolt follows the blade   /   walk back to the gallery to leave"
	spec.quiet_hint = "The alcove is quiet   /   a tally is chalked beside the lamp"
	spec.read_prompt = "%s   ·   Read the chalk tally"
	spec.read_hint = "Lamp hours in one hand stop part way down   /   whoever kept this watch never closed it"
	spec.note = Vector3(14.3, 0, -16.6)
	return spec

## VIII: the cohort's held post. A chain presses the ground, a spear takes whoever backs out of it.
static func abyss() -> Post.Spec:
	var spec := Post.Spec.new()
	var shelf := AbyssPlan.SHELF
	spec.foes = [[CHAIN, AbyssPlan.POST_CHAIN], [POST_CAPTAIN, AbyssPlan.POST_SPEAR]]
	spec.yaw = -PI * 0.5
	spec.wake = Rect2(-100.0, shelf.position.y, 100.0 + AbyssPlan.SHELF_ENTER, shelf.size.y)
	spec.hold = Rect2(-100.0, -100.0, 100.0 + AbyssPlan.SHELF_LEAVE, 200.0)
	spec.area = Rect2(-100.0, shelf.position.y, 91.8, shelf.size.y)
	spec.held_hint = "Post Captain: the haft follows the point   /   walk back to the road to leave"
	spec.quiet_hint = "The post is quiet   /   a ladder is still tied at its near edge"
	spec.read_prompt = "%s   ·   Unroll the post's ladder"
	spec.read_hint = "Their ladder was still tied   /   they had a way down and held the line"
	spec.note = AbyssPlan.POST_LADDER
	spec.shown = "PostLadderDown"
	spec.hidden = "PostLadderRolled"
	return spec
