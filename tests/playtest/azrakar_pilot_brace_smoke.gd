extends SmokeBase
## Cold surrender fixtures isolate the real map, guard input, motion, and subtitles.
const Route := preload("res://game/campaign/azrakar/route/abyss_route.gd")
const Mercy := preload("res://game/campaign/azrakar/boss/mercy.gd")
const Plan := preload("res://game/campaign/azrakar/logic/abyss_plan.gd")
const Map := preload("res://game/campaign/azrakar/route/abyss.tscn")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const COVER := "Come out under my arm."
const REAR := "I'll cover your back."
const MISSED := "You're clear. He isn't."
const OTHER := "Earlier warning."
const NEXT := "Earlier reply."

var _arena: Node3D
var _route: Route
var _motion: AnimationPlayer
var _rig: Skeleton3D
var _lines: Array[String] = []
var _path: String
var _before: PackedByteArray

func _run() -> void:
	for side: int in [-1, 1]:
		await _open(side)
		await _broken(side == 1)
		await _broken(side == -1)
		await _broken(false)
		await _rescue(4)
		_check(_lines.count(MISSED) == 1, "missed line spoken once across three interruptions on side %d" % side)
		await _close()

		await _open(side)
		await _rescue(1)
		_check(_lines.count(MISSED) == 0, "uninterrupted rescue never speaks the missed beat on side %d" % side)
		await _close()

		await _open(side)
		await _busy(side)
		await _close()
	_finish("azrakar_pilot_brace_smoke")

func _open(side: int) -> void:
	var seed := 24 if side < 0 else 21
	_path = "user://azrakar-brace-%d-%d.cfg" % [seed, Time.get_ticks_usec()]
	var fixture := AzrakarChapter.Run.new(_path)
	_check(fixture.start_new() and fixture.cross_pillars() and fixture.read_slab() and fixture.subdue(side),
		"write an isolated surrender checkpoint on side %d" % side)
	_before = FileAccess.get_file_as_bytes(_path)
	AzrakarChapter.run = AzrakarChapter.Run.new(_path)
	_check(AzrakarChapter.run.load_save() == OK, "cold load the isolated surrender checkpoint")
	PlaytestSession.fixed_seed = seed
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	_arena = Map.instantiate()
	root.add_child(_arena)
	current_scene = _arena
	await _frames(12)
	_route = _arena._campaign_route as Route
	_motion = _route.mercy.soldier.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_rig = _route.mercy.soldier.find_child("Skeleton3D", true, false) as Skeleton3D
	_check(_route.mercy.side == side and _route.run.rooms == 3 and not _route.run.seal and _route.boss.yielded,
		"the real route resumes with the saved side, surrendered keeper, and no VIII")
	_route.subs.line_started.connect(func(_speaker: String, line: String) -> void: _lines.append(line))
	input_target = _arena.player
	var bot := Bot.new(_arena, _key)
	for i: int in 140:
		var toward: Vector3 = Plan.cover_point(side) - _arena.player.motor.global_position
		toward.y = 0.0
		if toward.length() <= 0.55:
			break
		bot.steer(toward)
		await physics_frame
	bot.release()
	await _frames(3)
	_check(_route.mercy._inside(), "ordinary movement reaches the saved brace footprint")

func _brace(preceding_seconds := 0.0) -> void:
	_key(KEY_L, true)
	var add_preceding := preceding_seconds > 0.0
	for i: int in 260:
		if _route.mercy.state != Mercy.State.FALLING:
			break
		if add_preceding and _route.mercy.elapsed >= Mercy.WARNING_TICKS - 4.0:
			_route.subs.say("KAGARI", OTHER, preceding_seconds)
			add_preceding = false
		await physics_frame
	_check(_route.mercy.state == Mercy.State.SUPPORTING and _motion.current_animation == &"Walk",
		"fresh Guard starts the real crossing and Walk")

func _broken(in_gap: bool) -> void:
	var mercy: Mercy = _route.mercy
	var tag := "side %d, attempt %d, %s" % [mercy.side, mercy.attempts, "gap" if in_gap else "visible"]
	await _brace(1.0 / 60.0 if in_gap else 0.0)
	await _frames(3 if in_gap else 15)
	if in_gap:
		_check(_route.subs.line().is_empty() and _route.subs.speaker().is_empty() and _route.subs.pending() == 2,
			"both owned cover lines still in a real empty gap on " + tag)
	else:
		_check(_route.subs.line() == COVER and _route.subs.speaker() == "KANE" and _route.subs.pending() == 1,
			"owned first cover line visible with one pending on " + tag)
	var pre_line := _route.subs.line()
	var pre_pending := _route.subs.pending()
	var pre_tick := mercy.elapsed
	var pre_motion := _motion.current_animation_position
	var point := mercy.soldier.position
	_check(point.distance_to(Plan.soldier_point(mercy.side)) > 0.1, "the soldier began moving on " + tag)
	_key(KEY_L, false)
	for i: int in 4:
		await physics_frame
		if mercy.state != Mercy.State.SUPPORTING:
			break
		point = mercy.soldier.position
		pre_tick = mercy.elapsed
		pre_motion = _motion.current_animation_position
	_check(mercy.state == Mercy.State.MISSED and mercy.misses == mercy.attempts and mercy.soldier.position == point,
		"release records a local miss at the last crossing position on " + tag)
	var post_tick := mercy.elapsed
	var post_line := _route.subs.line()
	var post_pending := _route.subs.pending()
	var stable_bytes := FileAccess.get_file_as_bytes(_path) == _before
	_check(post_line == (MISSED if mercy.misses == 1 else "") and post_pending == 0,
		"only the interrupted cover pair is cleared on " + tag)
	_check(stable_bytes and not _route.run.seal and _route.run.rooms == 3,
		"the previous surrender save bytes are intact on " + tag)
	var stopped_at := _motion.current_animation_position
	var pose := _rig.get_bone_pose(0)
	var still := true
	for i: int in 24:
		await physics_frame
		still = still and mercy.soldier.position == point and not _motion.is_playing() \
			and is_equal_approx(_motion.current_animation_position, stopped_at) and _rig.get_bone_pose(0).is_equal_approx(pose)
	_check(still, "crossing pose and position hold across 24 missed frames on " + tag)
	print("AZRAKAR_BRACE ", tag, " ticks=", pre_tick, "→", post_tick, " at=", point,
		" Walk=", pre_motion, "→", stopped_at, "→", _motion.current_animation_position,
		" subtitle=", [pre_line, pre_pending], "→", [post_line, post_pending], " save_unchanged=", stable_bytes)
	await _retry()

func _retry() -> void:
	for i: int in 56:
		if _route.mercy.state != Mercy.State.MISSED:
			break
		await physics_frame
	_check(_route.mercy.state == Mercy.State.FALLING and _motion.current_animation == &"Kneel"
		and _route.mercy.soldier.position == Plan.soldier_point(_route.mercy.side),
		"local retry restores the existing kneel and starting point")

func _rescue(attempt: int) -> void:
	var mercy: Mercy = _route.mercy
	var cover_starts := _lines.count(COVER)
	var rear_starts := _lines.count(REAR)
	await _brace()
	_check(mercy.attempts == attempt and _route.subs.line() == COVER and _route.subs.pending() == 1
		and _lines.count(COVER) == cover_starts + 1, "a fresh rescue starts its own cover pair on side %d" % mercy.side)
	for i: int in 48:
		if mercy.state != Mercy.State.SUPPORTING:
			break
		await physics_frame
	_key(KEY_L, false)
	_check(mercy.state == Mercy.State.SAFE and mercy.misses == attempt - 1 and _route.run.seal
		and _route.run.ending_pending and mercy.soldier.position.distance_to(Plan.soldier_point(mercy.side)) > 2.7,
		"full Guard commitment walks the soldier clear and grants VIII on side %d" % mercy.side)
	_check(_route.subs.line() == COVER and _route.subs.pending() == 1,
		"the first cover line and reply survive successful settlement on side %d" % mercy.side)
	await _frames(70)
	_check(_lines.count(REAR) == rear_starts + 1 and _route.subs.line() == REAR,
		"the queued cover reply plays through on side %d" % mercy.side)

func _busy(side: int) -> void:
	if side < 0:
		await _brace(1.0)
		_check(_route.subs.line() == OTHER and _route.subs.pending() == 2, "cover was behind an existing line")
	else:
		await _brace()
		_route.subs.say("TUR", OTHER, 1.0 / 60.0)
		_check(_route.subs.line() == COVER and _route.subs.pending() == 2, "cover was followed by unrelated speech")
	_route.subs.say("TUR", NEXT, 1.0 / 60.0)
	var visible := _route.subs.line()
	_key(KEY_L, false)
	await _frames(2)
	_check(_route.mercy.state == Mercy.State.MISSED and _route.subs.line() == visible and _route.subs.pending() == 4,
		"breaking a brace leaves busy speech in order on side %d" % side)
	await _retry()
	for i: int in 300:
		if _lines.size() >= 5:
			break
		await physics_frame
	var expected: Array = [OTHER, COVER, REAR, NEXT, MISSED] if side < 0 else [COVER, REAR, OTHER, NEXT, MISSED]
	_check(_lines == expected, "the busy lane plays all original lines in order on side %d" % side)

func _close() -> void:
	_arena.queue_free()
	await _frames(4)
	AzrakarChapter.reset()
	_route = null
	_lines.clear()
	DirAccess.remove_absolute(_path)
