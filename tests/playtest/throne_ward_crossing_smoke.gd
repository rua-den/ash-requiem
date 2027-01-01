extends SmokeBase
## Eight archived predecessor records were earned by the independent I–VIII journey.
## Stage 11 and every wings checkpoint here are earned with Vesper, never seeded.
const Route := preload("res://game/campaign/throne/route/throne_route.gd")
const Plan := preload("res://game/campaign/throne/logic/throne_plan.gd")
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const CrownReceiver := preload("res://game/campaign/throne/boss/crown_receiver.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const ARCHIVE := "res://docs/campaign/endgame-r01/evidence/throne/independent-qa.zip"
const ARCHIVE_SHA := "8ecec70d194888517de99ba5190dc4b6eefc1e6d522e590bf4f08da37884ab51"

var arena: Node3D
var route: Route
var bot: Bot
var hero: Node
var original: Array[String] = []
var owners: Array[GDScript] = []
var digests: Array[String] = []
var options: Dictionary = {}
var prefix: String
var capture_id: String

func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	prefix = "user://ward-crossing-%s-%s-" % [OS.get_process_id(), Time.get_ticks_usec()]
	var old_path: String = ThroneChapter.save_path
	ThroneChapter.save_path = prefix + "throne.cfg"
	ThroneChapter.reset()
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 1
	if _load_owners() and await _earn_wings():
		var cp_digest: String = FileAccess.get_sha256(ThroneChapter.save_path)
		for pocket: int in 3:
			for road: String in ["A", "B", "C", "D", "E", "jump", "dodge"]:
				if road in ["jump", "dodge"] and pocket != 1:
					continue
				if options.has("pocket") and int(options.pocket) != pocket:
					continue
				if options.has("route") and options.route != road:
					continue
				await _approach(pocket, road)
				_check(FileAccess.get_sha256(ThroneChapter.save_path) == cp_digest, "no crown/order/CP write")
		for i: int in owners.size():
			_check(FileAccess.get_sha256(owners[i].save_path) == digests[i], "unchanged authentic owner %s" % i)
	else:
		_check(false, "earned wings and eight authenticated owners")
	for i: int in owners.size():
		DirAccess.remove_absolute(owners[i].save_path)
		owners[i].save_path = original[i]
	DirAccess.remove_absolute(ThroneChapter.save_path)
	ThroneChapter.save_path = old_path
	ThroneChapter.reset()
	_finish("throne_ward_crossing_smoke")

func _load_owners() -> bool:
	if FileAccess.get_sha256(ARCHIVE) != ARCHIVE_SHA:
		return false
	var z: ZIPReader = ZIPReader.new()
	if z.open(ARCHIVE) != OK:
		return false
	for path: String in Gate.ADAPTERS:
		var owner: GDScript = load(path)
		var file: String = owner.save_path.get_file()
		var bytes: PackedByteArray = z.read_file("inputs/crown/" + file)
		if bytes.is_empty():
			return false
		owners.append(owner)
		original.append(owner.save_path)
		owner.save_path = prefix + file
		var f: FileAccess = FileAccess.open(owner.save_path, FileAccess.WRITE)
		f.store_buffer(bytes)
		f.close()
		digests.append(FileAccess.get_sha256(owner.save_path))
	z.close()
	return Gate.inspect().ready()

func _arena_open() -> void:
	ThroneChapter.reset()
	_check(ThroneChapter.resume() == OK, "native checkpoint restored")
	arena = (load(ThroneChapter.MAP) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(12)
	route = arena._campaign_route
	hero = arena.player
	input_target = hero
	bot = Bot.new(arena, _key)

func _arena_close() -> void:
	bot.release()
	arena.queue_free()
	await _frames(4)

func _steer(point: Vector3, tolerance: float) -> bool:
	var d: Vector3 = point - hero.motor.global_position
	d.y = 0
	bot.steer(d if d.length() > tolerance else Vector3.ZERO)
	return d.length() <= tolerance

func _earn_wings() -> bool:
	await _arena_open()
	for t: int in 1800:
		if route.run.rooms == 2 or hero.is_dead():
			break
		if route.run.rooms == 0:
			_steer(Plan.GATE + Vector3.FORWARD * 0.25, 0.15)
		elif not is_instance_valid(route.boss):
			_steer(Plan.THRONE_CENTER, 1.4)
		else:
			var d: Vector3 = route.boss.global_position - hero.motor.global_position
			d.y = 0
			_key(KEY_L, route.boss.state == AshGrunt.State.WINDUP)
			bot.steer(d if d.length() > 1.55 or hero.motor.facing.dot(d.normalized()) < 0.7 else Vector3.ZERO)
			if d.length() < 2.7 and t % 26 == 0:
				_tap(KEY_K)
		await physics_frame
	_key(KEY_L, false)
	var earned: bool = route.run.rooms == 2 and is_instance_valid(route.boss) and route.boss.receiver.health == CrownReceiver.STONE_HEALTH
	print("WARD_EARNED ", earned, " owner=", route.proof.earned, " CP_SHA=", FileAccess.get_sha256(ThroneChapter.save_path))
	await _arena_close()
	return earned

func _snapshot(label: String, expected: Vector2i = Vector2i.ZERO) -> void:
	if not options.has("pics"):
		return
	RenderingServer.force_draw(false)
	var image: Image = root.get_texture().get_image()
	var expected_size: Vector2i = Vector2i(int(options.get("width", root.size.x)), int(options.get("height", root.size.y)))
	if expected != Vector2i.ZERO:
		expected_size = expected
	var actual_size: Vector2i = image.get_size() if image else Vector2i.ZERO
	print("WARD_FRAME ", capture_id, "-", label, " window=", root.size, " image=", actual_size, " expected=", expected_size)
	_check(actual_size == expected_size and root.size == expected_size, "native viewport and image match requested dimensions")
	_check(image != null and image.save_png(str(options.pics).path_join(capture_id + "-" + label + ".png")) == OK,
		"native viewport saved: " + capture_id + "-" + label)

func _approach(pocket: int, road: String) -> void:
	# Use volley zero to walk to a common launch point. The next volley's actual
	# pocket gives each alternate identical starting conditions and a full cycle.
	PlaytestSession.fixed_seed = posmod(pocket - 1, 3)
	await _arena_open()
	_check(route.run.rooms == 2 and absf(hero.motor.global_position.z + 22.0) < 0.2, "cold earned wings at -22")
	var center: Vector3 = Plan.ward_point(pocket)
	var forward: Vector3 = center.direction_to(Plan.THRONE_CENTER)
	var side: Vector3 = Vector3(-forward.z, 0, forward.x)
	var launch: Vector3 = center - forward * 2.22
	for i: int in 800:
		_steer(launch, 0.12)
		await physics_frame
		if route.ward.running and route.ward.cycle == 1:
			break
	var ward: Route.Ward = route.ward
	var on_course: bool = ward.running and ward.cycle == 1 and ward.center.is_equal_approx(center)
	_check(on_course and _steer(launch, 0.27), "staged by walking, chosen second volley")
	if not on_course:
		await _arena_close()
		return
	capture_id = "%d-%s" % [pocket, road]
	# A is an offset chord, not a center-point prescription; B backs out and
	# loops outside, C never enters; D backs out then takes the same chord as A.
	var inner: Vector3 = center - forward * 0.38 + side * 0.60
	if road in ["jump", "dodge"]:
		await _motion_control(road, center, forward, side)
		await _arena_close()
		return
	var points: Array[Vector3] = []
	if road != "C":
		points.append(inner)
	if road in ["B", "D"]:
		points.append(launch)
	if road in ["B", "C"]:
		points.append(launch + side * 2.35)
		points.append(center + forward * 1.1 + side * 2.48)
	elif road == "D":
		points.append(inner)
	elif road == "E":
		# Leave through the flank outside king range; then cut to his body.
		points.append(center + side * 2.42 + forward * 0.60)
	points.append(Plan.THRONE_CENTER)
	var opening: int = -1
	var contact: int = -1
	var pressed: int = -1
	var first_press: int = -1
	var frozen_seen: bool = false
	var index: int = 0
	var trace: Array = []
	var was_inside: bool = false
	var edge_credit_seen: bool = false
	var flank_exit: bool = false
	var entries: int = 0
	var exits: int = 0
	var start_hp: float = route.boss.receiver.health
	for t: int in 264:
		var foot: Vector3 = hero.motor.global_position * Vector3(1, 0, 1)
		var inside: bool = foot.distance_to(center) <= ward.RADIUS
		if t == 0:
			_snapshot("launch")
		if not frozen_seen and not ward._shards.is_empty() and ward._shards[0].frozen:
			frozen_seen = true
			_snapshot("freeze")
		if inside != was_inside:
			if inside:
				entries += 1
				_snapshot("enter-%d" % entries)
			else:
				exits += 1
			trace.append([t, "enter" if inside else "exit", str(foot.snapped(Vector3.ONE * 0.01))])
			was_inside = inside
			if not inside and exits == 1:
				_snapshot("first-exit")
				flank_exit = absf((foot - center).dot(side)) > 1.3 and foot.distance_to(Plan.THRONE_CENTER) > 2.48
		# A sub-stride incursion beyond the approach edge must not wipe credit.
		if not inside and exits == 1 and index == 1 and road in ["B", "D"] and foot.distance_to(center) < 1.82:
			edge_credit_seen = edge_credit_seen or ward._visited
		if ward.cycle != 1:
			break
		if ward.window and opening < 0:
			opening = t
			_snapshot("opening")
		if first_press >= 0 and t - first_press == 22 and not ward.window:
			_snapshot("closed-after-strike")
		if route.boss.receiver.health < start_hp:
			contact = t
			_snapshot("contact")
			break
		if t < 40:
			bot.steer(Vector3.ZERO)
		elif index < points.size() - 1:
			if _steer(points[index], 0.15):
				trace.append([t, "via", index])
				index += 1
		else:
			var distance: float = foot.distance_to(Plan.THRONE_CENTER)
			_steer(Plan.THRONE_CENTER, 1.15)
			if distance < 1.65 and (pressed < 0 or t - pressed > 28):
				_tap(KEY_K)
				if pressed < 0:
					first_press = t
					_snapshot("strike")
				pressed = t
		await physics_frame
	if road in ["B", "D"]:
		_check(edge_credit_seen, "%s ordinary near-edge step retains credit before clear retreat" % capture_id)
	if road == "E":
		_check(flank_exit, "%s genuine lateral exit outside body range" % capture_id)
	var expected: bool = road in ["A", "D", "E"]
	print("WARD_PATH ", capture_id, " open=", opening, " hit=", contact, " K=", pressed,
		" boss=", start_hp, "->", route.boss.receiver.health, " hero=", hero.health,
		" rings=", entries, "/", exits, " trace=", trace)
	_check(entries == (2 if road == "D" else (0 if road == "C" else 1)) and index == points.size() - 1,
		"%s actual intended footway" % capture_id)
	_check(pressed >= 0 and start_hp == CrownReceiver.STONE_HEALTH and (opening >= 0) == expected and (contact >= 0) == expected,
		"%s only continuous through-ward approach opens and allows Vesper contact" % capture_id)
	if options.has("pics") and options.has("resize_width") and options.has("resize_height"):
		await _resize_after_route()
	await _arena_close()

## Optional real window resize only after all movement and contact decisions.
func _resize_after_route() -> void:
	var old: Vector2i = root.size
	var next: Vector2i = Vector2i(int(options.resize_width), int(options.resize_height))
	var prior_paused: bool = paused
	var age: float = route.ward.age
	var hp: float = route.boss.receiver.health
	paused = true
	root.size = next
	await process_frame
	await process_frame
	_snapshot("resized", next)
	root.size = old
	await process_frame
	await process_frame
	_snapshot("restored", old)
	_check(is_equal_approx(route.ward.age, age) and is_equal_approx(route.boss.receiver.health, hp), "resize did not advance paused ward/contact")
	paused = prior_paused

## Observe only the middle of actual native in-air/dodge motion while inside.
## The takeoff and landing transition ticks have their usual grounded meanings.
func _motion_control(kind: String, center: Vector3, forward: Vector3, side: Vector3) -> void:
	for t: int in 120:
		if _steer(center - forward * 0.55 - side * 0.60, 0.15):
			break
		await physics_frame
	bot.steer(Vector3.ZERO)
	await _frames(8)
	bot.steer(side)
	_tap(KEY_SPACE if kind == "jump" else KEY_F)
	var previous_active: bool = false
	var previous_walk: float = route.ward._inside_walk
	var first: Vector3
	var moved: float = 0
	var stable: bool = true
	var counted: int = 0
	for t: int in 40:
		await physics_frame
		var foot: Vector3 = hero.motor.global_position * Vector3(1, 0, 1)
		var active: bool = (not hero.motor.is_on_floor() if kind == "jump" else hero.is_dodging()) and foot.distance_to(center) < route.ward.RADIUS
		var walked: float = route.ward._inside_walk
		if active and previous_active:
			stable = stable and is_equal_approx(previous_walk, walked)
			counted += 1
			moved += foot.distance_to(first)
		first = foot
		previous_active = active
		previous_walk = walked
	print("WARD_MOTION ", kind, " interior motion frames=", counted, " moved=", moved, " stable=", stable)
	_check(counted > 2 and moved > 0.12 and stable and not route.ward.window and route.boss.receiver.health == CrownReceiver.STONE_HEALTH,
		kind + " movement inside does not add walked shelter or open remotely")
