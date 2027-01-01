extends SmokeBase
## Chapter V's required leg (campaign/nerissa/leg/tide_wharf.gd): its save rules and all three tide-wharf steps walked
## in the real lake map with real input and only Vesper, then death, retry, cold loads and older saves.
## Times and damage printed are a scripted bot's, not a player's.

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Route := preload("res://game/campaign/nerissa/route/lake_route.gd")
const Road := preload("res://game/campaign/nerissa/leg/tide_wharf.gd")
const Run := preload("res://game/campaign/nerissa/logic/run.gd")
const Story := preload("res://game/campaign/nerissa/story/nerissa_story.gd")
const Floor := preload("res://game/campaign/nerissa/route/lake_floor.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const MAP := preload("res://game/campaign/nerissa/route/lake.tscn")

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
## Reads the live souls the way the arena does for Cinder income. Campaign runs bank none today, so the arena's own
## tracker is idle here; this one proves the leg's souls could not pay even if they did.
var income := MasteryTracker.new()

func _run() -> void:
	IsolatedUserConfig.begin("nerissa_leg")
	InputSettings.reset_to_defaults()
	old_path = NerissaChapter.save_path
	path = "user://nerissa-leg-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	NerissaChapter.save_path = path
	_save_rules()
	await _walk_the_leg()
	await _retry_and_cold_load()
	await _old_saves_live()
	NerissaChapter.reset()
	NerissaChapter.save_path = old_path
	_remove(path)
	IsolatedUserConfig.end()
	room.free()
	_finish("NERISSA_LEG_SMOKE")

# ---- the save -----------------------------------------------------------------

func _save_rules() -> void:
	var run := Run.new(path)
	_check(run.start_new() and run.leg == 0 and run.local_checkpoint() == "M7_LEG1"
		and Run.checkpoint_name("M7_LEG2") == "Winch wharf" and Run.checkpoint_name("M7_SHORE") == "Black shore",
		"a new run starts on the tide wharf")
	_check(not run.accept_leg(1) and run.accept_leg(0) and not run.accept_leg(0) and run.local_checkpoint() == "M7_LEG2",
		"steps are accepted once and in order")
	var cold := Run.new(path)
	_check(cold.load_save() == OK and cold.leg == 1, "a cold load keeps the cleared step")
	_check(Leg.complete(cold) and cold.leg == 3 and cold.local_checkpoint() == "M7_SHORE", "complete() saves all three")
	_check(cold.start_new() and cold.leg == 0, "a replay walks the wharf again")
	_check(cold.reach_tower() and cold.leg == 3 and cold.clear_archer() and cold.subdue() and cold.finish_ending()
		and cold.leg == 3, "every write past the shore puts the wharf behind")
	_check(cold.start_new() and cold.leg == 0 and cold.seal and cold.ending_ack, "a replay keeps the seal")

	var base := {"rooms": 0, "seal": false, "ending_ack": false, "ending_pending": false, "chapter_complete": false}
	var tower := base.merged({"rooms": 1}, true)
	var mirror := base.merged({"rooms": 2}, true)
	var ended := mirror.merged({"seal": true, "chapter_complete": true, "ending_ack": true}, true)
	for row: Array in [[base, 0, "on the shore"], [tower, 3, "at the tower"], [mirror, 3, "at the mirror"],
			[ended, 3, "chapter finished"]]:
		_write_state(row[0])
		var before := FileAccess.get_sha256(path)
		var old := Run.new(path)
		_check(old.load_save() == OK and old.leg == row[1] and FileAccess.get_sha256(path) == before,
			"a save from before the wharf loads without error, leg %d: %s" % [row[1], row[2]])
	for bad: Dictionary in [base.merged({"leg": 4}), base.merged({"leg": -1}), base.merged({"leg": "1"}),
			tower.merged({"leg": 1})]:
		_write_state(bad)
		_check(Run.new(path).load_save() == ERR_FILE_CORRUPT, "refused leg value " + str(bad.leg))
	_remove(path)

func _write_state(state: Dictionary) -> void:
	_remove(path)
	Run.Store.new(path, "nerissa", "Nerissa R01").write(state)

# ---- the whole wharf ----------------------------------------------------------

func _walk_the_leg() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run to walk")
	await _open(run)
	_check(arena.player.active_weapon().id == &"katana" and arena.player._slot_count() == 1, "only Vesper")
	_check(arena.player.motor.global_position.z > 58.0 and route.run.local_checkpoint() == "M7_LEG1"
		and route.subs.line().is_empty() and route.leg.gates[0].collision_layer != 0
		and route.leg.gates[1].collision_layer != 0 and route.leg.gates[2].collision_layer != 0
		and not route._hint.text.is_empty(), "the run opens on the pier: gates shut, opening words held, a hint up")
	_check(route.companion.global_position.distance_to(arena.player.motor.global_position) < 3.0, "the ally starts at Kane's side")
	damaged = 0.0
	income = MasteryTracker.new()
	var observe := func() -> void:
		if is_instance_valid(arena) and arena.souls != null:
			income.observe_souls(arena.souls.rules.souls, arena.grunts.size())
	physics_frame.connect(observe)
	var started := Engine.get_physics_frames()

	# 1. broken pier
	await _walk(Vector3(0, 0, 54.0), 0.4, 300)
	_check(route.leg.foes().size() == 3 and route.leg.gates[0].collision_layer != 0, "the pier's watch wakes behind a shut gate")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 1 and route.run.local_checkpoint() == "M7_LEG2"
		and route.leg.gates[0].collision_layer == 0 and Run.new(path).load_save() == OK,
		"the pier falls to Vesper and saves the first checkpoint (hp %.0f)" % arena.player.health)
	await _absorb()
	var first := Engine.get_physics_frames()
	var damage_pier := damaged

	# 2. winch wharf, east winch first
	await _walk(Vector3(0, 0, 40.0), 0.6, 600)
	await _walk(Vector3(4.9, 0, 26.0), 0.35, 600)
	_check(route._hint.text.contains(AshCampaignInteract.label()) and route._hint.text.contains("winch"),
		"the winch offers its turn")
	await _interact()
	_check(route.leg.used(1) and route.leg.foes().size() == 2, "the east winch calls its part of the watch")
	await _interact()
	_check(route.leg.foes().size() == 2 and not route.leg.used(0), "a turned winch calls nothing more")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 1 and route.leg.gates[1].collision_layer != 0,
		"one winch does not open the quay gate")
	await _walk(Vector3(-4.9, 0, 31.0), 0.35, 600)
	await _interact()
	_check(route.leg.used(0) and route.leg.foes().size() == 2, "the west winch calls the rest")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 2 and route.leg.gates[1].collision_layer == 0,
		"both winches and their watch open the quay gate (hp %.0f)" % arena.player.health)
	await _absorb()
	var second := Engine.get_physics_frames()
	var damage_wharf := damaged - damage_pier

	# 3. levee gate
	await _walk(Vector3(0, 0, 19.0), 0.6, 600)
	await _walk(Vector3(0, 0, 15.5), 0.4, 300)
	_check(route.leg.foes().size() == 3 and route.leg.gates[2].collision_layer != 0, "the levee watch wakes behind a shut gate")
	await _fight(12000)
	_check(not arena.player.is_dead() and route.run.leg == 3 and route.leg.gates[2].collision_layer == 0,
		"the captain and his men fall and the levee opens (hp %.0f)" % arena.player.health)
	await _absorb()
	_check(route.run.rooms == 0 and route.echo.recorded == 0 and route.subs.line().is_empty(),
		"the wharf's fighting leaves the shore's echo unrehearsed")
	await _walk(Vector3(0, 0, 2.5), 0.4, 600)
	var ended := Engine.get_physics_frames()
	_check(route.run.local_checkpoint() == "M7_SHORE" and route.run.rooms == 0
		and route.subs.line() == String(Story.lines(&"shore")[0].text), "past the levee the chapter opens as before")
	physics_frame.disconnect(observe)
	_check(income.souls_absorbed > 0 and income.absorbed_base_value == 0,
		"leg souls were absorbed (%d) and would pay no Cinders (%d)" % [income.souls_absorbed, income.absorbed_base_value])
	_check(route.unique_kills() == 10, "the leg's ten bodies count as kills: %d" % route.unique_kills())
	await _walk(Vector3(0, 0, -12.0), 0.5, 600)
	await _walk(Vector3(0, 0, -15.5), 0.5, 600)
	_check(route.run.rooms == 1 and is_instance_valid(route.archer), "the tower checkpoint and archer follow as before")
	print("NERISSA_LEG_BOT_SECONDS total=%.1f pier=%.1f wharf=%.1f levee=%.1f damage_taken=%.0f (pier=%.0f wharf=%.0f levee=%.0f)" % [
		(ended - started) / 60.0, (first - started) / 60.0, (second - first) / 60.0, (ended - second) / 60.0,
		damaged, damage_pier, damage_wharf, damaged - damage_pier - damage_wharf])
	await _close()

# ---- death, retry, cold load --------------------------------------------------

func _retry_and_cold_load() -> void:
	var run := Run.new(path)
	_check(run.start_new() and run.accept_leg(0), "fixture at the winch wharf")
	await _open(run)
	_check(absf(arena.player.motor.global_position.z - 39.5) < 0.3 and route.leg.foes().is_empty()
		and route.leg.gates[0].collision_layer == 0, "the second checkpoint places Kane past the open pier gate")
	await _walk(Vector3(-4.9, 0, 31.0), 0.35, 600)
	await _interact()
	for i: int in 3000:
		if route.leg.foes().size() < 2:
			break
		_bot_step()
		await physics_frame
	bot.release()
	_check(route.leg.foes().size() < 2 and route.leg.used(0), "at least one body fell before the death")
	arena.player.receive_enemy_attack({"damage": 9999.0, "attacker_position": arena.player.motor.global_position + Vector3.RIGHT,
		"attacker_id": -1, "unblockable": true, "attack": "test"})
	await _frames(20)
	_check(arena.player.is_dead() and route.run.leg == 1 and arena._last_summary.get("checkpoint") == "M7_LEG2"
		and String(arena._last_summary.get("defeat_tip", "")).contains("caster"), "a death keeps the step and names it")
	arena.restart()
	await _frames(20)
	await _adopt(current_scene as Node3D)
	_check(not arena.player.is_dead() and absf(arena.player.motor.global_position.z - 39.5) < 0.3
		and route.leg.foes().is_empty() and not route.leg.used(0), "Retry returns to the same checkpoint, winch unturned")
	await _walk(Vector3(-4.9, 0, 31.0), 0.35, 600)
	await _interact()
	_check(route.leg.foes().size() == 2 and arena.grunts.size() == 2, "the winch's watch stands again")
	var body: Node3D = route.leg.foes()[0]
	var home: Vector3 = route.leg._living[body]
	body.global_position = Vector3(30, -30, 30)
	await _frames(2)
	_check(route.leg.owns(body) and body.global_position.distance_to(home) < 0.5, "a body that falls comes back")
	await _close()

	for step: int in 4:
		var fixture := Run.new(path)
		_check(fixture.start_new(), "fresh fixture for checkpoint %d" % step)
		for i: int in step:
			_check(fixture.accept_leg(i), "fixture clears step %d" % i)
		var cold := NerissaChapter.peek()
		var expected: Vector3 = Road.plan().steps[step].spawn if step < 3 else Floor.CP[0]
		_check(cold.save_error == OK and cold.leg == step, "cold load reads step %d" % step)
		await _open(cold)
		var foot: Vector3 = arena.player.motor.global_position
		var shut := true
		for gate: int in 3:
			shut = shut and (route.leg.gates[gate].collision_layer != 0) == (gate >= step)
		_check(Vector2(foot.x - expected.x, foot.z - expected.z).length() < 0.3 and route.leg.foes().is_empty() and shut
			and (step == 3 or not route.leg.used(0)),
			"cold load %s: Kane on the checkpoint, its gates right, nothing awake" % cold.local_checkpoint())
		await _close()

func _old_saves_live() -> void:
	for row: Array in [[1, "M7_TOWER"], [2, "M7_MIRROR"]]:
		_write_state({"rooms": row[0], "seal": false, "ending_ack": false, "ending_pending": false, "chapter_complete": false})
		var old := NerissaChapter.peek()
		await _open(old)
		var expected: Vector3 = Floor.CP[row[0]]
		var foot: Vector3 = arena.player.motor.global_position
		_check(old.save_error == OK and old.local_checkpoint() == row[1] and absf(foot.z - expected.z) < 0.3
			and route.leg.foes().is_empty() and route.leg.gates[2].collision_layer == 0,
			"a mid-chapter save from before the wharf resumes at %s" % row[1])
		await _close()

# ---- driving ------------------------------------------------------------------

func _open(run: Run) -> void:
	NerissaChapter.run = run
	PlaytestSession.fixed_seed = 19
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	CampaignBook.chapter = NerissaChapter.ID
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
	NerissaChapter.reset()
	NerissaChapter.save_path = path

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
