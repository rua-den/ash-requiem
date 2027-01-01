extends SmokeBase
## VIII optional shelf off the slab road: the cohort's held post. Real map, motor, contacts and weapon.
const Map := preload("res://game/campaign/azrakar/route/abyss.tscn")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const MOUTH := Vector3(-6.6, 0, -17.0)
const INSIDE := Vector3(-10.4, 0, -17.0)
const ROAD := Vector3(-4.5, 0, -17.0)
const LADDER := Vector3(-10.9, 0, -14.3)

class BotRoom extends Node:
	var player: Node3D
	var enemies: Array

var _arena: Node3D
var _route: RefCounted
var _bot: Bot
var _room := BotRoom.new()
var _path: String

func _run() -> void:
	_path = "user://azrakar-post-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var fixture := AzrakarChapter.Run.new(_path)
	_check(fixture.start_new() and fixture.cross_pillars(), "isolated slab checkpoint")
	var bytes := FileAccess.get_file_as_bytes(_path)
	await _open()

	# The road itself never wakes the post.
	await _walk(Vector3(0, 0, -16.5), 0.6, 200)
	await _walk(MOUTH, 0.6, 200)
	await _frames(20)
	_check(_arena.grunts.is_empty(), "the road and the mouth wake nobody")

	await _walk(INSIDE, 0.6, 240)
	await _frames(4)
	_check(_arena.player.motor.global_position.x < -9.2, "Kane can walk out onto the post shelf")
	var pair: Array = _arena.grunts.duplicate()
	_check(pair.size() == 2 and _count(pair, AshChainbearer) == 1 and _count(pair, AshLancer) == 1,
		"one chain presses and one spear exploits")
	_check(_arena.director.max_attackers == 2, "the pair may overlap")

	# Declining: walk back and the road is exactly as before.
	await _walk(ROAD, 0.6, 300)
	await _frames(20)
	_check(_arena.grunts.is_empty() and _arena.director.max_attackers == 1, "leaving stands the pair down")
	var safe: float = _arena.player.health
	await _frames(180)
	_check(_arena.player.health == safe and FileAccess.get_file_as_bytes(_path) == bytes,
		"nothing reaches the road and nothing was saved")

	await _walk(MOUTH, 0.6, 200)
	await _walk(INSIDE, 0.6, 240)
	await _frames(4)
	pair = _arena.grunts.duplicate()
	_check(pair.size() == 2 and pair.all(func(body: Node) -> bool: return body.receiver.health == body.receiver.max_health),
		"coming back finds the whole pair again")
	var dropped: Array[int] = []
	_arena.souls.soul_dropped.connect(func(id: int, _value: int, _enemy: int, _alive: int) -> void: dropped.append(id))
	var attacks := {}
	_room.player = _arena.player
	var entry: float = _arena.player.health
	for tick: int in 3000:
		if _arena.grunts.is_empty() or _arena.player.is_dead():
			break
		_room.enemies = _arena.grunts
		for body: Node in _arena.grunts:
			# The post's spear is a mini-boss built on the lancer.
			var script: Script = body.get_script()
			var kind := script.get_global_name()
			attacks[kind if kind != &"" else script.get_base_script().get_global_name()] = body.attacks_started
		_bot.step()
		await physics_frame
	_bot.release()
	print("AZRAKAR_POST fight hp=", entry, "->", _arena.player.health, " hits=", _bot.hits_taken, " attacks=", attacks)
	_check(_arena.grunts.is_empty() and not _arena.player.is_dead(), "ordinary Kane can beat the pair")
	_check(int(attacks.get(&"AshChainbearer", 0)) > 0 and int(attacks.get(&"AshLancer", 0)) > 0, "both of them really attack")
	await _frames(90)
	_check(_arena.director.max_attackers == 1, "the director goes back after the fight")
	_check(dropped.is_empty() and _route.unique_kills() == 0 and FileAccess.get_file_as_bytes(_path) == bytes,
		"the optional fight pays no soul, kill credit or save")

	var down := _arena.find_child("PostLadderDown", true, false) as Node3D
	var rolled := _arena.find_child("PostLadderRolled", true, false) as Node3D
	_check(down != null and rolled != null and rolled.visible and not down.visible, "the ladder is still tied")
	await _walk(LADDER, 0.6, 240)
	await _frames(4)
	_check(_hint().contains("ladder"), "the cleared post offers its ladder")
	await _interact()
	_check(down != null and down.visible and not rolled.visible and _hint().contains("way down"),
		"unrolling it shows the way down they never used")
	_check(FileAccess.get_file_as_bytes(_path) == bytes and not _route.run.seal and _route.run.rooms == 1
		and not _route.run.ladder, "reading the post changes no progress")
	await _close()

	# Cold Continue: nothing was saved, so the post is as it was and still pays nothing.
	await _open()
	await _walk(MOUTH, 0.6, 200)
	await _walk(INSIDE, 0.6, 240)
	await _frames(4)
	rolled = _arena.find_child("PostLadderRolled", true, false) as Node3D
	_check(_arena.grunts.size() == 2 and rolled != null and rolled.visible
		and FileAccess.get_file_as_bytes(_path) == bytes, "cold Continue restores the post and the same save")

	# No farm: a body killed stays down when Kane walks out and back.
	var fallen: Node = _arena.grunts[0]
	var survivor: Script = _arena.grunts[1].get_script()
	fallen.receiver.health = 0.0
	fallen._die()
	await _frames(20)
	await _walk(ROAD, 0.6, 300)
	await _frames(20)
	await _walk(MOUTH, 0.6, 200)
	await _walk(INSIDE, 0.6, 240)
	await _frames(4)
	_check(_arena.grunts.size() == 1 and _arena.grunts[0].get_script() == survivor,
		"only the survivor wakes again: leaving cannot farm the post")
	await _close()

	# After the surrender the post stays shut: nothing may join the rescue.
	var late := AzrakarChapter.Run.new(_path)
	_check(late.load_save() == OK and late.read_slab() and late.subdue(1), "isolated surrender checkpoint")
	await _open()
	await _walk(Vector3(-6.6, 0, -30), 1.0, 60)
	_arena.player.motor.global_position = INSIDE + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	_arena.player.motor.reset_physics_interpolation()
	await _frames(20)
	_check(_arena.grunts.is_empty(), "no pair while the soldier waits under the hand")
	await _close()
	DirAccess.remove_absolute(_path)
	_room.free()
	_finish("azrakar_held_post_smoke")

func _open() -> void:
	AzrakarChapter.run = AzrakarChapter.Run.new(_path)
	_check(AzrakarChapter.run.load_save() == OK, "cold load")
	PlaytestSession.fixed_seed = 21
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	await process_frame
	_arena = Map.instantiate()
	root.add_child(_arena)
	current_scene = _arena
	await _frames(12)
	_route = _arena._campaign_route
	input_target = _arena.player
	_bot = Bot.new(_room_for(_arena.player), _key)

func _room_for(player: Node3D) -> BotRoom:
	_room.player = player
	_room.enemies = []
	return _room

func _close() -> void:
	_bot.release()
	_arena.queue_free()
	await _frames(4)
	AzrakarChapter.reset()

func _count(bodies: Array, kind: Variant) -> int:
	return bodies.filter(func(body: Node) -> bool: return is_instance_of(body, kind)).size()

func _hint() -> String:
	var label: Label = _route.get("_hint")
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
