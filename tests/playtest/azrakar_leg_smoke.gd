extends SmokeBase
## Chapter VIII's required leg (campaign/azrakar/leg/slope_road.gd): its save rules, the falling palms, all three
## steps walked in the real abyss with real input and only Vesper, death, retry and cold loads.
## Times printed are a scripted bot's, not a player's.

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Route := preload("res://game/campaign/azrakar/route/abyss_route.gd")
const Road := preload("res://game/campaign/azrakar/leg/slope_road.gd")
const Hands := preload("res://game/campaign/azrakar/boss/pairs.gd")
const Run := preload("res://game/campaign/azrakar/logic/run.gd")
const Story := preload("res://game/campaign/azrakar/story/azrakar_story.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const MAP := preload("res://game/campaign/azrakar/route/abyss.tscn")
## The middle gap between the two prints of each field, clear of both palms.
const GAPS := [-0.9, 0.9]

class Room:
	extends Node
	var player: Node
	var enemies: Array = []

var arena: Node3D
var route: Route
var bot: Bot
var room := Room.new()
var path: String
var old_path: String
var damaged := 0.0

func _run() -> void:
	IsolatedUserConfig.begin("azrakar_leg")
	InputSettings.reset_to_defaults()
	old_path = AzrakarChapter.save_path
	path = "user://azrakar-leg-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	AzrakarChapter.save_path = path
	_save_rules()
	_print_rules()
	await _palm_counterplay()
	await _walk_the_leg()
	await _retry_and_cold_load()
	await _old_saves_live()
	AzrakarChapter.reset()
	AzrakarChapter.save_path = old_path
	_remove(path)
	IsolatedUserConfig.end()
	room.free()
	_finish("AZRAKAR_LEG_SMOKE")

# ---- the save -----------------------------------------------------------------

func _save_rules() -> void:
	var run := Run.new(path)
	_check(run.start_new() and run.leg == 0 and run.local_checkpoint() == "M10_LEG1"
		and Run.checkpoint_name("M10_LEG2") == "Held road", "a new run starts on the slope road")
	_check(not run.accept_leg(1) and run.accept_leg(0) and not run.accept_leg(0) and run.local_checkpoint() == "M10_LEG2",
		"steps are accepted once and in order")
	var cold := Run.new(path)
	_check(cold.load_save() == OK and cold.leg == 1, "a cold load keeps the cleared step")
	_check(Leg.complete(cold) and cold.leg == 3 and cold.local_checkpoint() == "M10_PILLARS", "complete() saves all three")
	_check(cold.start_new() and cold.leg == 0, "a replay walks the road again")
	_check(cold.cross_pillars() and cold.leg == 3 and cold.read_slab() and cold.subdue(1) and cold.save_soldier()
		and cold.leg == 3 and cold.finish_ending() and Run.new(path).load_save() == OK,
		"progress inside the abyss puts the road behind through the whole chapter")

	var base := {"rooms": 0, "surrender_side": 0, "ladder": false, "seal": false, "ending_ack": false,
		"ending_pending": false, "chapter_complete": false}
	var slab := base.merged({"rooms": 1}, true)
	var yielded := base.merged({"rooms": 3, "surrender_side": -1, "ladder": true}, true)
	var ended := base.merged({"rooms": 4, "surrender_side": 1, "seal": true, "chapter_complete": true, "ending_ack": true}, true)
	for row: Array in [[base, 0, "fresh"], [slab, 3, "memory slab"], [yielded, 3, "surrender"], [ended, 3, "chapter finished"]]:
		_write_state(row[0])
		var before := FileAccess.get_sha256(path)
		var old := Run.new(path)
		_check(old.load_save() == OK and old.leg == row[1] and FileAccess.get_sha256(path) == before,
			"a save from before the road loads without error, leg %d: %s" % [row[1], row[2]])
	for bad: Dictionary in [base.merged({"leg": 4}), base.merged({"leg": -1}), base.merged({"leg": "1"}),
			slab.merged({"leg": 1})]:
		_write_state(bad)
		_check(Run.new(path).load_save() == ERR_FILE_CORRUPT, "refused leg value " + str(bad.leg))
	_remove(path)

func _write_state(state: Dictionary) -> void:
	_remove(path)
	Run.Store.new(path, "azrakar", "Azrakar R01").write(state)

## No straight line through both passages is clear of a print, and each field leaves a gap between its two.
func _print_rules() -> void:
	var left := maxf(Road.PASSAGES[0].x, Road.PASSAGES[1].x)
	var right := minf(Road.PASSAGES[0].y, Road.PASSAGES[1].y)
	var clear_lane := false
	var x := left
	while x <= right:
		if not _covered(0, x) and not _covered(1, x):
			clear_lane = true
		x += 0.05
	_check(not clear_lane, "every straight line up the fields crosses a print")
	_check(not _covered(0, GAPS[0]) and not _covered(1, GAPS[1]), "each field keeps a gap between its prints")

func _covered(band: int, x: float) -> bool:
	for k: int in 2:
		if absf(Hands.pillar_print(Road.BANDS[band], k)[0].x - x) <= Hands.PRINT_HALF:
			return true
	return false

# ---- the falling palms --------------------------------------------------------

func _palm_counterplay() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run for the palms")
	await _open(run)
	var field: Node = route.leg.hazards[0][0]
	var z: float = Road.BANDS[0].z
	await _walk(Vector3(0, 0, z), 0.3, 240)
	var hp: float = arena.player.health
	await _strike(field)
	await _strike(field)
	_check(arena.player.health < hp, "standing on a print is struck")
	await _walk(Vector3(GAPS[0], 0, z), 0.12, 120)
	hp = arena.player.health
	await _strike(field)
	await _strike(field)
	_check(arena.player.health == hp, "standing in the gap between the prints is not")
	await _walk(Vector3(0, 0, z + 2.3), 0.15, 120)
	await _strike(field)
	# Start the dodge just before the next blow lands.
	await _until(func() -> bool: return field.hands.warning and field.hands.time >= 90.0, 400)
	await _walk(Vector3(0, 0, z + 1.3), 0.1, 2)
	hp = arena.player.health
	bot.steer(Vector3.FORWARD)
	_tap(KEY_F)
	await _frames(20)
	bot.steer(Vector3.ZERO)
	_check(arena.player.health == hp, "a dodge carries Kane through a falling palm unhurt")
	# The gap is a place to wait, not a way past: walking straight up it ends against stone.
	for i: int in Road.BANDS.size():
		var band: float = Road.BANDS[i].z
		await _walk(Vector3(0, 0, band + 3.4), 0.3, 300)
		await _walk(Vector3(GAPS[i], 0, band + 2.4), 0.12, 150)
		await _walk(Vector3(GAPS[i], 0, band - 3.4), 0.3, 150)
		var foot: Vector3 = arena.player.motor.global_position
		_check(foot.z > band - 2.2 and foot.z < band,
			"field %d: the gap cannot be walked through (stopped at x %.2f, z %.2f)" % [i, foot.x, foot.z])
		await _walk(Vector3(0, 0, band - 3.4), 0.3, 300)
		_check(arena.player.motor.global_position.z < band - 3.0, "field %d: stepping onto a print leads out" % i)
	await _close()

func _strike(field: Node) -> void:
	var count: int = field.hands.strikes
	await _until(func() -> bool: return field.hands.strikes > count, 400)
	await _frames(3)

# ---- the whole road -----------------------------------------------------------

func _walk_the_leg() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run to walk")
	await _open(run)
	_check(arena.player.active_weapon().id == &"katana" and arena.player._slot_count() == 1, "only Vesper")
	_check(arena.player.motor.global_position.z > 58.0 and route.run.local_checkpoint() == "M10_LEG1"
		and route.subs.line().is_empty() and route.leg.gates[1].collision_layer != 0
		and route.leg.gates[2].collision_layer != 0 and not route._hint.text.is_empty(),
		"the run opens on the road: gates shut, chapter words not begun, a hint up")
	damaged = 0.0
	var income := MasteryTracker.new()
	var observe := func() -> void:
		if is_instance_valid(arena) and arena.souls != null:
			income.observe_souls(arena.souls.rules.souls, arena.grunts.size())
	physics_frame.connect(observe)
	var started := Engine.get_physics_frames()
	var hp: float = arena.player.health

	# 1. falling palms: read each field, then walk straight across its print.
	for i: int in Road.BANDS.size():
		var z: float = Road.BANDS[i].z
		await _walk(Vector3(0, 0, z + 2.4), 0.2, 240)
		await _strike(route.leg.hazards[0][i])
		await _walk(Vector3(0, 0, z - 3.4), 0.3, 150)
	await _walk(Vector3(0, 0, 40.0), 0.4, 120)
	_check(arena.player.health == hp, "reading each field crosses both unhurt")
	_check(route.run.leg == 1 and route.run.local_checkpoint() == "M10_LEG2" and Run.new(path).load_save() == OK
		and not route.leg.hazards[0][0].is_physics_processing(), "crossing saves the first checkpoint and stills the palms")
	var first := Engine.get_physics_frames()

	# 2. held road
	await _walk(Vector3(0, 0, 35.0), 0.4, 200)
	_check(route.leg.foes().size() == 2 and route.leg.gates[1].collision_layer != 0, "elite and caster hold a shut road")
	await _fight(9000)
	_check(not arena.player.is_dead() and route.run.leg == 2 and route.leg.gates[1].collision_layer == 0,
		"both fall to Vesper and the gate opens (hp %.0f)" % arena.player.health)
	await _frames(90)
	_check(arena.director.reserved_threats == 0, "the caster's spent bolts hold no attack turn")
	await _absorb()
	var second := Engine.get_physics_frames()

	# 3. broken relief, east fragment first
	await _walk(Vector3(0, 0, 22.0), 0.5, 600)
	await _walk(Vector3(4.8, 0, 12.9), 0.35, 600)
	_check(route._hint.text.contains(AshCampaignInteract.label()) and route._hint.text.contains("relief fragment"),
		"the fragment offers its raise")
	await _interact()
	_check(route.leg.used(1) and route.leg.foes().is_empty() and route.run.leg == 2, "one fragment calls nothing and opens nothing")
	await _frames(5)
	_check(route._hint.text.contains("1/2"), "the hint counts the fragments: " + route._hint.text)
	await _walk(Vector3(-4.8, 0, 17.6), 0.35, 600)
	await _interact()
	_check(route.leg.used(0) and route.leg.foes().size() == 3 and route.leg.gates[2].collision_layer != 0,
		"the second fragment calls shield, chain and grunt")
	await _fight(9000)
	_check(not arena.player.is_dead() and route.run.leg == 3 and route.leg.gates[2].collision_layer == 0,
		"their fall opens the last gate (hp %.0f)" % arena.player.health)
	await _absorb()
	await _walk(Vector3(0, 0, 8.0), 0.5, 600)
	await _walk(Vector3(0, 0, 2.0), 0.4, 600)
	var ended := Engine.get_physics_frames()
	_check(route.run.local_checkpoint() == "M10_PILLARS" and route.run.rooms == 0 and route.hands.kind == Hands.Kind.REST,
		"past the last gate the chapter waits at its old entry")
	physics_frame.disconnect(observe)
	_check(income.souls_absorbed > 0 and income.absorbed_base_value == 0,
		"leg souls were absorbed (%d) and would pay no Cinders (%d)" % [income.souls_absorbed, income.absorbed_base_value])
	_check(route.unique_kills() == 5, "the leg's five bodies count as kills: %d" % route.unique_kills())
	await _walk(Vector3(0, 0, -3.5), 0.4, 600)
	_check(route.hands.kind == Hands.Kind.PILLARS and route.subs.line() == String(Story.lines(&"pillars")[0].text),
		"the chapter's first crossing and its words begin as before")
	print("AZRAKAR_LEG_BOT_SECONDS total=%.1f palms=%.1f road=%.1f relief=%.1f damage_taken=%.0f" % [
		(ended - started) / 60.0, (first - started) / 60.0, (second - first) / 60.0, (ended - second) / 60.0, damaged])
	await _close()

# ---- death, retry, cold load --------------------------------------------------

func _retry_and_cold_load() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run to die in")
	await _open(run)
	_check(absf(arena.player.motor.global_position.z - 61.0) < 0.3, "cold load at step one")
	await _walk(Vector3(0, 0, 54.0), 0.3, 240)
	await _die()
	_check(route.run.leg == 0 and arena._last_summary.get("checkpoint") == "M10_LEG1"
		and String(arena._last_summary.get("defeat_tip", "")).contains("print"), "a death among the palms names step one")
	await _retry()
	_check(not arena.player.is_dead() and absf(arena.player.motor.global_position.z - 61.0) < 0.3, "Retry returns to step one")
	_check(route.run.accept_leg(0), "fixture at the held road")
	await _close()

	await _open(AzrakarChapter.peek())
	_check(absf(arena.player.motor.global_position.z - 40.0) < 0.3 and route.leg.foes().is_empty()
		and not route.leg.hazards[0][0].is_physics_processing(), "cold load at step two, past stilled palms")
	await _walk(Vector3(0, 0, 35.0), 0.4, 200)
	for i: int in 6000:
		if route.leg.foes().size() < 2:
			break
		_bot_step()
		await physics_frame
	bot.release()
	_check(route.leg.foes().size() < 2, "one body fell before the death")
	await _die()
	_check(route.run.leg == 1 and arena._last_summary.get("checkpoint") == "M10_LEG2"
		and String(arena._last_summary.get("defeat_tip", "")).contains("sweep"), "a death on the road keeps step two")
	await _retry()
	_check(absf(arena.player.motor.global_position.z - 40.0) < 0.3 and route.leg.foes().is_empty(), "Retry returns to step two")
	await _walk(Vector3(0, 0, 35.0), 0.4, 200)
	_check(route.leg.foes().size() == 2 and arena.grunts.size() == 2, "both stand again")
	var strikers := 0
	for i: int in 900:
		await physics_frame
		arena.player.health = 100.0
		strikers = maxi(strikers, arena.director.attacker_count())
	_check(strikers > 0 and arena.director.reserved_threats <= 2, "the road keeps attacking after the caster has fired")
	var body: Node3D = route.leg.foes()[0]
	var home: Vector3 = route.leg._living[body]
	body.global_position = Vector3(30, -30, 30)
	await _frames(2)
	_check(route.leg.owns(body) and body.global_position.distance_to(home) < 0.5, "a body that falls comes back")
	await _close()

	var cold := AzrakarChapter.peek()
	_check(cold.save_error == OK and cold.leg == 1 and cold.accept_leg(1), "fixture at the relief")
	await _open(AzrakarChapter.peek())
	_check(absf(arena.player.motor.global_position.z - 22.0) < 0.3 and route.leg.gates[1].collision_layer == 0
		and route.leg.gates[2].collision_layer != 0 and not route.leg.used(0) and not route.leg.used(1),
		"cold load at step three: fragments lying")
	await _walk(Vector3(4.8, 0, 12.9), 0.35, 600)
	await _interact()
	_check(route.leg.used(1), "one raised before the death")
	await _die()
	_check(arena._last_summary.get("checkpoint") == "M10_LEG3", "a death there names step three")
	await _retry()
	_check(absf(arena.player.motor.global_position.z - 22.0) < 0.3 and not route.leg.used(0) and not route.leg.used(1),
		"Retry lays both fragments down again")
	_check(route.run.accept_leg(2), "fixture past the road")
	await _close()

	await _open(AzrakarChapter.peek())
	_check(absf(arena.player.motor.global_position.z) < 0.3 and route.leg.foes().is_empty()
		and route.leg.gates[1].collision_layer == 0 and route.leg.gates[2].collision_layer == 0,
		"cold load past the road: the old entry, gates open")
	await _close()

func _old_saves_live() -> void:
	var base := {"rooms": 0, "surrender_side": 0, "ladder": false, "seal": false, "ending_ack": false,
		"ending_pending": false, "chapter_complete": false}
	_write_state(base)
	await _open(AzrakarChapter.peek())
	_check(route.run.save_error == OK and absf(arena.player.motor.global_position.z - 61.0) < 0.3,
		"an old save that never left the entry starts on the road")
	await _close()
	_write_state(base.merged({"rooms": 1}, true))
	await _open(AzrakarChapter.peek())
	_check(route.run.save_error == OK and route.run.local_checkpoint() == "M10_SLAB"
		and absf(arena.player.motor.global_position.z + 13.5) < 0.3 and route.leg.foes().is_empty()
		and route.leg.gates[2].collision_layer == 0, "a mid-chapter save from before the road resumes where it was")
	await _close()

# ---- driving ------------------------------------------------------------------

func _open(run: Run) -> void:
	AzrakarChapter.run = run
	if run.save_error == OK and not run._loaded:
		run.load_save()
	PlaytestSession.fixed_seed = 19
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	CampaignBook.chapter = AzrakarChapter.ID
	await process_frame
	var scene: Node3D = MAP.instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(12)
	await _adopt(scene)

func _adopt(scene: Node3D) -> void:
	arena = scene
	await _frames(4)
	route = arena._campaign_route as Route
	input_target = arena.player
	room.player = arena.player
	bot = Bot.new(room, _key)
	arena.player.damaged.connect(func(result: Dictionary) -> void: damaged += float(result.get("damage", 0.0)))

func _die() -> void:
	bot.release()
	for i: int in 180:  # a palm or a bolt just taken leaves a moment in which nothing lands
		if arena.player.is_dead():
			break
		arena.player.receive_enemy_attack({"damage": 9999.0, "attacker_position": arena.player.motor.global_position + Vector3.RIGHT,
			"attacker_id": -1, "unblockable": true, "attack": "test"})
		await physics_frame
	await _frames(20)
	_check(arena.player.is_dead(), "Kane is down")

func _retry() -> void:
	arena.restart()
	await _frames(20)
	await _adopt(current_scene as Node3D)

func _close() -> void:
	bot.release()
	paused = false
	arena.queue_free()
	await _frames(4)
	AzrakarChapter.reset()
	AzrakarChapter.save_path = path

func _walk(target: Vector3, reach: float, ticks: int) -> void:
	for i: int in ticks:
		var offset: Vector3 = target - arena.player.motor.global_position
		offset.y = 0
		if offset.length() <= reach or arena.player.is_dead():
			break
		bot.steer(offset)
		await physics_frame
	bot.steer(Vector3.ZERO)
	await _frames(2)

## The bot, plus the one read it lacks: a raised tower shield in front is waited out until its bash recovers.
func _bot_step() -> void:
	room.enemies = arena.grunts
	var at: Node3D = bot.target()
	if at != null and at.has_method("shield_raised") and at.shield_raised():
		var foot: Vector3 = arena.player.motor.global_position
		if not bot._answer(foot):
			var to := Vector3(at.global_position.x - foot.x, 0.0, at.global_position.z - foot.z)
			bot.steer(to if to.length() > Bot.REACH else Vector3.ZERO)
		return
	bot.step()

func _fight(ticks: int) -> void:
	for i: int in ticks:
		if arena.grunts.is_empty() or arena.player.is_dead():
			break
		_bot_step()
		await physics_frame
	bot.release()
	await _frames(30)

func _absorb() -> void:
	await _until(func() -> bool: return arena.player.is_neutral(), 120)
	_tap(KEY_C)
	await _frames(100)

func _interact() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = InputSettings.current_key(AshCampaignInteract.ACTION) as Key
	event.keycode = event.physical_keycode
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(3)
	var up := event.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await _frames(3)

func _until(condition: Callable, ticks: int) -> void:
	for i: int in ticks:
		if condition.call():
			return
		await physics_frame

func _remove(file: String) -> void:
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
