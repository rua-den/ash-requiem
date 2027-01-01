extends SmokeBase
## The optional encounters of IV, V, VI and VII on their real maps: announced, asleep until Kane walks in, free to
## leave, never fought twice, paying and saving nothing, beatable by an ordinary Kane, and read afterwards.
## `-- <name>` runs one place only.

const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")

class BotRoom extends Node:
	var player: Node3D
	var enemies: Array

var _arena: Node3D
var _route: RefCounted
var _bot: Bot
var _room := BotRoom.new()
var _adapter: Script
var _spec: RefCounted
var _path: String

func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for name: String in ["foundry", "lake", "grove", "vault"]:
		if only.is_empty() or name in only:
			await _place(name)
	_room.free()
	_finish("optional_post_smoke")

## Per place: the chapter, an isolated save at the room the place opens in, the walk in from the road and the walk out.
func _fixture(name: String) -> Dictionary:
	_path = "user://optional-%s-%d.cfg" % [name, OS.get_process_id()]
	DirAccess.remove_absolute(_path)
	match name:
		"foundry":
			var run := BragorChapter.Run.new(_path)
			var ok := run.start_new()
			for room: int in 2:
				for i: int in run.ACTORS[room].size():
					ok = ok and run.accept_actor(room, run.ACTORS[room][i], i == run.ACTORS[room].size() - 1)
			_check(ok, "%s: isolated quiet-room save" % name)
			return {"chapter": BragorChapter, "kinds": [AshElite, AshBurster], "spec": Posts.foundry(),
				"path": [Vector3(0, 0, -33), Vector3(5.5, 0, -35)], "inside": [Vector3(10.0, 0, -35)],
				"out": [Vector3(8.6, 0, -35), Vector3(5.0, 0, -35)]}
		"lake":
			var run := NerissaChapter.Run.new(_path)
			_check(run.start_new() and Leg.complete(run), "%s: isolated shore save" % name)
			return {"chapter": NerissaChapter, "kinds": [AshLancer, AshCaster], "spec": Posts.lake(),
				"path": [Vector3(0, 0, -6), Vector3(5.5, 0, -8.5)], "inside": [Vector3(10.0, 0, -8.5)],
				"out": [Vector3(8.6, 0, -8.5), Vector3(4.0, 0, -8.5)]}
		"grove":
			var run := GharothChapter.Run.new(_path)
			_check(run.start_new() and run.clear_demo() and run.free_first_cart() and run.claim_guard(0) and run.claim_guard(1),
				"%s: isolated bypass save" % name)
			return {"chapter": GharothChapter, "kinds": [AshChainbearer, AshBurster], "spec": Posts.grove(),
				"path": [Vector3(0, 0, -23), Vector3(3.5, 0, -24.5)], "inside": [Vector3(4.0, 0, -28.2)],
				"out": [Vector3(3.0, 0, -22.5)]}
		_:
			var run := NoctharChapter.Run.new(_path)
			_check(run.start_new() and run.read_lamp() and run.clear_columns(), "%s: isolated gallery save" % name)
			return {"chapter": NoctharChapter, "kinds": [AshAssassin, AshCaster], "spec": Posts.vault(),
				"path": [Vector3(2.5, 0, -17), Vector3(5.5, 0, -17)], "inside": [Vector3(10.2, 0, -17)],
				"out": [Vector3(8.6, 0, -17), Vector3(4.0, 0, -17)]}

func _place(name: String) -> void:
	var fixture := _fixture(name)
	_adapter = fixture.chapter
	_spec = fixture.spec
	var bytes := FileAccess.get_file_as_bytes(_path)
	await _open()
	var calm: int = _arena.director.max_attackers

	for at: Vector3 in fixture.path:
		await _walk(at, 0.5, 900)
	await _frames(20)
	_check(_arena.grunts.is_empty() and not _route.post.cleared(), "%s: the road wakes nobody" % name)
	if not _spec.near_hint.is_empty():
		_check(_hint() == _spec.near_hint, "%s: the road says the place is there: '%s'" % [name, _hint()])
	_check(_arena.find_child("YardName", true, false) != null, "%s: a name stands over the place" % name)

	await _enter(fixture)
	var pair: Array = _arena.grunts.duplicate()
	_check(pair.size() == 2 and fixture.kinds.all(func(kind: Variant) -> bool: return _count(pair, kind) == 1),
		"%s: walking in wakes the authored pair (%d)" % [name, pair.size()])
	_check(_arena.director.max_attackers == 2 and _hint() == _spec.held_hint, "%s: the pair may overlap and the way out is said" % name)
	# What two loosed bolts leave behind once both have landed.
	_arena.director.reserved_threats = 2
	await _frames(2)
	var bolts := _arena.get_children().filter(func(child: Node) -> bool: return child is AshCasterBolt).size()
	_check(_arena.director.reserved_threats == bolts, "%s: spent caster shots give their attack turns back" % name)

	for at: Vector3 in fixture.out:
		await _walk(at, 0.5, 600)
	await _frames(20)
	_check(_arena.grunts.is_empty() and _arena.director.max_attackers == calm and not _arena.player.is_dead(),
		"%s: walking out stands the pair down" % name)

	# Kill one, leave, come back: the dead stay dead.
	await _enter(fixture)
	_check(_arena.grunts.size() == 2, "%s: an unbeaten pair comes back whole" % name)
	var fallen: Node3D = _arena.grunts[1]
	var survivor_script: Script = _arena.grunts[0].get_script()
	fallen.receiver.health = 0.0
	fallen._die()
	await _frames(4)
	for at: Vector3 in fixture.out:
		await _walk(at, 0.5, 600)
	await _frames(20)
	await _enter(fixture)
	_check(_arena.grunts.size() == 1 and _arena.grunts[0].get_script() == survivor_script,
		"%s: leaving and returning does not raise the fallen body (%d)" % [name, _arena.grunts.size()])
	for at: Vector3 in fixture.out:
		await _walk(at, 0.5, 600)
	await _close()

	# A cold load is a fresh pair: nothing was saved. Fight it for real.
	_check(FileAccess.get_file_as_bytes(_path) == bytes, "%s: nothing was saved" % name)
	await _open()
	for at: Vector3 in fixture.path:
		await _walk(at, 0.5, 900)
	var dropped: Array[int] = []
	_arena.souls.soul_dropped.connect(func(id: int, _value: int, _enemy: int, _alive: int) -> void: dropped.append(id))
	await _enter(fixture)
	_check(_arena.grunts.size() == 2, "%s: a cold load restores the pair" % name)
	var attacks := {}
	var entry: float = _arena.player.health
	var ticks := 0
	while ticks < 9000 and not _arena.grunts.is_empty() and not _arena.player.is_dead():
		_room.player = _arena.player
		_room.enemies = _arena.grunts
		for body: Node in _arena.grunts:
			attacks[body.get_script().resource_path.get_file()] = body.attacks_started
		_bot.step()
		await physics_frame
		ticks += 1
	_bot.release()
	print("OPTIONAL_POST ", name, " ticks=", ticks, " hp=", entry, "->", _arena.player.health, " hits=", _bot.hits_taken,
		" attacks=", attacks)
	_check(_arena.grunts.is_empty() and not _arena.player.is_dead() and _route.post.cleared(),
		"%s: ordinary Kane can beat the pair (ticks=%d left=%d)" % [name, ticks, _arena.grunts.size()])
	_check(attacks.values().all(func(count: int) -> bool: return count > 0) and attacks.size() == 2,
		"%s: both of them really attack %s" % [name, attacks])
	await _frames(90)
	_check(_arena.director.max_attackers == calm, "%s: the director goes back" % name)
	_check(dropped.is_empty() and FileAccess.get_file_as_bytes(_path) == bytes, "%s: it pays no soul and saves nothing" % name)

	await _walk(_spec.note + Vector3(-0.9, 0, 0.3), 0.5, 600)
	await _frames(4)
	_check(_hint().contains(_spec.read_prompt.get_slice("·", 1).strip_edges()), "%s: the quiet place offers its reading: '%s'" % [name, _hint()])
	await _interact()
	_check(_hint() == _spec.read_hint and FileAccess.get_file_as_bytes(_path) == bytes, "%s: it is read, not saved: '%s'" % [name, _hint()])
	for at: Vector3 in fixture.out:
		await _walk(at, 0.5, 600)
	await _walk(fixture.inside[0], 0.5, 600)
	await _frames(20)
	_check(_arena.grunts.is_empty(), "%s: a beaten place stays quiet" % name)
	await _close()
	DirAccess.remove_absolute(_path)

func _enter(fixture: Dictionary) -> void:
	for at: Vector3 in fixture.path.slice(-1) + fixture.inside:
		await _walk(at, 0.5, 600)
	await _frames(6)

func _open() -> void:
	_adapter.run = _adapter.Run.new(_path)
	_check(_adapter.run.load_save() == OK, "cold load")
	PlaytestSession.fixed_seed = 21
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	await process_frame
	_arena = (load(_adapter.MAP) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	await _frames(12)
	_route = _arena._campaign_route
	input_target = _arena.player
	_room.player = _arena.player
	_room.enemies = []
	_bot = Bot.new(_room, _key)

func _close() -> void:
	_bot.release()
	_arena.queue_free()
	await _frames(4)
	_adapter.reset()

func _count(bodies: Array, kind: Variant) -> int:
	return bodies.filter(func(body: Node) -> bool: return is_instance_of(body, kind)).size()

func _hint() -> String:
	var label: Label = _route.get("_objective") if _route.get("_objective") != null else _route.get("_hint")
	return label.text

func _walk(at: Vector3, reach: float, budget: int) -> void:
	for i: int in budget:
		var to: Vector3 = at - _arena.player.motor.global_position
		to.y = 0.0
		if to.length() <= reach:
			break
		_bot.steer(to)
		await physics_frame
	_bot.release()

func _interact() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = InputSettings.current_key(AshCampaignInteract.ACTION) as Key
	key.keycode = key.physical_keycode
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await _frames(3)
