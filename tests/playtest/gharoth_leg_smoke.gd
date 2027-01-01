extends SmokeBase
## Chapter VI's required leg (campaign/gharoth/leg/supply_road.gd): its save rules, all three steps walked in the real
## grove with real input and only Vesper, death and cold loads on each step, and the chapter's rules behind it.
## Times and damage printed are a scripted bot's, not a player's.

const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Road := preload("res://game/campaign/gharoth/leg/supply_road.gd")
const Floor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const Run := preload("res://game/campaign/gharoth/logic/run.gd")
const S := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const MAP := preload("res://game/campaign/gharoth/route/grove.tscn")
const WEST := &"gate_w"
const EAST := &"gate_e"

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
## Reads the live souls the way the arena does for Cinder income.
var income := MasteryTracker.new()
var _dodge_rest := 0

func _run() -> void:
	IsolatedUserConfig.begin("gharoth_leg")
	InputSettings.reset_to_defaults()
	old_path = GharothChapter.save_path
	path = "user://gharoth-leg-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	GharothChapter.save_path = path
	_save_rules()
	await _walk_the_leg()
	await _retry_and_cold_load()
	await _old_saves_live()
	await _feeder_orders()
	GharothChapter.reset()
	GharothChapter.save_path = old_path
	_remove(path)
	IsolatedUserConfig.end()
	room.free()
	_finish("GHAROTH_LEG_SMOKE")

# ---- the save -----------------------------------------------------------------

func _save_rules() -> void:
	var run := Run.new(path)
	_check(run.start_new() and run.leg == 0 and run.local_checkpoint() == "M8_LEG1"
		and Run.checkpoint_name("M8_LEG2") == "Abandoned cart", "a new run starts on the supply road")
	_check(not run.accept_leg(1) and run.accept_leg(0) and not run.accept_leg(0) and run.local_checkpoint() == "M8_LEG2",
		"steps are accepted once and in order")
	var cold := Run.new(path)
	_check(cold.load_save() == OK and cold.leg == 1, "a cold load keeps the cleared step")
	_check(Leg.complete(cold) and cold.leg == 3 and cold.local_checkpoint() == "M8_BRANCH", "complete() saves all three")
	_check(cold.start_new() and cold.leg == 0, "a replay walks the road again")
	_check(cold.clear_demo() and cold.leg == 3, "a credit past the forked roots puts the road behind")

	var base := {"rooms": 0, "guard_bits": 0, "road": false, "seal": false, "ending_ack": false, "ending_pending": false,
		"chapter_complete": false}
	var second := base.merged({"rooms": 2, "guard_bits": 3, "road": true}, true)
	var ended := base.merged({"rooms": 3, "seal": true, "ending_ack": true, "chapter_complete": true}, true)
	for row: Array in [[base, 0, "fresh"], [second, 3, "on the supply road"], [ended, 3, "chapter finished"]]:
		_write_state(row[0])
		var before := FileAccess.get_sha256(path)
		var old := Run.new(path)
		_check(old.load_save() == OK and old.leg == row[1] and FileAccess.get_sha256(path) == before,
			"a save from before the road loads without error, leg %d: %s" % [row[1], row[2]])
	for bad: Dictionary in [base.merged({"leg": 4}), base.merged({"leg": -1}), base.merged({"leg": "1"}),
			second.merged({"leg": 1})]:
		_write_state(bad)
		_check(Run.new(path).load_save() == ERR_FILE_CORRUPT, "refused leg value " + str(bad.leg))
	_remove(path)

func _write_state(state: Dictionary) -> void:
	_remove(path)
	Run.Store.new(path, "gharoth", "Gharoth R01").write(state)

# ---- the whole road -----------------------------------------------------------

func _walk_the_leg() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run to walk")
	await _open(run)
	_check(arena.player.active_weapon().id == &"katana" and arena.player._slot_count() == 1, "only Vesper")
	_check(arena.player.motor.global_position.z > 58.0 and route.run.local_checkpoint() == "M8_LEG1"
		and route.leg.gates[0].collision_layer != 0 and route.leg.gates[2].collision_layer != 0
		and _knot_live(WEST) and _knot_live(EAST) and route._hint.text.ends_with("0/2"),
		"the run opens on the road: gates shut, two knots live, a counted hint up")
	_check(route.layout.get_node_or_null("Tangle") == null, "the old back wall is gone: the last gate stands there")
	_check(_no_receivers(route.leg._host) and _no_receivers(route.layout.family)
		and _no_receivers(route.layout.cart), "no civilian, cart or road prop can be struck")
	damaged = 0.0
	income = MasteryTracker.new()
	var observe := func() -> void:
		if is_instance_valid(arena) and arena.souls != null:
			income.observe_souls(arena.souls.rules.souls, arena.grunts.size())
	physics_frame.connect(observe)
	var started := Engine.get_physics_frames()

	# 1. the knotted gate: one knot under pressure, then the watch, then the other
	await _walk(Vector3(0, 0, 55.5), 0.4, 300)
	_check(route.leg.foes().size() == 3, "the watch wakes behind the knotted gate")
	await _cut_knot(WEST, 1200)
	_check(route.gate_cuts.has(WEST) and not _knot_live(WEST) and _knot_live(EAST) and not route.leg.foes().is_empty(),
		"the west knot is cut by sword while the watch presses")
	await _frames(2)
	_check(route._hint.text.ends_with("1/2"), "the hint counts the cut knot: " + route._hint.text)
	await _fight(9000)
	_check(not arena.player.is_dead() and route.run.leg == 0 and route.leg.gates[0].collision_layer != 0,
		"with the watch down one knot still holds the gate (hp %.0f)" % arena.player.health)
	await _cut_knot(EAST, 900)
	await _frames(4)
	_check(route.run.leg == 1 and route.run.local_checkpoint() == "M8_LEG2" and route.leg.gates[0].collision_layer == 0
		and not _knot_live(WEST) and not _knot_live(EAST) and Run.new(path).load_save() == OK,
		"the second cut opens the gate and saves the first checkpoint")
	await _absorb()
	var first := Engine.get_physics_frames()
	var first_damage := damaged

	# 2. the abandoned cart
	await _walk(Vector3(0, 0, 38.0), 0.4, 600)
	_check(route.leg.foes().size() == 3 and route.leg.gates[1].collision_layer != 0, "the ration watch wakes by the cart")
	await _fight(9000)
	_check(not arena.player.is_dead() and route.run.leg == 2 and route.leg.gates[1].collision_layer == 0,
		"the ration watch falls and the gate opens (hp %.0f)" % arena.player.health)
	await _absorb()
	var second := Engine.get_physics_frames()
	var second_damage := damaged

	# 3. the fallen trunk, round the abandoned cart
	await _walk(Vector3(1.2, 0, maxf(arena.player.motor.global_position.z, 34.0)), 0.4, 300)
	await _walk(Vector3(0.6, 0, 27.0), 0.5, 400)
	await _walk(Vector3(0, 0, 18.0), 0.4, 900)
	_check(route.leg.foes().size() == 2 and route.leg.gates[2].collision_layer != 0, "the elite and the knife wake")
	await _fight(15000)
	_check(not arena.player.is_dead() and route.run.leg == 3 and route.leg.gates[2].collision_layer == 0,
		"both fall to Vesper and the last gate opens (hp %.0f)" % arena.player.health)
	await _absorb()
	var ended := Engine.get_physics_frames()
	physics_frame.disconnect(observe)
	_check(route.run.local_checkpoint() == "M8_BRANCH" and route.run.rooms == 0, "the chapter's own checkpoint follows")
	_check(income.souls_absorbed > 0 and income.absorbed_base_value == 0,
		"leg souls were absorbed (%d) and would pay no Cinders (%d)" % [income.souls_absorbed, income.absorbed_base_value])
	_check(route.leg.kills() >= 7 and route.unique_kills() == route.leg.kills(),
		"the leg's bodies count as kills: %d" % route.unique_kills())
	print("GHAROTH_LEG_BOT_SECONDS total=%.1f knots=%.1f cart=%.1f trunk=%.1f" % [
		(ended - started) / 60.0, (first - started) / 60.0, (second - first) / 60.0, (ended - second) / 60.0])
	print("GHAROTH_LEG_BOT_DAMAGE total=%.0f knots=%.0f cart=%.0f trunk=%.0f" % [
		damaged, first_damage, second_damage - first_damage, damaged - second_damage])
	await _walk(Vector3(0, 0, 2.0), 0.4, 600)
	await _walk(Vector3(0, 0, -3.0), 0.5, 600)
	_check(arena.player.motor.global_position.z < -2.0 and route._hint.text.begins_with("Follow the feeding pulse"),
		"Kane walks through to the forked roots, which open as before")
	await _close()

# ---- death, retry, cold load --------------------------------------------------

func _retry_and_cold_load() -> void:
	var run := Run.new(path)
	_check(run.start_new(), "fresh run to die on")
	await _open(run)
	await _walk(Vector3(0, 0, 55.5), 0.4, 300)
	await _cut_knot(WEST, 1200)
	await _die()
	_check(route.run.leg == 0 and arena._last_summary.get("checkpoint") == "M8_LEG1"
		and String(arena._last_summary.get("defeat_tip", "")).contains("chain"), "a death at the gate names the step")
	await _retry()
	_check(arena.player.motor.global_position.z > 58.0 and route.gate_cuts.is_empty() and _knot_live(WEST)
		and route.leg.foes().is_empty(), "Retry stands the knot and the watch back up")
	await _close()

	var cold := GharothChapter.peek()
	_check(cold.save_error == OK and cold.leg == 0 and cold.local_checkpoint() == "M8_LEG1", "cold load at step one")
	_check(cold.accept_leg(0), "fixture at the cart")
	await _open(GharothChapter.peek())
	_check(absf(arena.player.motor.global_position.z - 43.0) < 0.3 and route.leg.gates[0].collision_layer == 0
		and route.leg.gates[1].collision_layer != 0 and not _knot_live(WEST) and not _knot_live(EAST),
		"cold load at step two: the first gate open, its knots gone")
	await _walk(Vector3(0, 0, 38.0), 0.4, 300)
	for i: int in 4000:
		if route.leg.foes().size() < 3:
			break
		_bot_step()
		await physics_frame
	bot.release()
	_check(route.leg.foes().size() < 3, "at least one body fell before the death")
	await _die()
	_check(route.run.leg == 1 and arena._last_summary.get("checkpoint") == "M8_LEG2"
		and String(arena._last_summary.get("defeat_tip", "")).contains("keg"), "a death keeps the step and names it")
	await _retry()
	_check(absf(arena.player.motor.global_position.z - 43.0) < 0.3 and route.leg.foes().is_empty(),
		"Retry returns to the same checkpoint")
	await _walk(Vector3(0, 0, 38.0), 0.4, 300)
	_check(route.leg.foes().size() == 3 and arena.grunts.size() == 3, "the whole ration watch stands again")
	var body: Node3D = route.leg.foes()[0]
	var home: Vector3 = route.leg._living[body]
	body.global_position = Vector3(30, -30, 30)
	await _frames(2)
	_check(route.leg.owns(body) and body.global_position.distance_to(home) < 0.6, "a body that falls comes back")
	await _close()

	_check(GharothChapter.peek().accept_leg(1), "fixture at the trunk")
	cold = GharothChapter.peek()
	_check(cold.leg == 2 and cold.local_checkpoint() == "M8_LEG3", "cold load reads the third step")
	await _open(cold)
	_check(absf(arena.player.motor.global_position.z - 23.0) < 0.3 and route.leg.gates[1].collision_layer == 0
		and route.leg.gates[2].collision_layer != 0 and route.leg.foes().is_empty(), "cold load at step three")
	await _close()

	_check(GharothChapter.peek().accept_leg(2), "fixture past the road")
	await _open(GharothChapter.peek())
	_check(route.run.local_checkpoint() == "M8_BRANCH" and absf(arena.player.motor.global_position.z) < 1.0
		and route.leg.gates[2].collision_layer == 0 and route.leg.foes().is_empty(), "cold load past the road")
	await _close()

func _old_saves_live() -> void:
	_write_state({"rooms": 1, "guard_bits": 0, "road": false, "seal": false, "ending_ack": false,
		"ending_pending": false, "chapter_complete": false})
	var old := GharothChapter.peek()
	await _open(old)
	_check(old.save_error == OK and old.local_checkpoint() == "M8_CART" and absf(arena.player.motor.global_position.z + 13.0) < 0.3
		and route.leg.foes().is_empty() and route.leg.gates[2].collision_layer == 0 and not _knot_live(WEST),
		"a mid-chapter save from before the road resumes where it was")
	await _close()

## The chapter behind the road: either foot knot may be cut first. Cuts are sent as the roots report them; the real
## sword and arrow are gharoth_course_smoke's and gharoth_rules_smoke's.
func _feeder_orders() -> void:
	for order: Array in [[S.WHEEL, S.FLANK], [S.FLANK, S.WHEEL]]:
		var run := Run.new(path)
		_check(run.start_new() and run.clear_demo() and run.claim_guard(0) and run.claim_guard(1)
			and run.free_first_cart() and run.leg == 3, "supply road fixture")
		await _open(run)
		# The fallen trunk lies between this checkpoint and the cart; stand Kane past it.
		arena.player.motor.global_position = Vector3(0, AshPlayerAerial.STAND_HEIGHT + 0.01, -33.0)
		arena.player.motor.reset_physics_interpolation()
		await _frames(12)
		_check(route.cart_running and route.cuts.is_empty(), "the food cart starts")
		for id: StringName in order:
			route.layout.struck.emit(id)
		route._flight = route.attempt
		route._landed(S.ROOTS[S.HIGH])
		await _frames(100)
		_check(route.run.rooms == 3 and route.boss.exposed, "%s first still frees the cart" % order[0])
		await _close()

# ---- driving ------------------------------------------------------------------

func _open(run: Run) -> void:
	GharothChapter.run = run
	PlaytestSession.fixed_seed = 19
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	CampaignBook.chapter = GharothChapter.ID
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
	GharothChapter.reset()
	GharothChapter.save_path = path

func _die() -> void:
	bot.release()
	arena.player.receive_enemy_attack({"damage": 9999.0, "attacker_position": arena.player.motor.global_position + Vector3.RIGHT,
		"attacker_id": -1, "unblockable": true, "attack": "test"})
	await _frames(20)
	_check(arena.player.is_dead(), "Kane is down")

func _retry() -> void:
	arena.restart()
	await _frames(20)
	await _adopt(current_scene as Node3D)
	_check(not arena.player.is_dead(), "Retry stands Kane up")

func _knot_live(id: StringName) -> bool:
	var node: Node3D = route.layout.roots[id]
	return node.visible and bool(node.get_node("HitReceiver").enabled)

func _no_receivers(under: Node) -> bool:
	return under.find_children("*", "Hurtbox", true, false).is_empty() \
		and under.find_children("*", "HitReceiver", true, false).is_empty()

## Walks to a knot and swings the base sword at it until it is cut, guarding nothing.
func _cut_knot(id: StringName, ticks: int) -> void:
	var target: Vector3 = Floor.GATE_ROOTS[id]
	for i: int in ticks:
		if route.gate_cuts.has(id) or arena.player.is_dead():
			break
		var offset: Vector3 = target - arena.player.motor.global_position
		offset.y = 0
		if offset.length() > 1.1:
			bot.steer(offset)
		elif i % 14 == 0:
			bot.steer(offset)
			await physics_frame
			bot.release()
			_tap(KEY_J)
		else:
			bot.release()
		await physics_frame
	bot.release()
	await _frames(20)

## The shared bot guards; what cannot be guarded it dodges away from.
func _bot_step() -> void:
	room.enemies = arena.grunts
	_dodge_rest -= 1
	var foot: Vector3 = arena.player.motor.global_position
	for body: Node in arena.grunts:
		if not body.has_method("get_threat"):
			continue
		var threat: Dictionary = body.get_threat()
		if bool(threat.get("unblockable", false)) and bool(threat.get("threatening", false)) \
				and float(threat.get("seconds_to_strike", 9.0)) < 0.45 and _dodge_rest <= 0:
			var away: Vector3 = foot - (body as Node3D).global_position
			away.y = 0
			bot.release()
			bot.steer(away)
			_tap(KEY_F)
			_dodge_rest = 30
			return
	if _dodge_rest > 18:
		return
	bot.step()

func _fight(ticks: int) -> void:
	for i: int in ticks:
		if arena.grunts.is_empty() or arena.player.is_dead() or route.leg.foes().is_empty():
			break
		_bot_step()
		await physics_frame
	bot.release()
	await _frames(30)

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

func _absorb() -> void:
	await _until(func() -> bool: return arena.player.is_neutral(), 120)
	_tap(KEY_C)
	await _frames(100)

func _until(condition: Callable, ticks: int) -> void:
	for i: int in ticks:
		if condition.call():
			return
		await physics_frame

func _remove(file: String) -> void:
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
