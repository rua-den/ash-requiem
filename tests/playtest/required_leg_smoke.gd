extends SmokeBase
## The required leg (campaign/legs/required_leg.gd) through chapter IV: its save rules, the framework rules later
## chapters lean on, and all three casting-road steps walked in the real Foundry with real input and only Vesper.
## Times printed are a scripted bot's, not a player's.

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Route := preload("res://game/campaign/bragor/route/foundry_route.gd")
const Road := preload("res://game/campaign/bragor/leg/casting_road.gd")
const Run := preload("res://game/campaign/bragor/logic/run.gd")
const Story := preload("res://game/campaign/bragor/story/bragor_story.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const MAP := preload("res://game/campaign/bragor/route/foundry.tscn")
const HOT := 2
const COOL := 3

class Room:
	extends Node
	var player: Node
	var enemies: Array = []

## A chapter run as a later chapter would give the framework, with a save that can be made to fail.
class StubRun:
	extends RefCounted
	var leg := 0
	var refuse := 0
	func accept_leg(step: int) -> bool:
		if refuse > 0:
			refuse -= 1
			return false
		if step != leg:
			return false
		leg += 1
		return true
	func local_checkpoint() -> String:
		return "STUB%d" % leg
	func checkpoint_name(id: String) -> String:
		return id

var arena: Node3D
var route: Route
var bot: Bot
var room := Room.new()
var path: String
var old_path: String
var damaged := 0.0
## Reads the live souls the way the arena does for Cinder income. Campaign runs bank none today, so the arena's own
## tracker is idle here; this one proves the leg's souls could not pay even if they did.
var income := MasteryTracker.new()

func _run() -> void:
	IsolatedUserConfig.begin("required_leg")
	InputSettings.reset_to_defaults()
	old_path = BragorChapter.save_path
	path = "user://required-leg-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	BragorChapter.save_path = path
	_save_rules()
	_income_rule()
	await _framework_rules()
	await _ram_counterplay()
	await _walk_the_leg()
	await _retry_and_cold_load()
	await _old_saves_live()
	BragorChapter.reset()
	BragorChapter.save_path = old_path
	_remove(path)
	IsolatedUserConfig.end()
	room.free()
	_finish("REQUIRED_LEG_SMOKE")

# ---- the save -----------------------------------------------------------------

func _save_rules() -> void:
	var run := Run.new(path)
	_check(run.start_new() and run.leg == 0 and run.local_checkpoint() == "M6_LEG1"
		and Run.checkpoint_name("M6_LEG2") == "Casting floor", "a new run starts on the casting road")
	_check(not run.accept_leg(1) and run.accept_leg(0) and not run.accept_leg(0) and run.local_checkpoint() == "M6_LEG2",
		"steps are accepted once and in order")
	var cold := Run.new(path)
	_check(cold.load_save() == OK and cold.leg == 1, "a cold load keeps the cleared step")
	_check(Leg.complete(cold) and cold.leg == 3 and cold.local_checkpoint() == "M6_ENTRY", "complete() saves all three")
	_check(cold.start_new() and cold.leg == 0, "a replay walks the road again")
	_check(cold.accept_actor(0, "sentry", false) and cold.leg == 3, "a credit inside the foundry puts the road behind")

	var base := {"rooms": 0, "mark_seen": false, "seal": false, "ending_pending": false, "ending_ack": false,
		"chapter_complete": false, "credited": {}}
	var room_one := base.merged({"rooms": 1, "credited": {"sentry": true, "smith": true}}, true)
	var ended := base.merged({"rooms": 2, "mark_seen": true, "seal": true, "chapter_complete": true, "ending_ack": true,
		"credited": {"sentry": true, "smith": true, "shield": true, "winder": true}}, true)
	for row: Array in [[base, 0, "fresh"], [base.merged({"credited": {"sentry": true}}, true), 0, "part of room one"],
			[room_one, 3, "room one cleared"], [ended, 3, "chapter finished"]]:
		_write_state(row[0])
		var before := FileAccess.get_sha256(path)
		var old := Run.new(path)
		_check(old.load_save() == OK and old.leg == row[1] and FileAccess.get_sha256(path) == before,
			"a save from before the road loads without error, leg %d: %s" % [row[1], row[2]])
	for bad: Dictionary in [base.merged({"leg": 4}), base.merged({"leg": -1}), base.merged({"leg": "1"}),
			room_one.merged({"leg": 1})]:
		_write_state(bad)
		_check(Run.new(path).load_save() == ERR_FILE_CORRUPT, "refused leg value " + str(bad.leg))
	_remove(path)

func _write_state(state: Dictionary) -> void:
	_remove(path)
	Run.Store.new(path, "bragor", "Bragor R01").write(state)

func _income_rule() -> void:
	var tracker := MasteryTracker.new()
	var rules := AshSoulRules.new()
	rules.spawn(Vector3.ZERO, 3, 0, 0, false, true)
	rules.spawn(Vector3.ZERO, 5, 0)
	tracker.observe_souls(rules.souls, 1)
	var tick := 0
	var pressed := true
	while not rules.souls.is_empty() and tick < 200:
		rules.step(tick, Vector3.ZERO, pressed, false, true)
		tracker.observe_souls(rules.souls, 1)
		pressed = false
		tick += 1
	_check(tracker.souls_absorbed == 2 and tracker.absorbed_base_value == 5,
		"a NO_CINDER soul is absorbed but adds nothing to Cinder income")

# ---- rules later chapters use (decoy, answering wave, own condition, failed save) ------------------------

func _framework_rules() -> void:
	var run := Run.new(path)
	_check(run.start_new() and Leg.complete(run), "finished leg for a quiet arena")
	await _open(run)
	var plan := Leg.Plan.new()
	var condition := [false]
	var decoy := Leg.Use.new()
	decoy.at = Vector3(3, 0, 0)
	decoy.required = false
	decoy.foes = [[GRUNT, Vector3(6, 0, -3)]]
	var true_use := Leg.Use.new()
	true_use.at = Vector3(-3, 0, 0)
	var first := Leg.Step.new()
	first.uses = [decoy, true_use]
	first.after = [[GRUNT, Vector3(-6, 0, -3)]]
	first.until = func() -> bool: return condition[0]
	first.gate = Vector3(0, 0, 3)
	first.gate_width = 2.0
	first.hint = "first"
	var second := Leg.Step.new()
	second.goal = Rect2(10, 10, 1, 1)
	var third := Leg.Step.new()
	third.wake = Rect2(-1, -1, 2, 2)
	third.foes = [[GRUNT, Vector3(0, 0, -4)]]
	plan.steps = [first, second, third]
	plan.beyond = Rect2(20, 20, 1, 1)
	var stub := StubRun.new()
	var leg := Leg.new(arena, stub, plan)
	var lefts := [0]
	leg.left.connect(func() -> void: lefts[0] += 1)
	var holder := leg.build(arena)
	leg.start()
	_check(leg.gates[0].collision_layer != 0, "the step's gate starts shut")
	leg.advance(0.1, Vector3(3, 0, 0), true)
	_check(leg.foes().size() == 1 and leg.used(0) and stub.leg == 0, "a decoy calls its wave and counts for nothing")
	leg.advance(0.1, Vector3(-3, 0, 0), true)
	_check(not leg.used(1), "no second pull while a wave stands")
	_fell(leg)
	leg.advance(0.1, Vector3(-3, 0, 0), true)
	_check(leg.used(1) and leg.foes().size() == 1, "the last required pull calls the answering wave")
	_fell(leg)
	leg.advance(0.1, Vector3.ZERO, false)
	_check(stub.leg == 0, "the chapter's own condition holds the step")
	condition[0] = true
	stub.refuse = 1
	leg.advance(0.1, Vector3.ZERO, false)
	_check(stub.leg == 0 and leg.gates[0].collision_layer != 0
		and leg.advance(0.1, Vector3.ZERO, false).begins_with("SAVE FAILED"), "a failed save keeps the gate shut")
	leg.advance(2.0, Vector3.ZERO, false)
	_check(stub.leg == 1 and leg.gates[0].collision_layer == 0, "the retried save opens it")
	leg.advance(0.1, Vector3(10.5, 0, 10.5), false)
	_check(stub.leg == 2, "a quiet step clears at its goal")
	leg.advance(0.1, Vector3(5, 0, 5), false)
	_check(leg.foes().is_empty() and stub.leg == 2, "a held step waits for Kane to enter it")
	leg.advance(0.1, Vector3.ZERO, false)
	var body: Node3D = leg.foes()[0]
	_check(body.has_meta(AshSoulRules.NO_CINDER) and leg.owns(body), "a leg body is owned and flagged")
	body.global_position = Vector3(9, -30, 9)
	leg.recover(body)
	_check(body.global_position.is_equal_approx(Vector3(0, 0, -4)), "a fallen body goes home")
	_check(leg.skip() and stub.leg == 3 and leg.foes().is_empty() and arena.grunts.is_empty()
		and not body.has_meta(AshSoulRules.NO_CINDER), "skip() stands the step down and clears the leg")
	leg.advance(0.1, Vector3(20.5, 0, 20.5), false)
	_check(lefts[0] == 0, "a skipped leg is not walked out of")
	holder.queue_free()
	await _close()

## Contract shortcut: the body is marked dead and handed to the leg as the arena would.
func _fell(leg: Leg) -> void:
	for body: Node in leg.foes():
		body.state = AshGrunt.State.DEAD
		_check(leg.note_death(body).accepted, "an owned death is accepted")
		arena.despawn_enemy(body)

# ---- the drop rams ------------------------------------------------------------

func _ram_counterplay() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run for the rams")
	await _open(run)
	var ram: Node = route.leg.hazards[0][0]
	await _walk(Vector3(0, 0, Road.CHANNELS[0]), 0.3, 240)
	var hp: float = arena.player.health
	await _frames(150)
	_check(arena.player.health < hp, "standing in the channel is struck")
	hp = arena.player.health
	await _walk(Vector3(0, 0, Road.CHANNELS[0] + 1.75), 0.15, 120)
	await _until(func() -> bool: return ram._phase != HOT, 60)
	await _until(func() -> bool: return ram._phase == HOT, 200)
	bot.steer(Vector3.FORWARD)
	_tap(KEY_F)
	await _frames(20)
	await _walk(Vector3(0, 0, Road.CHANNELS[0] - 2.2), 0.3, 120)
	_check(arena.player.health == hp and arena.player.motor.global_position.z < Road.CHANNELS[0] - 1.2,
		"a dodge carries Kane through a falling ram unhurt")
	await _close()

# ---- the whole road -----------------------------------------------------------

func _walk_the_leg() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run to walk")
	await _open(run)
	_check(arena.player.active_weapon().id == &"katana" and arena.player._slot_count() == 1, "only Vesper")
	_check(arena.player.motor.global_position.z > 58.0 and route.run.local_checkpoint() == "M6_LEG1"
		and route.subs.line().is_empty() and route.leg.gates[1].collision_layer != 0
		and route.leg.gates[2].collision_layer != 0 and not route._objective.text.is_empty(),
		"the run opens on the road: gates shut, opening words held, a hint up")
	damaged = 0.0
	income = MasteryTracker.new()
	var observe := func() -> void:
		if is_instance_valid(arena) and arena.souls != null:
			income.observe_souls(arena.souls.rules.souls, arena.grunts.size())
	physics_frame.connect(observe)
	var started := Engine.get_physics_frames()
	var hp: float = arena.player.health

	# 1. casting channels
	for i: int in Road.CHANNELS.size():
		var z: float = Road.CHANNELS[i]
		var ram: Node = route.leg.hazards[0][i]
		await _walk(Vector3(0, 0, z + 1.8), 0.2, 240)
		await _until(func() -> bool: return ram._phase == HOT, 240)
		await _until(func() -> bool: return ram._phase == COOL, 60)
		await _walk(Vector3(0, 0, z - 2.0), 0.3, 120)
	await _walk(Vector3(0, 0, 45.0), 0.4, 120)
	_check(arena.player.health == hp, "reading each ram crosses both channels unhurt")
	_check(route.run.leg == 1 and route.run.local_checkpoint() == "M6_LEG2" and Run.new(path).load_save() == OK,
		"crossing saves the first checkpoint")
	var first := Engine.get_physics_frames()

	# 2. casting floor
	await _walk(Vector3(0, 0, 40.0), 0.4, 200)
	_check(route.leg.foes().size() == 4 and route.leg.gates[1].collision_layer != 0, "the floor's watch wakes behind a shut gate")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 2 and route.leg.gates[1].collision_layer == 0,
		"the watch falls to Vesper and the gate opens (hp %.0f)" % arena.player.health)
	await _absorb()
	var second := Engine.get_physics_frames()

	# 3. release sluice, east lever first
	await _walk(Vector3(4.9, 0, 12.0), 0.35, 600)
	# What two loosed bolts leave behind once both have landed.
	arena.director.reserved_threats = 2
	await _frames(2)
	_check(arena.director.reserved_threats == 0, "spent caster shots give their attack turns back")
	await _interact()
	_check(route.leg.used(1) and route.leg.foes().size() == 2, "the east lever calls its part of the watch")
	await _interact()
	_check(route.leg.foes().size() == 2 and not route.leg.used(0), "a pulled lever calls nothing more")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 2 and route.leg.gates[2].collision_layer != 0,
		"one lever does not open the gate")
	await _walk(Vector3(-4.9, 0, 16.0), 0.35, 600)
	_check(route._objective.text.contains(AshCampaignInteract.label()) and route._objective.text.contains("release lever"),
		"the second lever offers its pull")
	await _interact()
	_check(route.leg.used(0) and route.leg.foes().size() == 2, "the west lever calls the rest")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 3 and route.leg.gates[2].collision_layer == 0,
		"both releases and their watch open the foundry gate (hp %.0f)" % arena.player.health)
	await _absorb()
	await _walk(Vector3(0, 0, 2.5), 0.4, 600)
	var ended := Engine.get_physics_frames()
	_check(route.run.local_checkpoint() == "M6_ENTRY" and route.run.rooms == 0
		and route.subs.line() == String(Story.lines(&"entry")[0].text), "past the last gate the chapter opens as before")
	physics_frame.disconnect(observe)
	_check(income.souls_absorbed > 0 and income.absorbed_base_value == 0,
		"leg souls were absorbed (%d) and would pay no Cinders (%d)" % [income.souls_absorbed, income.absorbed_base_value])
	_check(route.unique_kills() == 8, "the leg's eight bodies count as kills: %d" % route.unique_kills())
	await _walk(Vector3(0, 0, -6.0), 0.5, 600)
	_check(route._active == 0 and route._living.size() == 2, "the first foundry room wakes as before")
	print("REQUIRED_LEG_BOT_SECONDS total=%.1f channels=%.1f floor=%.1f sluice=%.1f damage_taken=%.0f" % [
		(ended - started) / 60.0, (first - started) / 60.0, (second - first) / 60.0, (ended - second) / 60.0, damaged])
	await _close()

# ---- death, retry, cold load --------------------------------------------------

func _retry_and_cold_load() -> void:
	var run := Run.new(path)
	_check(run.start_new() and run.accept_leg(0), "fixture at the casting floor")
	await _open(run)
	_check(absf(arena.player.motor.global_position.z - 44.0) < 0.3 and route.leg.foes().is_empty()
		and not route.leg.hazards[0][0].is_physics_processing(), "the second checkpoint places Kane past stilled channels")
	await _walk(Vector3(0, 0, 40.0), 0.4, 200)
	for i: int in 3000:
		if route.leg.foes().size() < 4:
			break
		_bot_step()
		await physics_frame
	bot.release()
	_check(route.leg.foes().size() < 4, "at least one body fell before the death")
	arena.player.receive_enemy_attack({"damage": 9999.0, "attacker_position": arena.player.motor.global_position + Vector3.RIGHT,
		"attacker_id": -1, "unblockable": true, "attack": "test"})
	await _frames(20)
	_check(arena.player.is_dead() and route.run.leg == 1 and arena._last_summary.get("checkpoint") == "M6_LEG2"
		and String(arena._last_summary.get("defeat_tip", "")).contains("shield"), "a death keeps the step and names it")
	arena.restart()
	await _frames(20)
	await _adopt(current_scene as Node3D)
	_check(not arena.player.is_dead() and absf(arena.player.motor.global_position.z - 44.0) < 0.3 and route.leg.foes().is_empty(),
		"Retry returns to the same checkpoint")
	await _walk(Vector3(0, 0, 40.0), 0.4, 200)
	_check(route.leg.foes().size() == 4 and arena.grunts.size() == 4, "the whole watch stands again")
	var body: Node3D = route.leg.foes()[1]
	var home: Vector3 = route.leg._living[body]
	body.global_position = Vector3(30, -30, 30)
	await _frames(2)
	_check(route.leg.owns(body) and body.global_position.distance_to(home) < 0.5, "a body that falls comes back")
	await _close()

	var cold := BragorChapter.peek()
	_check(cold.save_error == OK and cold.leg == 1, "cold load reads the step")
	await _open(cold)
	_check(absf(arena.player.motor.global_position.z - 44.0) < 0.3 and route.leg.foes().is_empty(), "cold load at step two")
	await _close()
	cold = BragorChapter.peek()
	_check(cold.accept_leg(1), "fixture at the sluice")
	await _open(BragorChapter.peek())
	_check(absf(arena.player.motor.global_position.z - 23.0) < 0.3 and route.leg.gates[1].collision_layer == 0
		and route.leg.gates[2].collision_layer != 0 and not route.leg.used(0) and not route.leg.used(1),
		"cold load at step three: levers unpulled")
	await _close()

func _old_saves_live() -> void:
	_write_state({"rooms": 1, "mark_seen": false, "seal": false, "ending_pending": false, "ending_ack": false,
		"chapter_complete": false, "credited": {"sentry": true, "smith": true}})
	var old := BragorChapter.peek()
	await _open(old)
	_check(old.save_error == OK and old.local_checkpoint() == "M6_PRESS" and absf(arena.player.motor.global_position.z + 16.0) < 0.3
		and route.leg.foes().is_empty() and route.leg.gates[2].collision_layer == 0,
		"a mid-chapter save from before the road resumes where it was")
	await _close()

# ---- driving ------------------------------------------------------------------

func _open(run: Run) -> void:
	BragorChapter.run = run
	PlaytestSession.fixed_seed = 19
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	CampaignBook.chapter = BragorChapter.ID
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

func _close() -> void:
	bot.release()
	paused = false
	arena.queue_free()
	await _frames(4)
	BragorChapter.reset()
	BragorChapter.save_path = path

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

func _bot_step() -> void:
	room.enemies = arena.grunts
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
