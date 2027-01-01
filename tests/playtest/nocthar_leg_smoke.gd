extends SmokeBase
## Chapter VII's required leg (campaign/nocthar/leg/lamp_street.gd): its save rules, and all three steps of the lamp
## street walked in the real vault with real input and only Vesper, then death, retry, cold load and an old save.
## Times printed are a scripted bot's, not a player's.

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Route := preload("res://game/campaign/nocthar/route/vault_route.gd")
const Street := preload("res://game/campaign/nocthar/leg/lamp_street.gd")
const Lamp := preload("res://game/campaign/nocthar/art/street_lamp.gd")
const Run := preload("res://game/campaign/nocthar/logic/run.gd")
const Floor := preload("res://game/campaign/nocthar/route/vault_floor.gd")
const Plan := preload("res://game/campaign/nocthar/logic/vault_plan.gd")
const Story := preload("res://game/campaign/nocthar/story/nocthar_story.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const MAP := preload("res://game/campaign/nocthar/route/vault.tscn")
const SPAWNS := [61.0, 43.0, 23.0]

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
## Reads the live souls the way the arena does for Cinder income, to prove the leg's souls could not pay.
var income := MasteryTracker.new()

func _run() -> void:
	IsolatedUserConfig.begin("nocthar_leg")
	InputSettings.reset_to_defaults()
	_check(WeaponRegistry.save_loadout([&"katana"]), "isolated one-slot Vesper fixture")
	old_path = NoctharChapter.save_path
	path = "user://nocthar-leg-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	NoctharChapter.save_path = path
	_save_rules()
	await _lamp_follows_the_seed()
	await _walk_the_leg()
	for step: int in Leg.STEPS:
		await _retry_and_cold_load(step)
	await _old_save_lives()
	NoctharChapter.reset()
	NoctharChapter.save_path = old_path
	_remove(path)
	IsolatedUserConfig.end()
	room.free()
	_finish("NOCTHAR_LEG_SMOKE")

# ---- the save -----------------------------------------------------------------

func _save_rules() -> void:
	var run := Run.new(path)
	_check(run.start_new() and run.leg == 0 and run.local_checkpoint() == "M9_LEG1"
		and Run.checkpoint_name("M9_LEG2") == "Column alley", "a new run starts on the lamp street")
	_check(not run.accept_leg(1) and run.accept_leg(0) and not run.accept_leg(0) and run.local_checkpoint() == "M9_LEG2",
		"steps are accepted once and in order")
	var cold := Run.new(path)
	_check(cold.load_save() == OK and cold.leg == 1, "a cold load keeps the cleared step")
	_check(Leg.complete(cold) and cold.leg == 3 and cold.local_checkpoint() == "M9_LAMP", "complete() saves all three")
	_check(cold.start_new() and cold.leg == 0, "a replay walks the street again")
	_check(cold.read_lamp() and cold.leg == 3 and Run.new(path).load_save() == OK,
		"a room credit inside the vault puts the street behind")

	var base := {"rooms": 0, "balcony": false, "seal": false, "ending_pending": false, "ending_ack": false,
		"chapter_complete": false}
	var mid := base.merged({"rooms": 2}, true)
	var ended := base.merged({"rooms": 4, "seal": true, "chapter_complete": true, "ending_ack": true}, true)
	for row: Array in [[base, 0, "fresh"], [mid, 3, "mid-chapter"], [ended, 3, "chapter finished"]]:
		_write_state(row[0])
		var before := FileAccess.get_sha256(path)
		var old := Run.new(path)
		_check(old.load_save() == OK and old.leg == row[1] and FileAccess.get_sha256(path) == before,
			"a save from before the street loads without error, leg %d: %s" % [row[1], row[2]])
	for bad: Dictionary in [base.merged({"leg": 4}), base.merged({"leg": -1}), base.merged({"leg": "1"}),
			mid.merged({"leg": 1})]:
		_write_state(bad)
		_check(Run.new(path).load_save() == ERR_FILE_CORRUPT, "refused leg value " + str(bad.leg))
	_remove(path)

func _write_state(state: Dictionary) -> void:
	_remove(path)
	Run.Store.new(path, "nocthar", "Nocthar R01").write(state)

# ---- the true lamp ------------------------------------------------------------

func _lamp_follows_the_seed() -> void:
	var seen := {}
	for value: int in 24:
		PlaytestSession.fixed_seed = value
		var lamp: int = Street.true_lamp()
		_check(lamp == Street.true_lamp(), "seed %d always names the same lamp" % value)
		seen[lamp] = true
	_check(seen.size() == Street.DARK_LAMPS.size(), "the seeds reach all three lamps: " + str(seen.keys()))

	var run := Run.new(path)
	_check(run.start_new(), "fresh run for the lamps")
	for value: int in [0, 1, 2, 3, 4, 5]:
		await _open(run, value)
		_check(_heels() == [Street.true_lamp()] and route.leg.plan.steps[0].uses[_heels()[0]].required,
			"seed %d builds one heel, under the required lamp" % value)
		var called := 0
		for use: Leg.Use in route.leg.plan.steps[0].uses:
			called += use.foes.size()
		_check(called == 4, "both wrong lamps still call their watch")
		await _close()
		run = Run.new(path)
		run.load_save()

	NoctharChapter.lamp_seed = -1
	await _open(run, -1)
	var drawn := _heels()
	arena.restart()
	await _frames(20)
	await _adopt(current_scene as Node3D)
	_check(drawn.size() == 1 and _heels() == drawn, "an unseeded run keeps its lamp through Retry: %s" % str(drawn))
	await _close()

## The indices of the dark lamps that carry a heel.
func _heels() -> Array:
	return range(Street.DARK_LAMPS.size()).filter(func(i: int) -> bool:
		return route.leg.props[0][i].get("kind") == Lamp.Kind.HEEL)

# ---- the whole street ---------------------------------------------------------

func _walk_the_leg() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run to walk")
	await _open(run)
	_check(arena.player.active_weapon().id == &"katana" and arena.player._slot_count() == 1, "only Vesper")
	_check(arena.player.motor.global_position.z > 58.0 and route.run.local_checkpoint() == "M9_LEG1"
		and _shut(0) and _shut(1) and _shut(2) and not route._hint.text.is_empty() and route.subs.line().is_empty(),
		"the run opens on the street: gates shut, opening words held, a hint up")
	damaged = 0.0
	income = MasteryTracker.new()
	var observe := func() -> void:
		if is_instance_valid(arena) and arena.souls != null:
			income.observe_souls(arena.souls.rules.souls, arena.grunts.size())
	physics_frame.connect(observe)
	var started := Engine.get_physics_frames()

	# 1. dark lamps: one wrong read first
	var wrong := _wrong_lamp()
	await _walk(_before(Street.DARK_LAMPS[wrong]), 0.3, 600)
	_check(route._hint.text.contains(AshCampaignInteract.label()) and route._hint.text.contains("Light this lamp"),
		"a dark lamp offers itself: " + route._hint.text)
	var hp: float = arena.player.health
	await _interact()
	_check(route.leg.foes().size() == 2 and route.leg.used(wrong) and route.run.leg == 0 and arena.player.health == hp
		and _energy(0, wrong) == 0.0, "a wrong lamp only calls two grunts and stays cold")
	await _interact()
	_check(route.leg.foes().size() == 2, "nothing more can be pulled while they stand")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 0 and _shut(0), "beating them opens nothing")
	await _absorb()
	await _walk(_before(Street.DARK_LAMPS[Street.true_lamp()]), 0.3, 600)
	await _interact()
	_check(route.run.leg == 1 and route.run.local_checkpoint() == "M9_LEG2" and not _shut(0) and route.leg.foes().is_empty()
		and _energy(0, Street.true_lamp()) > 0.0 and Run.new(path).load_save() == OK,
		"the lamp with the heel opens the first gate and saves")
	var first := Engine.get_physics_frames()
	var hurt_one := damaged

	# 2. column alley
	await _walk(Vector3(0, 0, 44.0), 0.5, 600)
	await _walk(Vector3(0, 0, 36.5), 0.4, 600)
	_check(route.leg.foes().size() == 2 and _shut(1), "the spear and the caster hold the alley")
	await _fight(8000)
	_check(not arena.player.is_dead() and route.run.leg == 2 and not _shut(1),
		"they fall to Vesper and the gate opens (hp %.0f)" % arena.player.health)
	await _absorb()
	var second := Engine.get_physics_frames()
	var hurt_two := damaged - hurt_one

	# 3. lamp square
	await _walk(Vector3(0, 0, 23.0), 0.6, 600)
	await _walk(Vector3(0, 0, 18.5), 0.4, 600)
	_check(route.leg.foes().size() == 3 and _shut(2), "the square's first wave wakes behind a shut gate")
	await _fight(9000)
	await _absorb()
	await _walk(Vector3(0, 0, 22.0), 0.5, 600)
	_check(not arena.player.is_dead() and route.run.leg == 2 and _shut(2) and route._hint.text.contains("0/3"),
		"the first wave falls and the lamps still hold the gate: " + route._hint.text)
	for i: int in [1, 2, 0]:
		await _walk(_before(Street.SQUARE_LAMPS[i]), 0.35, 600)
		_check(route.leg.foes().is_empty(), "no second wave before the third lamp (%d)" % i)
		await _interact()
		_check(route.leg.used(i) and _energy(2, i) > 0.0, "lamp %d lights" % i)
	_check(route.leg.foes().size() == 3 and route.run.leg == 2, "the third lamp calls the second wave")
	await _fight(9000)
	_check(not arena.player.is_dead() and route.run.leg == 3 and not _shut(2),
		"both waves and three lamps open the hall gate (hp %.0f)" % arena.player.health)
	await _absorb()
	var hurt_three := damaged - hurt_one - hurt_two
	await _walk(Vector3(0, 0, 12.0), 0.5, 600) # down the middle, clear of the lamp posts
	await _walk(Vector3(0, 0, 2.5), 0.4, 900)
	var ended := Engine.get_physics_frames()
	_check(route.run.local_checkpoint() == "M9_LAMP" and route.run.rooms == 0 and route.subs.line().is_empty(),
		"past the last gate the chapter is at its own entry")
	physics_frame.disconnect(observe)
	_check(income.souls_absorbed > 0 and income.absorbed_base_value == 0,
		"leg souls were absorbed (%d) and would pay no Cinders (%d)" % [income.souls_absorbed, income.absorbed_base_value])
	_check(route.unique_kills() == 10, "two called guards and the eight on the road count as kills: %d" % route.unique_kills())
	await _walk(Plan.LAMP_HALL, 0.54, 600)
	_check(route.subs.line() == String(Story.lines(&"lamp")[0].text), "the chapter's opening words come in the lamp hall")
	await _interact()
	_check(route.run.rooms == 1 and route.run.leg == 3, "the first lamp inspection works as before")
	print("NOCTHAR_LEG_BOT_SECONDS total=%.1f lamps=%.1f alley=%.1f square=%.1f damage_taken=%.0f (%.0f/%.0f/%.0f)" % [
		(ended - started) / 60.0, (first - started) / 60.0, (second - first) / 60.0, (ended - second) / 60.0,
		damaged, hurt_one, hurt_two, hurt_three])
	await _close()

# ---- death, retry, cold load --------------------------------------------------

func _retry_and_cold_load(step: int) -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh fixture")
	for done: int in step:
		_check(run.accept_leg(done), "fixture past step %d" % done)
	await _open(run)
	var id := "M9_LEG%d" % (step + 1)
	_check(_at_step(step) and route.run.local_checkpoint() == id, id + " places Kane on the step")
	var wave := await _start_step(step)
	if step == 2:
		await _fight(9000)
		await _walk(_before(Street.SQUARE_LAMPS[0]), 0.35, 600)
		await _interact()
		_check(route.leg.used(0) and _energy(2, 0) > 0.0, "one lamp lit before the death")
	else:
		for i: int in 3000:
			if route.leg.foes().size() < wave:
				break
			_bot_step()
			await physics_frame
		bot.release()
		_check(route.leg.foes().size() < wave, "at least one body fell before the death")
	arena.player.receive_enemy_attack({"damage": 9999.0, "attacker_position": arena.player.motor.global_position + Vector3.RIGHT,
		"attacker_id": -1, "unblockable": true, "attack": "test"})
	await _frames(20)
	_check(arena.player.is_dead() and route.run.leg == step and arena._last_summary.get("checkpoint") == id
		and arena._last_summary.get("defeat_tip") == route.leg.plan.steps[step].defeat_tip, id + " survives a death and names it")
	arena.restart()
	await _frames(20)
	await _adopt(current_scene as Node3D)
	_check(not arena.player.is_dead() and _at_step(step) and route.leg.foes().is_empty() and not route.leg.used(0)
		and not route.leg.used(1) and not route.leg.used(2), id + " retries the same step, unpulled")
	if step == 2:
		_check(_energy(2, 0) == 0.0, "the lamp lit before the death is dark again")
	_check(await _start_step(step) == wave and arena.grunts.size() == wave, id + " stands its whole wave again")
	var body: Node3D = route.leg.foes()[0]
	var home: Vector3 = route.leg._living[body]
	body.global_position = Vector3(30, -30, 30)
	await _frames(2)
	_check(route.leg.owns(body) and body.global_position.distance_to(home) < 0.6, "a body that falls comes back")
	await _close()

	var cold := NoctharChapter.peek()
	_check(cold.save_error == OK and cold.leg == step, "cold load reads " + id)
	await _open(cold)
	_check(_at_step(step) and route.leg.foes().is_empty() and _shut(step), "cold load at " + id)
	for done: int in step:
		_check(not _shut(done), "gate %d stays open" % done)
	if step > 0:
		_check(_energy(0, Street.true_lamp()) > 0.0 and _energy(0, _wrong_lamp()) == 0.0,
			"the true lamp is still lit after a cold load")
	await _close()

## Wakes the step's first wave as a player would and returns its size.
func _start_step(step: int) -> int:
	match step:
		0:
			await _walk(_before(Street.DARK_LAMPS[_wrong_lamp()]), 0.3, 600)
			await _interact()
		1:
			await _walk(Vector3(0, 0, 36.5), 0.4, 600)
		2:
			await _walk(Vector3(0, 0, 18.5), 0.4, 600)
	var expected := 3 if step == 2 else 2
	_check(route.leg.foes().size() == expected, "step %d wakes %d bodies" % [step + 1, expected])
	return expected

func _old_save_lives() -> void:
	_write_state({"rooms": 2, "balcony": false, "seal": false, "ending_pending": false, "ending_ack": false,
		"chapter_complete": false})
	var old := NoctharChapter.peek()
	await _open(old)
	_check(old.save_error == OK and old.local_checkpoint() == "M9_LIFT"
		and absf(arena.player.motor.global_position.z - Floor.CP[2].z) < 0.3
		and route.leg.foes().is_empty() and not _shut(0) and not _shut(2), "a mid-chapter save from before the street resumes")
	await _close()

# ---- driving ------------------------------------------------------------------

func _wrong_lamp() -> int:
	return (Street.true_lamp() + 1) % Street.DARK_LAMPS.size()

func _before(lamp: Vector3) -> Vector3:
	return lamp + Vector3(0, 0, 1.4)

func _shut(index: int) -> bool:
	return route.leg.gates[index].collision_layer != 0

func _energy(step: int, index: int) -> float:
	return (route.leg.props[step][index].get("_light") as OmniLight3D).light_energy

func _at_step(step: int) -> bool:
	return absf(arena.player.motor.global_position.z - SPAWNS[step]) < 0.3

func _open(run: Run, seed_value: int = 19) -> void:
	NoctharChapter.run = run
	PlaytestSession.fixed_seed = seed_value
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	CampaignBook.chapter = NoctharChapter.ID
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
	NoctharChapter.reset()
	NoctharChapter.save_path = path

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
	await _until(func() -> bool: return arena.player.motor.is_on_floor() and arena.player.is_neutral(), 120)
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
