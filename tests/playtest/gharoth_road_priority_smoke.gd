extends SmokeBase
## Start at the earned Supply Road checkpoint. Observe the normal cart, sword
## contacts and Kagari's projectile while the bot uses the ordinary input bindings.
const Arena := preload("res://game/playtest/playtest_arena.tscn")
const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Grove := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const HIGH_FIRST: Array[StringName] = [Grove.HIGH, Grove.WHEEL, Grove.FLANK]
const WHEEL_FIRST: Array[StringName] = [Grove.WHEEL, Grove.HIGH, Grove.FLANK]
const FLANK_FIRST: Array[StringName] = [Grove.FLANK, Grove.WHEEL, Grove.HIGH]
const COMMAND_APPROACH := 2.3
const PULL_LIMIT := 450

class Pull:
	var mark_press := -1
	var muzzle_range := 0.0
	var launch := -1
	var landing := -1
	var wheel := -1
	var escape := -1
	var shell := -1
	var active := 0.0
	var slack_ticks := 0
	var arrow_seen := false
	var taut_in_flight := false
	var flank_pause := false
	var shell_opened_early := false
	var moving_at_launch := false
	var wheel_progress := 0.0

var arena: Node3D
var route: Route
var bot: Bot
var last_command: int
var last_swing: int

func _run() -> void:
	IsolatedUserConfig.begin("gharoth_road_priority")
	InputSettings.reset_to_defaults()
	PlaytestSession.fixed_seed = 3
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	await _open_road(true)
	var west_high: Pull = await _play_pull(HIGH_FIRST, "live west high first")
	await _close()

	var path := "user://road-priority-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var saved: GharothChapter.Run = _supply_checkpoint(path)
	_check(saved.repair_road(), "persist the earned west checkpoint")
	var cold := GharothChapter.Run.new(path)
	_check(cold.load_save() == OK and cold.local_checkpoint() == "M8_STATION", "cold reload starts from the repaired checkpoint")
	await _open(cold)
	_check(route.cart_running and route.cuts.is_empty(), "cold west starts its own pull with all roots attached")
	await _play_pull(HIGH_FIRST, "cold west high first")
	await _close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	await _open_road(true)
	var west_wheel: Pull = await _play_pull(WHEEL_FIRST, "live west wheel first")
	await _close()
	await _open_road(false)
	var east_wheel: Pull = await _play_pull(WHEEL_FIRST, "east wheel first")
	await _close()
	_check(east_wheel.wheel > 0 and east_wheel.escape > 0
		and east_wheel.wheel < west_high.wheel and east_wheel.escape < west_high.escape
		and east_wheel.wheel < west_wheel.wheel and east_wheel.escape < west_wheel.escape,
		"east wheel first releases the cart and reaches safety earlier than either live west choice")
	await _open_road(false)
	await _play_pull(FLANK_FIRST, "east flank first")
	await _close()

	await _recover_and_subdue()
	await _close()
	IsolatedUserConfig.end()
	_finish("gharoth_road_priority_smoke")

func _supply_checkpoint(path: String = "") -> GharothChapter.Run:
	var saved := GharothChapter.Run.new(path)
	_check(saved.start_new() and saved.clear_demo() and saved.claim_guard(0) and saved.claim_guard(1)
		and saved.free_first_cart(), "earned Supply Road fixture")
	return saved

func _open(saved: GharothChapter.Run) -> void:
	GharothChapter.run = saved
	arena = Arena.instantiate()
	route = Route.new(arena, 8)
	arena._campaign_route = route
	root.add_child(arena)
	current_scene = arena
	input_target = arena.player
	bot = Bot.new(arena, _key)
	await _frames(3)

func _open_road(west: bool) -> void:
	await _open(_supply_checkpoint())
	if west:
		await _walk(Route.Floor.REPAIR, 0.7)
		bot.release()
		var repair := InputEventKey.new()
		repair.physical_keycode = InputSettings.current_key(AshCampaignInteract.ACTION) as Key
		repair.keycode = repair.physical_keycode
		repair.pressed = true
		Input.parse_input_event(repair)
		Input.flush_buffered_events()
		await _frames(2)
		repair.pressed = false
		Input.parse_input_event(repair)
		Input.flush_buffered_events()
		await _walk(Vector3(-6.15, 0, -28.8), 0.35)
	else:
		await _walk(Vector3(3.0, 0, -28.5), 0.35)
	var lane := -6.15 if west else 3.0
	for tick: int in 220:
		if route.cart_running:
			break
		bot.steer(_offset(Vector3(lane, 0, -33.0)))
		await physics_frame
	_check(route.run.road == west and route.cart_running and route.attempt == 1
		and route.cuts.is_empty() and is_instance_valid(route.boss) and not route.boss.exposed,
		"chosen live road starts the same closed shell and three-root pull")

func _close() -> void:
	bot.release()
	arena.queue_free()
	await _frames(3)
	GharothChapter.reset()

func _walk(target: Vector3, reach: float) -> void:
	for tick: int in 220:
		var offset := _offset(target)
		if offset.length() < reach:
			return
		bot.steer(offset)
		await physics_frame

func _offset(point: Vector3) -> Vector3:
	var offset: Vector3 = point - arena.player.motor.global_position
	offset.y = 0.0
	return offset

func _strike(point: Vector3, tick: int) -> void:
	var offset := _offset(point)
	var facing: Vector3 = arena.player.motor.facing
	bot.steer(offset if offset.length() > 1.05 or facing.dot(offset.normalized()) < 0.70 else Vector3.ZERO)
	if offset.length() < 2.0 and tick - last_swing >= 12:
		_tap(KEY_J)
		last_swing = tick

func _play_pull(order: Array[StringName], label: String) -> Pull:
	var sample := Pull.new()
	var high_first := order == HIGH_FIRST
	var launch_distance := 0.0
	var attempt := route.attempt
	last_command = -20
	last_swing = -20
	for tick: int in PULL_LIMIT:
		if arena.player.is_dead() or route.attempt != attempt:
			break
		if route.run.rooms == 3:
			sample.shell = tick
			break
		var foot: Vector3 = arena.player.motor.global_position
		for id: StringName in order:
			if route.cuts.has(id):
				continue
			if id == Grove.HIGH:
				if route.flights > 0 or sample.mark_press >= 0:
					continue
				if high_first:
					# Run through the centre of the marks. Commit to the wheel after one press.
					bot.steer(_offset(Vector3(Grove.COMMAND_LEDGE.x, 0.0, -41.7)))
					if foot.z <= Grove.COMMAND_LEDGE.z:
						sample.mark_press = tick + 1
						var muzzle := route.companion.global_position + Vector3.UP * 1.35
						sample.muzzle_range = muzzle.distance_to(Grove.ROOTS[Grove.HIGH])
						_tap(KEY_U)
				else:
					var towards := _offset(Grove.COMMAND_LEDGE)
					bot.steer(towards)
					if towards.length() < COMMAND_APPROACH and tick - last_command > 8:
						_tap(KEY_U)
						last_command = tick
			else:
				_strike(Grove.ROOTS[id], tick)
			break
		if route.cuts.size() == 3:
			bot.release()
		await physics_frame
		if sample.launch < 0 and route.flights > 0:
			sample.launch = tick + 1
			launch_distance = _offset(Grove.ROOTS[Grove.WHEEL]).length()
			sample.moving_at_launch = _offset(foot).length() > 0.01
		if route.companion._arrows.size() == 1 and is_instance_valid(route.companion._arrows[0].node):
			sample.arrow_seen = true
			sample.taut_in_flight = sample.taut_in_flight or (route._cart_pause <= 0.0
				and route.layout.tow.is_visible_in_tree() and not route.cuts.has(Grove.HIGH))
		if sample.landing < 0 and route.landings > 0:
			sample.landing = tick + 1
			sample.wheel_progress = launch_distance - _offset(Grove.ROOTS[Grove.WHEEL]).length()
		if sample.wheel < 0 and route.cuts.has(Grove.WHEEL):
			sample.wheel = tick + 1
			sample.active = route.cart_age
		if not route.cuts.has(Grove.WHEEL) and _attached_slack():
			if route.cuts.has(Grove.HIGH):
				sample.slack_ticks += 1
			sample.flank_pause = sample.flank_pause or route.cuts.has(Grove.FLANK)
		if is_instance_valid(route.boss) and route.boss.exposed:
			sample.shell_opened_early = sample.shell_opened_early or not (route.rescued and route.cuts.size() == 3)
		if sample.escape < 0 and route.rescued:
			sample.escape = tick + 1
	bot.release()
	print("GHAROTH_ROAD ", label, " mark_press=", sample.mark_press, " muzzle_range=", sample.muzzle_range,
		" flight=", sample.launch, " high=", sample.landing,
		" wheel=", sample.wheel, " escape=", sample.escape, " shell=", sample.shell,
		" active_pull=", sample.active, " attached_slack=", sample.slack_ticks, " cuts=", route.cuts.keys())
	_check(sample.launch > 0 and sample.landing > sample.launch and sample.arrow_seen
		and route.flights == 1 and route.landings == 1, label + " uses one visible projectile and its actual arrival")
	_check(route.cuts.keys() == order, label + " keeps the intended order of physical cuts")
	if high_first:
		_check(sample.mark_press > 0 and sample.launch == sample.mark_press,
			label + " launches on the single command at the centre of the marks")
		_check(sample.moving_at_launch and sample.wheel_progress > 0.5 and sample.taut_in_flight
			and sample.landing < sample.wheel and sample.slack_ticks > 0,
			label + " lands on the move and gives a positive attached slack window before the wheel")
	if order == FLANK_FIRST:
		_check(sample.flank_pause, label + " still pauses the attached cart before the wheel cut")
	_check(sample.wheel > 0 and sample.escape > sample.wheel and sample.shell >= sample.escape
		and not sample.shell_opened_early and route.run.rooms == 3 and route.rescued and route.cuts.size() == 3
		and is_instance_valid(route.boss) and route.boss.exposed and not route.run.seal,
		label + " opens the keeper only after safe escape and all three cuts")
	return sample

func _attached_slack() -> bool:
	var tow := route.layout.tow
	var anchor: Vector3 = Grove.ROOTS[Grove.WHEEL]
	var hitch: Vector3 = route.layout.cart.global_position + Route.Floor.TOW_HITCH
	return (route._cart_pause > 0.0 and tow.is_visible_in_tree() and tow.mesh is ArrayMesh
		and tow.to_global(Vector3(0, 0, 0.5)).is_equal_approx(hitch)
		and tow.to_global(Vector3(0, 0, -0.5)).is_equal_approx(anchor))

func _recover_and_subdue() -> void:
	await _open_road(true)
	var age := route.cart_age
	var hp: float = arena.player.health
	var checkpoint := route.run._snapshot()
	_check(_offset(Grove.COMMAND_LEDGE).length() > 2.5, "negative command starts outside Kane's reach on the repaired road")
	bot.release()
	_tap(KEY_U)
	await _frames(3)
	_check(route.flights == 0 and route.landings == 0 and route.cuts.is_empty()
		and route._cart_pause == 0.0 and route.cart_age > age,
		"outside the ledge, the actual command cannot cut or delay the cart even after road repair")
	for tick: int in Grove.CART_TICKS + 2:
		if route.misses > 0:
			break
		await physics_frame
	_check(route.misses == 1 and route.attempt == 2 and route.cart_running and route.cart_age < 3.0
		and route.cuts.is_empty() and route.run._snapshot() == checkpoint and arena.player.health == hp
		and is_instance_valid(route.boss) and not route.boss.exposed,
		"real timeout restarts a local pull and keeps the earned checkpoint and health")
	await _play_pull(WHEEL_FIRST, "wheel first after local timeout")
	if is_instance_valid(route.boss) and route.boss.exposed:
		last_swing = -20
		for tick: int in 2300:
			if route.run.seal or arena.player.is_dead():
				break
			_key(KEY_L, route.boss.state == AshGrunt.State.WINDUP)
			_strike(route.boss.global_position, tick)
			await physics_frame
		_key(KEY_L, false)
	_check(route.run.seal and route.run.ending_pending and route.boss.subdued,
		"the physically opened keeper yields the real Seal VI")
