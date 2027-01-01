extends RefCounted
## Rolls a boss's next attacks with no player or director, for the seed checks of the boss smokes.

## One line per attack: kind, windup ticks, held swing, hold ticks, rest ticks, follow-up.
static func elite(root: Node, scene: PackedScene, seed_value: int, count: int = 40) -> Array[String]:
	var body := _spawn(root, scene, seed_value)
	var out: Array[String] = []
	for i in count:
		body.call("_pick_kind", 2.0)
		var kind: String = body.get("_kind")
		body.call("_begin_windup", kind)
		out.append("%s|%d|%d|%d|%d|%s" % [kind, roundi(float(body.get("_windup_len")) * 60.0), body.get("_held_swing"),
			roundi(float(body.get("_hold")) * 60.0), roundi(float(body.get("_gap")) * 60.0), body.get("_follow")])
		body.call("_end_attack")
	body.free()
	return out

## A same-seed repeat, a different seed, both held and plain swings, and no windup under 0.35 s.
static func fair_and_seeded(root: Node, scene: PackedScene) -> bool:
	var first := elite(root, scene, 3)
	var held := 0
	for line: String in first:
		var parts := line.split("|")
		if int(parts[3]) > 0:
			held += 1
		if int(parts[1]) < 21:
			return false
	return first == elite(root, scene, 3) and first != elite(root, scene, 4) and held > 0 and held < first.size()

static func _spawn(root: Node, scene: PackedScene, seed_value: int) -> Node:
	var before := PlaytestSession.fixed_seed
	PlaytestSession.fixed_seed = seed_value
	var body := scene.instantiate()
	root.add_child(body)
	PlaytestSession.fixed_seed = before
	body.set_physics_process(false)
	return body
