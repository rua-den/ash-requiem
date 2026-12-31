extends SmokeBase
## A bot fights a campaign boss with one weapon, to show the fight can be finished with it and that the boss's own
## rules still hold. BOT, NOT HUMAN PLAY: Kane's health is refilled every tick (the damage that would have landed is
## counted), so a result says nothing about difficulty. The boss stands in a Lab room or its own test room, without
## the chapter route around it. Nocthar stands as his watch alone; Nocthar, Azrakar and Malachar also run through
## their routes in course_*.gd.
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/arsenal_boss_bot/duel_bot.gd -- \
##     [boss=varkhan,bragor,gharoth,nerissa,morthis,nocthar] [weapon=gauntlets,twin_blades,chain_whip,bow] [limit=seconds] [trace=1]

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const MORTHIS_ROOM := preload("res://game/campaign/morthis/boss/test_room.tscn")
const Watch := preload("res://game/campaign/nocthar/boss/watch.gd")
const Plan := preload("res://game/campaign/nocthar/logic/vault_plan.gd")
const BOSSES := {
	"varkhan": "res://game/campaign/maps/map_two_boss.tscn",
	"bragor": "res://game/campaign/bragor/boss/bragor.tscn",
	"gharoth": "res://game/campaign/gharoth/boss/gharoth.tscn",
	"nerissa": "res://game/campaign/nerissa/boss/nerissa.tscn",
	"morthis": "",
	"nocthar": "",
}
## Where the bot stands to attack. The katana is the control.
const REACH := {&"katana": 1.9, &"gauntlets": 1.4, &"twin_blades": 1.8, &"chain_whip": 3.0, &"bow": 5.0}
const LIMIT_SECONDS := 360

var _bosses: PackedStringArray = ["varkhan", "bragor", "gharoth", "nerissa", "morthis", "nocthar"]
var _weapons: PackedStringArray = ["gauntlets", "twin_blades", "chain_whip", "bow"]
var _room: Node3D
var _player: Node3D
var _boss: Node3D
var _taken := 0.0
var _grapples := 0
var _held: Dictionary = {}
var _trace := false
var _limit := LIMIT_SECONDS
var _seen_hits: Dictionary = {}

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("boss="):
			_bosses = arg.trim_prefix("boss=").split(",")
		elif arg.begins_with("limit="):
			_limit = int(arg.trim_prefix("limit="))
		elif arg == "trace=1":
			_trace = true
		elif arg.begins_with("weapon="):
			_weapons = arg.trim_prefix("weapon=").split(",")
	IsolatedUserConfig.begin("arsenal_duel")
	for boss in _bosses:
		for weapon in _weapons:
			await _fight(boss, StringName(weapon))
	IsolatedUserConfig.end()
	_finish("ARSENAL_DUEL_BOT")

func _fight(kind: String, weapon: StringName) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 11
	seed(11)
	_taken = 0.0
	_grapples = 0
	_held.clear()
	var subdued := [false]
	if kind == "morthis":
		_room = MORTHIS_ROOM.instantiate() as Node3D
		root.add_child(_room)
		current_scene = _room
		_player = _room.player
		_boss = _room.boss
		_boss.subdued.connect(func(_who: Node) -> void: subdued[0] = true)
	else:
		_room = ARENA.instantiate() as Node3D
		root.add_child(_room)
		current_scene = _room
		_room.set_physics_process(false) # no waves
		_player = _room.player
		await _frames(5)
	if kind == "nocthar":
		_boss = Watch.new()
		# His heel points are vault coordinates: shift him so they surround the middle of the Lab floor.
		_boss.position = -Plan.STATION_CENTER * Vector3(1, 0, 1)
		_room.add_child(_boss)
		_boss.yielded.connect(func() -> void: subdued[0] = true)
	elif kind != "morthis":
		_boss = _room._spawn_grunt(load(BOSSES[kind]), _player.motor.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -4)) as Node3D
		for signal_name: String in ["subdued", "yielded", "died"]:
			if _boss.has_signal(signal_name):
				_boss.connect(signal_name, func(_who: Variant = null) -> void: subdued[0] = true)
		if kind == "gharoth":
			var none: Array[StringName] = []
			_boss.shell(true, none)
		elif kind == "nerissa":
			_boss.shelter()
			_boss.reveal(_boss.global_position)
	input_target = _player
	_check(bool(_player.set_loadout(WeaponRegistry.build_loadout([weapon]))), "%s equips %s" % [kind, weapon])
	_player.damaged.connect(func(result: Dictionary) -> void: _taken += float(result.get("damage", 0.0)))
	_player.weapon_log.connect(func(event: String, _data: Dictionary) -> void:
		if event == "grapple":
			_grapples += 1)
	if kind == "morthis":
		_room.place_player(Vector3(0, 0, 0))
		_boss.begin()
	if kind == "nocthar":
		_boss.setup(_player, 11)
		_boss.begin(false)
	await _frames(12)
	var ticks := 0
	var next := 0
	var swings := 0
	var release_heavy := -1
	var lowest_y := 0.0
	var farthest := 0.0
	while ticks < _limit * 60 and not subdued[0]:
		_player.health = _player.max_health
		if release_heavy >= 0 and ticks >= release_heavy:
			release_heavy = -1
			_key(KEY_K, false)
		if kind == "morthis" and _boss.state == AshMorthis.State.LAST_KNOT:
			_room.mark_knot()
		if kind == "nocthar":
			_boss.advance(1.0 / 60.0)
		var target := _target(kind)
		if target != null:
			var to: Vector3 = (target.global_position - _player.motor.global_position) * Vector3(1, 0, 1)
			var reach := float(REACH.get(weapon, 1.8))
			if to.length() > reach:
				_steer(to)
			else:
				_steer(Vector3.ZERO)
				if ticks >= next and release_heavy < 0:
					if _player.is_neutral() and to.length_squared() > 0.01:
						_player.motor.facing = to.normalized()
					swings += 1
					# Lights take a strung body down to slack; only a heavy (or an Issen, launcher, slam) finishes it.
					var slack: bool = kind == "morthis" and target != _boss and bool(target.call("is_slack"))
					if swings % 4 == 0 or slack:
						# A held press: the bow draws, the others swing their heavy.
						_key(KEY_K, true)
						release_heavy = ticks + (70 if weapon == &"bow" else 2)
						next = ticks + (102 if weapon == &"bow" else 34)
					else:
						_tap(KEY_J)
						next = ticks + 15
		else:
			_steer(Vector3.ZERO)
		lowest_y = minf(lowest_y, _player.motor.global_position.y)
		farthest = maxf(farthest, Vector2(_player.motor.global_position.x, _player.motor.global_position.z).length())
		await physics_frame
		ticks += 1
		if _trace and kind == "morthis":
			_print_string_hits(ticks)
	_steer(Vector3.ZERO)
	_key(KEY_K, false)
	var receiver: HitReceiver = _boss.pool if kind == "nocthar" else _boss.receiver
	var extra := ""
	if kind == "bragor":
		extra = " plates_left=%d" % _boss.plates_left
	if kind == "morthis":
		extra = " state=%s phase=%d strung=%d" % [_boss.get_state_label(), _boss.phase, _boss.strung_bodies().size()]
	print("DUEL boss=%s weapon=%s result=%s seconds=%.1f health=%.0f/%.0f hits=%d taken=%.0f grapples=%d lowest_y=%.2f farthest=%.1f%s" % [
		kind, weapon, "beaten" if subdued[0] else "NOT BEATEN", ticks / 60.0, receiver.health, receiver.max_health,
		receiver.hit_count, _taken, _grapples, lowest_y, farthest, extra])
	_check(subdued[0], "%s can be beaten with %s" % [kind, weapon])
	input_target = null
	_room.queue_free()
	for i in 10:
		await physics_frame
	Engine.time_scale = 1.0

## Every accepted hit on a strung body, and the state it left the body in.
func _print_string_hits(ticks: int) -> void:
	for body: Node in _room.enemies:
		if body == _boss or not is_instance_valid(body) or not body.has_method("is_slack"):
			continue
		var count: int = body.receiver.hit_count
		if int(_seen_hits.get(body.get_instance_id(), 0)) == count:
			continue
		_seen_hits[body.get_instance_id()] = count
		var event: Dictionary = body.receiver.last_event
		print("HIT t=%d id=%d %s %.0f->%.0f slack=%s dead=%s" % [ticks, body.stable_id, event.get("style_event"),
			event.get("health_before", -1), event.get("health_after", -1), body.is_slack(), body.is_dead()])

## The boss, or for Morthis the nearest strung body while any stands (his strings protect him).
func _target(kind: String) -> Node3D:
	if kind == "nocthar":
		return null if _boss.darkened else _boss.forms[_boss.real_slot]
	if kind != "morthis":
		return _boss
	var best: Node3D = null
	var best_distance := INF
	for body: Node in _room.enemies:
		# Plate 0730 cannot be cut from below and does not hold him up.
		if body == _boss or not is_instance_valid(body) or body.is_dead() or bool(body.get("uncuttable")):
			continue
		var distance: float = (body as Node3D).global_position.distance_to(_player.motor.global_position)
		if distance < best_distance:
			best = body as Node3D
			best_distance = distance
	return best if best != null else _boss

func _steer(world: Vector3) -> void:
	var direction := world.normalized()
	var x := direction.dot(_player.camera_right)
	var y := direction.dot(_player.camera_back)
	for row: Array in [[KEY_D, x > 0.38], [KEY_A, x < -0.38], [KEY_S, y > 0.38], [KEY_W, y < -0.38]]:
		if _held.get(row[0], false) != row[1]:
			_held[row[0]] = row[1]
			_key(row[0], row[1])
