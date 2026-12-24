extends SceneTree
## A whole Garden run, map III's entry to the boss room and Results, played by a bot with the player's own keys.
## BOT NUMBERS, NOT HUMAN PLAY. No teleports, no injected damage: it walks the layout's paths, fights through the
## input collector, presses the interact key, and after a death takes Results' Retry from the checkpoint.
## Run it through tests/tools/garden_bot/run_garden_bot.py, which gives every job a private user directory:
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/garden_bot/garden_bot.gd -- \
##     branch=U n1=1 seed=1 profile=standard out=<result.json> scratch=<dir>
## profile=weak plays a poorer fighter: the same walking and attacking, but it never dodges, guards or jumps.
## weapon=katana|gauntlets|bow|chain_whip arms Kane after each map load. The shipped chapter only gives Vesper (katana),
## so the other three are a measurement, not something a player can do. reach=<m> overrides how close it stands, which
## separates a stance from a weapon. absorb=0 never presses the absorb key.
## pictures=<dir> (windowed, not --headless) also saves screenshots at the real camera along the way.

## Defence: the share of incoming attacks it answers, the share of answers that are a dodge (else a guard) and how
## long before the blow it presses (uniform seconds).
const REACT_CHANCE := 0.7
const DODGE_SHARE := 0.45
const LEAD_MIN := 0.04
const LEAD_MAX := 0.30
## How close each weapon stands before it swings (metres).
const REACH := {"katana": 2.0, "gauntlets": 1.3, "chain_whip": 3.5, "bow": 7.0}
## A bow or whip that has landed nothing for this long walks in: something is between it and the foe.
const CLOSE_IN_TICKS := 60 * 6
const CLOSE_IN_M := 1.5
const MELEE_THREAT_M := 3.6
const GROUP_LIMIT_TICKS := 60 * 240
const TRAVEL_LIMIT_TICKS := 60 * 60
const RUN_LIMIT_TICKS := 60 * 60 * 25
const MAX_DEATHS := 12
## Script name of an enemy -> its letter in the plan's tables.
const KINDS := {"grunt": "G", "lancer": "P", "burster": "X", "caster": "C", "assassin": "A", "chainbearer": "R", "kagari_demon": "K"}

var _branch := "U"
var _n1 := true
var _seed := 1
var _profile := "standard"
var _weapon := "katana"
var _souls_on := true
var _reach := 0.0
var _out := ""
var _scratch := ""
var _pictures := ""

var _arena: Node
var _player: Node3D
var _route: Variant
var _attack_rng := RandomNumberGenerator.new()
var _defence_rng := RandomNumberGenerator.new()
var _tick := 0
var _held: Dictionary = {}
var _queue: Array[Dictionary] = []
var _busy_until := 0
var _guard_until := -1
var _absorb_until := -1
var _threats: Dictionary = {}
var _tasks: Array[Dictionary] = []
var _task := 0
var _stuck_at := Vector3.ZERO
var _stuck_ticks := 0
var _detour_until := -1
var _detour_side := 1.0
## group -> {attempts, ticks, damage, deaths, hits}
var _groups: Dictionary = {}
## "actor/attempt" -> {group, kind, body, started, delivered, was_active, dead}: one row per enemy that entered a fight.
var _foes: Dictionary = {}
## body instance id -> style of the last hit it took.
var _last_hit: Dictionary = {}
var _order: Array[String] = []
var _group := ""
var _attempt := 0
var _group_ticks := 0
var _idle_ticks := 0
var _deaths := 0
var _falls := 0
var _damage_total := 0.0
var _max_alive := 0
var _max_tokens_over := 0
var _interactions: Array[String] = []
var _maps: Array[int] = []
var _shot: Dictionary = {}
var _zones_seen := 0
var _zone_ids: Dictionary = {}
var _problem := ""
var _last_health := 0.0
var _lowest := INF
var _lowest_group := ""
var _soul_heal := 0.0
var _soul_count := 0
var _progress_tick := 0
var _fall_log: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"branch": _branch = pair[1]
			"n1": _n1 = pair[1] != "0"
			"seed": _seed = int(pair[1])
			"profile": _profile = pair[1]
			"weapon": _weapon = pair[1]
			"absorb": _souls_on = pair[1] != "0"
			"reach": _reach = float(pair[1])
			"out": _out = pair[1]
			"scratch": _scratch = pair[1]
			"pictures": _pictures = pair[1]
	call_deferred("_run")


## Every file the game could write goes into the scratch folder. The runner also gives the process a private HOME.
func _isolate() -> void:
	IsolatedUserConfig.begin("garden_bot")
	InputSettings.config_path = _scratch.path_join("input.cfg")
	CharacterRegistry.config_path = _scratch.path_join("character.cfg")
	WeaponRegistry.config_path = _scratch.path_join("loadout.cfg")
	SkillProfile.config_path = _scratch.path_join("skills.cfg")
	RunRecords.config_path = _scratch.path_join("records.cfg")
	PlaytestLogger.log_dir = _scratch.path_join("playtest_logs")
	VeyrChapter.save_path = _scratch.path_join("veyr.cfg")
	GardenChapter.save_path = _scratch.path_join("garden.cfg")
	SkillRuntime.profile = null
	GameSettings.reload()


func _run() -> void:
	if _out.is_empty() or _scratch.is_empty() or _branch not in ["U", "D"] or _profile not in ["standard", "weak"] \
			or not REACH.has(_weapon):
		printerr("GARDEN_BOT needs out=, scratch=, branch=U|D, profile=standard|weak and a known weapon=")
		quit(2)
		return
	_isolate()
	_attack_rng.seed = hash("garden attack %d" % _seed)
	_defence_rng.seed = hash("garden defence %d" % _seed)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = _seed
	seed(_seed)
	if not _pictures.is_empty():
		DirAccess.make_dir_recursive_absolute(_pictures)
		root.size = Vector2i(1280, 720)
	if not await _enter_chapter():
		return
	while _tick < RUN_LIMIT_TICKS and _problem.is_empty():
		if not is_instance_valid(_arena) or current_scene != _arena:
			await _enter_map()
			continue
		if await _interlude():
			continue
		if bool(_arena.get("finished")):
			var summary: Dictionary = _arena.get("_last_summary")
			if String(summary.get("outcome", "")) != "DEFEAT":
				break
			await _die()
			continue
		_observe()
		await _picture_moments()
		_think()
		await physics_frame
		_tick += 1
	await _finish_run()


# ---- hooks for journey_bot.gd ------------------------------------------------

## Straight into map III with a new run.
func _enter_chapter() -> bool:
	CampaignBook.chapter = GardenChapter.ID
	if GardenChapter.resume() != OK:
		printerr("GARDEN_BOT cannot start a run")
		quit(2)
		return false
	change_scene_to_file(GardenChapter.destination())
	await _enter_map()
	return true


## True when something other than the fight had the frame.
func _interlude() -> bool:
	return false


func _press_retry() -> void:
	_arena.call("restart")


func _after_run(_result: Dictionary) -> void:
	pass


## Waits for the next arena to be ready and plans its map.
func _enter_map() -> void:
	_release_all()
	for i in 1200:
		await process_frame
		if current_scene != null and current_scene != _arena and current_scene.get("ready_ok") == true:
			break
	if current_scene == null or current_scene.get("ready_ok") != true:
		_problem = "no arena"
		return
	_arena = current_scene
	_player = _arena.get("player") as Node3D
	_route = _arena.get("_campaign_route")
	_player.connect("damaged", _on_damaged)
	if _weapon != "katana" and not _player.call("set_loadout", WeaponRegistry.build_loadout([StringName(_weapon)])):
		_problem = "cannot arm " + _weapon
		return
	(_arena.get("souls") as AshSoulDirector).absorbed.connect(_on_absorbed)
	_last_health = float(_player.get("health"))
	var stage := int(_arena.get("campaign_stage"))
	if not _maps.has(stage):
		_maps.append(stage)
	_plan(stage)
	_task = _nearest_task()
	_threats.clear()
	_busy_until = _tick
	_guard_until = -1
	for i in 20:
		await physics_frame
		_tick += 1
	if not _pictures.is_empty() and stage == 3 and not _shot.has("entry"):
		await _picture("entry")


func _plan(stage: int) -> void:
	_tasks.clear()
	var layout: Variant = _route.layout
	if stage == 3:
		for point: Vector3 in layout.path("road"):
			_walk_task(point)
			if _n1 and point == layout.point("07d"):
				var ledge: PackedVector3Array = layout.path("ledge")
				for spur: Vector3 in ledge:
					_walk_task(spur)
				_tasks.append({"use": "T05"})
				ledge.reverse()
				for spur: Vector3 in ledge:
					_walk_task(spur)
		_tasks.append({"use": "map_exit"})
	else:
		for point: Vector3 in layout.path("approach"):
			_walk_task(point)
		for point: Vector3 in layout.path(_branch):
			_walk_task(point)
			if point == layout.point("T06"):
				_tasks.append({"use": "T06"})
		var court: PackedVector3Array = layout.path("court")
		for index in court.size():
			_walk_task(court[index])
			if index < court.size() - 1 and court[index] == layout.point("08c"):
				_walk_task(Vector3(3.4, 4.0, -86.2))
				_tasks.append({"use": "winch"})
			if court[index] == layout.point("09"):
				break


## A group's marker is its entry line: aim a little past it, so arriving also crosses it.
func _walk_task(point: Vector3) -> void:
	var layout: Variant = _route.layout
	for id: String in layout.areas:
		if point == layout.point(id):
			point += Vector3(0.0, 0.0, -0.9)
	_tasks.append({"walk": point})


## After a load or a Retry: take the plan up at the step nearest where Kane stands.
func _nearest_task() -> int:
	var best := 0
	var distance := INF
	for index in _tasks.size():
		if _tasks[index].has("walk"):
			var at: Vector3 = _tasks[index]["walk"]
			var here := at.distance_to(_player.motor.global_position - Vector3.UP * 0.9)
			if here < distance - 0.01:
				distance = here
				best = index
	return best


func _die() -> void:
	_deaths += 1
	print("DIED in '%s' at %.1f s %s" % [_group, _tick / 60.0, _alive_report()])
	if _groups.has(_group):
		_groups[_group]["deaths"] += 1
	if _deaths > MAX_DEATHS:
		_problem = "gave up after %d deaths, last in %s" % [_deaths, _group]
		return
	_group = ""
	var dead := _arena
	_release_all()
	await _press_retry()
	for i in 1200:
		await process_frame
		if current_scene != null and current_scene != dead and current_scene.get("ready_ok") == true:
			break
	_arena = null
	await _enter_map()


## What each enemy did with its turn: attacks begun (the tell was shown) and attacks carried through to the blow.
func _watch_foes() -> void:
	for enemy: Node3D in _arena.get("grunts"):
		if not enemy.has_meta(&"garden_actor"):
			continue
		var actor := String(enemy.get_meta(&"garden_actor"))
		var attempt := int(enemy.get_meta(&"garden_attempt"))
		var key := "%s/%d" % [actor, attempt]
		if not _foes.has(key):
			_foes[key] = {"actor": actor, "attempt": attempt, "group": actor.get_slice(".", 1), "body": enemy,
				"kind": KINDS.get(_kind(enemy), _kind(enemy)), "started": 0, "delivered": 0, "was_active": false, "dead": false,
				"state": "", "spawn_tick": _tick, "lived_ticks": 0, "windup_at": 0.0, "stops": [], "death": ""}
			_last_hit.erase(enemy.get_instance_id())
			if enemy.has_signal(&"hit_taken") and not enemy.hit_taken.is_connected(_on_foe_hit):
				enemy.hit_taken.connect(_on_foe_hit)
	for row: Dictionary in _foes.values():
		if not is_instance_valid(row.body):
			continue
		var body: Node3D = row.body
		# A pooled body that has been given to another enemy no longer speaks for this one.
		if String(body.get_meta(&"garden_actor", "")) != row.actor or int(body.get_meta(&"garden_attempt", -1)) != row.attempt:
			continue
		_trace(row, body)
		var started: Variant = body.get("attacks_started")
		if started != null:
			row.started = maxi(row.started, int(started))
		if body is AshBurster:  # it dies on the tick it strikes, so its blow is read from the mark it leaves
			row.delivered = 1 if body.has_meta(AshBurster.SELF_BURST) else int(row.delivered)
		else:
			var active: bool = String(body.call("get_state_label")) == "active"
			if active and not bool(row.was_active):
				row.delivered += 1
			row.was_active = active
		row.dead = bool(row.dead) or bool(body.call("is_dead"))


func _on_absorbed(count: int, heal: float) -> void:
	_soul_count += count
	var gained := clampf(float(_player.get("health")) - _last_health, 0.0, heal)
	_soul_heal += gained
	_last_health = float(_player.get("health"))
	if _groups.has(_group):
		_groups[_group]["soul_heal"] += gained


func _note_health() -> void:
	_last_health = float(_player.get("health"))
	if _groups.has(_group):
		_groups[_group]["lowest"] = minf(_groups[_group]["lowest"], _last_health)
	if _last_health < _lowest:
		_lowest = _last_health
		_lowest_group = _group if not _group.is_empty() else "travel"


func _on_foe_hit(body: Node, event: Dictionary) -> void:
	_progress_tick = _tick
	_last_hit[body.get_instance_id()] = String(event.get("style_event", "?"))


## Read only. How a telegraphed attack that never landed its blow ended (state it went to, the last hit on the body,
## how far the windup had got, Kane's distance), and what killed the body.
func _trace(row: Dictionary, body: Node3D) -> void:
	var state := String(body.call("get_state_label"))
	var last: String = _last_hit.get(body.get_instance_id(), "none")
	if String(row.state).begins_with("windup") and not state.begins_with("windup") and not state.begins_with("active") \
			and not body.has_meta(AshBurster.SELF_BURST):
		row.stops.append("%s by %s at %.2f s, %.1f m" % [state, last, row.windup_at, _flat(body.global_position).length()])
	if state.begins_with("windup"):
		row.windup_at = body.get("_timer") if body.get("_timer") != null else 0.0
	if state == "dead" and row.state != "dead":
		row.death = last
		row.lived_ticks = _tick - int(row.spawn_tick)
	row.state = state


func _observe() -> void:
	_watch_foes()
	_note_health()
	var run: Variant = _route.run
	var group: String = run.active_group
	var alive := 0
	for enemy: Node3D in _arena.get("grunts"):
		if not enemy.is_dead():
			alive += 1
	_max_alive = maxi(_max_alive, alive)
	var director: Node = _arena.get("director")
	_max_tokens_over = maxi(_max_tokens_over, director.attacker_count() - director.max_attackers)
	for zone: Node in get_nodes_in_group(&"garden_still_zones"):
		if not _zone_ids.has(zone.get_instance_id()):
			_zone_ids[zone.get_instance_id()] = true
			_zones_seen += 1
	var falls := int(_arena.get("player_falls")) + int(_arena.get("enemy_falls"))
	if falls > _falls:
		_falls = falls
		_fall_log.append("%s at %.1f s (player %d, enemy %d)" % [group if not group.is_empty() else "travel", _tick / 60.0,
			int(_arena.get("player_falls")), int(_arena.get("enemy_falls"))])
	if group.is_empty():
		_group = ""
		_idle_ticks += 1
		if _idle_ticks > TRAVEL_LIMIT_TICKS:
			_problem = "stuck travelling at %s, step %d of %d" % [_player.motor.global_position, _task, _tasks.size()]
		return
	if group != _group or run.active_attempt != _attempt:
		_group = group
		_attempt = run.active_attempt
		_group_ticks = 0
		_progress_tick = _tick
		if not _groups.has(group):
			_groups[group] = {"attempts": 0, "ticks": 0, "damage": 0.0, "deaths": 0, "hits": 0, "by": {}, "hit": {}, "answered": {},
				"lowest": float(_player.get("health")), "soul_heal": 0.0, "dry_ticks": 0}
			_order.append(group)
		_groups[group]["attempts"] += 1
		print("GROUP %s try %d at %.1f s hp=%.0f" % [group, _groups[group]["attempts"], _tick / 60.0, _player.get("health")])
	_idle_ticks = 0
	_group_ticks += 1
	_groups[group]["ticks"] += 1
	_groups[group]["dry_ticks"] = maxi(_groups[group]["dry_ticks"], _tick - _progress_tick)
	if _group_ticks > GROUP_LIMIT_TICKS:
		_problem = "stuck in %s: %s" % [group, str(_alive_report())]


func _alive_report() -> Array[String]:
	var out: Array[String] = ["kane %s hp=%.0f" % [_player.motor.global_position, _player.get("health")]]
	for enemy: Node3D in _arena.get("grunts"):
		var receiver: Variant = enemy.get("receiver")
		out.append("%s %s %s hp=%s" % [_kind(enemy), enemy.get_state_label(), enemy.global_position,
			"?" if receiver == null else "%.0f" % receiver.health])
	return out


func _kind(enemy: Node) -> String:
	return (enemy.get_script() as Script).resource_path.get_file().get_basename()


func _on_damaged(result: Dictionary) -> void:
	var damage := float(result.get("damage", 0.0))
	if _groups.has(_group):
		var tag := String(result.get("attack", "?"))
		var into: Dictionary = _groups[_group]["hit" if String(result.get("outcome", "")) == "hit" else "answered"]
		into[tag] = int(into.get(tag, 0)) + 1
	if damage <= 0.0:
		return
	_damage_total += damage
	_note_health()
	if _groups.has(_group):
		var row: Dictionary = _groups[_group]
		row["damage"] += damage
		row["hits"] += 1
		var attack := String(result.get("attack", "?"))
		row["by"][attack] = float(row["by"].get(attack, 0.0)) + damage


# ---------------------------------------------------------------- input

func _send(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)


func _hold(code: int, on: bool) -> void:
	if bool(_held.get(code, false)) == on:
		return
	_held[code] = on
	_send(code, on)


func _release_all() -> void:
	_queue.clear()
	if is_instance_valid(_player):
		for code: int in _held.keys():
			_hold(code, false)
	_held.clear()


func _press(code: int, delay: int = 0, length: int = 2) -> void:
	_queue.append({"at": _tick + delay, "code": code, "pressed": true})
	_queue.append({"at": _tick + delay + length, "code": code, "pressed": false})


func _run_queue() -> void:
	var later: Array[Dictionary] = []
	for row in _queue:
		if int(row.at) <= _tick:
			_hold(int(row.code), bool(row.pressed))
		else:
			later.append(row)
	_queue = later


## The interact key goes through Input, which is what the route reads.
func _interact_key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_G
	event.keycode = KEY_G
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _steer(world: Vector3) -> void:
	var x := 0.0
	var y := 0.0
	if world.length_squared() > 0.0001:
		var dir := world.normalized()
		x = dir.dot(_player.camera_right)
		y = dir.dot(_player.camera_back)
	_hold(KEY_D, x > 0.38)
	_hold(KEY_A, x < -0.38)
	_hold(KEY_S, y > 0.38)
	_hold(KEY_W, y < -0.38)


## Toward a point, going round whatever stops it.
func _walk_toward(off: Vector3) -> void:
	if _tick < _detour_until:
		_steer(off.normalized().rotated(Vector3.UP, _detour_side * PI * 0.5) + off.normalized() * 0.2)
		return
	_steer(off)
	_stuck_ticks += 1
	if _stuck_ticks >= 30:
		var here: Vector3 = _player.motor.global_position
		if here.distance_to(_stuck_at) < 0.4:
			_detour_side = -_detour_side
			_detour_until = _tick + 25
		_stuck_at = here
		_stuck_ticks = 0


# ---------------------------------------------------------------- behaviour

func _flat(at: Vector3) -> Vector3:
	var off: Vector3 = at - _player.motor.global_position
	return Vector3(off.x, 0.0, off.z)


func _target() -> Node3D:
	var best: Node3D = null
	var score := INF
	for enemy: Node3D in _arena.get("grunts"):
		if enemy.is_dead():
			continue
		var value := _flat(enemy.global_position).length()
		if enemy is AshCaster:
			value -= 2.5
		if value < score:
			score = value
			best = enemy
	return best


func _think() -> void:
	_run_queue()
	if _player.is_dead():
		return
	if _profile != "weak" and _defend():
		return
	if _tick < _guard_until:
		_steer(Vector3.ZERO)
		return
	_hold(KEY_L, false)
	if not _route.run.active_group.is_empty():
		_fight()
		return
	_travel()


func _travel() -> void:
	if _absorb():
		return
	if _task >= _tasks.size():
		_steer(Vector3.ZERO)
		return
	var task: Dictionary = _tasks[_task]
	if task.has("use"):
		_use(task["use"])
		return
	var at: Vector3 = task["walk"]
	var off := _flat(at)
	if off.length() < 0.7 and absf(at.y + 0.9 - _player.motor.global_position.y) < 1.2:
		_task += 1
		return
	_walk_toward(off)


## Stand by the marker, press the interact key, move on. A thing that is not on offer is skipped.
func _use(id: String) -> void:
	var at: Vector3 = _route.layout.point(id)
	var off := _flat(at)
	if off.length() > 1.6:
		_walk_toward(off)
		return
	_steer(Vector3.ZERO)
	if _busy_until > _tick:
		return
	var run: Variant = _route.run
	var offered: bool
	match id:
		"winch": offered = not run.gate_open("winch") and run.cleared_groups.has("08c")
		"map_exit": offered = run.cleared_groups.has("07g")
		_: offered = run.can_open_chest(id)
	if not offered:
		_task += 1
		return
	if not _pictures.is_empty() and id == "winch" and not _shot.has("winch"):
		return  # taken first
	print("USE %s at %.1f s" % [id, _tick / 60.0])
	_interact_key(true)
	_interact_key.call_deferred(false)
	_interactions.append(id)
	_busy_until = _tick + 20
	if id != "map_exit":
		_task += 1


func _fight() -> void:
	if _absorb():
		return
	var target := _target()
	if target == null:
		_steer(Vector3.ZERO)
		return
	var off := _flat(target.global_position)
	var mid_step := _tick < _busy_until
	var reach: float = _reach if _reach > 0.0 else float(REACH[_weapon])
	if _weapon in ["bow", "chain_whip"] and _tick - _progress_tick > CLOSE_IN_TICKS:
		reach = minf(reach, CLOSE_IN_M)
	if off.length() > reach:
		_walk_toward(off)
		return
	_stuck_ticks = 0
	var facing: Vector3 = _player.motor.facing
	_steer(off if facing.dot(off.normalized()) < 0.6 else Vector3.ZERO)
	if mid_step:
		return
	if _weapon == "bow":
		_shoot()
		return
	var presses := 3 + _attack_rng.randi_range(0, 1)
	for i in presses:
		_press(KEY_J, i * 14)
	var end := presses * 14 + 6
	var roll := _attack_rng.randf()
	if roll < 0.3:
		_press(KEY_K, end, 2)
		end += 40
	else:
		end += 14
	_busy_until = _tick + end


## Light shots, and sometimes a full draw of the heavy.
func _shoot() -> void:
	if _attack_rng.randf() < 0.3:
		_press(KEY_K, 0, 70)
		_busy_until = _tick + 90
		return
	_press(KEY_J)
	_busy_until = _tick + 26


# ---------------------------------------------------------------- defence

## One decision per incoming attack, from its own seeded stream.
func _defend() -> bool:
	var seen: Dictionary = {}
	var kane: Vector3 = _player.motor.global_position
	for enemy: Node3D in _arena.get("grunts"):
		if enemy.is_dead() or not enemy.has_method("get_threat"):
			continue
		var threat: Dictionary = enemy.call("get_threat")
		if not bool(threat.get("threatening", false)) or bool(threat.get("ranged", false)):
			continue
		var limit := MELEE_THREAT_M
		if enemy is AshLancer:
			limit = (enemy as AshLancer)._t().lane_reach
		elif enemy is AshAssassin:
			limit = 5.0
		elif enemy is AshChainbearer:
			limit = 4.0
		var bursting := enemy is AshGardenKagari and String(enemy.call("get_state_label")).begins_with("burst")
		if enemy is AshGardenKagari:
			var ring: AshGardenLowArc = enemy.get("burst" if bursting else "arc")
			if not is_instance_valid(ring) or not ring.contains(kane):
				continue
			limit = 6.0
		limit = _threat_limit(enemy, limit)
		if _flat(enemy.global_position).length() > limit:
			continue
		var key := "e%d" % int(enemy.get("stable_id"))
		seen[key] = true
		if _answer(key, float(threat.seconds_to_strike), _flat(enemy.global_position), enemy is AshBurster or bursting, enemy is AshLancer):
			return true
	for child in _arena.get_children():
		var speed := 0.0
		var heading := Vector3.ZERO
		if child is AshCasterBolt:
			var bolt := child as AshCasterBolt
			if AshGardenStillZone.is_held(bolt):
				continue
			speed = bolt.velocity.length()
			heading = bolt.velocity.normalized()
		elif child is AshGardenArrow and not _route.field.kept.has(child):
			var arrow := child as AshGardenArrow
			if arrow.slipped or (arrow.is_held() and not arrow.is_blinking()):
				continue
			speed = arrow.def.speed_mps
			heading = arrow.direction
		else:
			continue
		var off := _flat((child as Node3D).global_position)
		var ahead := -off.dot(heading)
		var aside := (-off - heading * ahead).length()
		if speed <= 0.0 or ahead < 0.0 or aside > 0.75 or ahead > 9.0:
			continue
		var wait := 0.0
		if child is AshGardenArrow and (child as AshGardenArrow).is_held():
			wait = (child as AshGardenArrow).hold_left / 60.0
		var key := "p%d" % child.get_instance_id()
		seen[key] = true
		if _answer(key, wait + maxf(ahead - 0.6, 0.0) / speed, off, false, child is AshGardenArrow):
			return true
	for key: String in _threats.keys():
		if not seen.has(key):
			_threats.erase(key)
	return false


## How near a threatening enemy must be before it is answered (journeys with other enemies widen it).
func _threat_limit(_enemy: Node3D, limit: float) -> float:
	return limit


## True on the tick the bot acts.
func _answer(key: String, seconds: float, off: Vector3, blast: bool, aside: bool) -> bool:
	var plan: Dictionary = _threats.get(key, {})
	if plan.is_empty() or seconds > float(plan.seconds) + 0.1:
		var react := _defence_rng.randf() < REACT_CHANCE
		var dodge := _defence_rng.randf() < DODGE_SHARE
		var lead := _defence_rng.randf_range(LEAD_MIN, LEAD_MAX)
		var side := 1.0 if _defence_rng.randf() < 0.5 else -1.0
		plan = {"react": react, "dodge": dodge, "lead": lead, "side": side, "done": false, "seconds": seconds}
		_threats[key] = plan
	plan.seconds = seconds
	if not bool(plan.react) or bool(plan.done) or seconds > float(plan.lead):
		return false
	plan.done = true
	_release_all()
	_absorb_until = -1
	_busy_until = _tick + 20
	if bool(plan.dodge) or blast or aside:
		_steer(-off if blast else Vector3(-off.z, 0.0, off.x) * float(plan.side))
		_press(KEY_F)
		_run_queue()
	else:
		_steer(off)
		_hold(KEY_L, true)
		_guard_until = _tick + int(seconds * 60.0) + 10
		_busy_until = _guard_until
	return true


# ---------------------------------------------------------------- souls

func _absorb() -> bool:
	if not _souls_on:
		return false
	var souls: AshSoulDirector = _arena.get("souls")
	if souls.rules.absorbing:
		_steer(Vector3.ZERO)
		return true
	if _tick < _absorb_until:
		_steer(Vector3.ZERO)
		return true
	if _tick < _busy_until or float(_player.get("health")) >= float(_player.get("max_health")) \
			or not souls.rules.souls.any(func(soul: Dictionary) -> bool: return int(soul["arrive_tick"]) < 0):
		return false
	var target := _target()
	if target != null and _flat(target.global_position).length() < 3.0:
		return false
	if not String(_player.call("get_state_label")) in ["idle", "move"]:
		return false
	_release_all()
	_press(KEY_C, 4)
	_absorb_until = _tick + 12
	return true


# ---------------------------------------------------------------- pictures and result

func _picture_moments() -> void:
	if _pictures.is_empty():
		return
	var run: Variant = _route.run
	var group: String = run.active_group
	if group == "07a" and _group_ticks == 45:
		await _picture("fight_07a")
	if group == "07g" and _group_ticks == 100:
		await _picture("fight_map3_07g")
	if group == "08a" and _group_ticks == 90:
		await _picture("zone_08a")
	if group == "08c" and _group_ticks == 130:
		await _picture("fight_map4_08c")
	if group == "09" and _group_ticks == 30:
		await _picture("boss_entry")
	if group == "09" and _group_ticks == 260:
		await _picture("boss_fight")
	if group == "07e" and _group_ticks == 60:
		await _picture("story_arrow_07e")
	if int(_arena.get("campaign_stage")) == 4:
		var foot: Vector3 = _player.motor.global_position
		if group.is_empty() and run.cleared_groups.has("08b") and foot.z < -22.0 and foot.z > -26.0:
			await _picture("fork")
		if group.is_empty() and _task < _tasks.size() and _tasks[_task].get("use", "") == "winch" \
				and _flat(_route.layout.point("winch")).length() <= 1.6:
			await _picture("winch")


func _picture(name: String) -> void:
	if _shot.has(name):
		return
	_shot[name] = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(_pictures.path_join(name + ".png"))
	print("PICTURE ", name)


func _finish_run() -> void:
	_release_all()
	var outcome := "STUCK"
	var checkpoint := ""
	var run: Variant = null
	if is_instance_valid(_arena):
		if bool(_arena.get("finished")):
			outcome = String((_arena.get("_last_summary") as Dictionary).get("outcome", "?"))
		run = _route.run
		checkpoint = run.local_checkpoint()
	if not _pictures.is_empty() and outcome == "VICTORY":
		for i in 30:
			await process_frame
		await _picture("results")
	var rows: Array = []
	for id: String in _order:
		var row: Dictionary = _groups[id]
		rows.append({"group": id, "attempts": row.attempts, "seconds": snappedf(row.ticks / 60.0, 0.1),
			"damage": snappedf(row.damage, 0.1), "hits": row.hits, "deaths": row.deaths, "damage_by": row.by,
			"hit_by": row.hit, "answered_by": row.answered, "lowest_health": snappedf(row.lowest, 0.1),
			"soul_heal": snappedf(row.soul_heal, 0.1), "longest_dry_s": snappedf(row.dry_ticks / 60.0, 0.1),
			"enemies": _foe_rows(id)})
	var result := {
		"source": "BOT (tests/tools/garden_bot), not human play",
		"seed": _seed, "profile": _profile, "weapon": _weapon, "absorb": _souls_on, "reach": _reach,
		"lowest_health": snappedf(_lowest, 0.1), "lowest_group": _lowest_group, "soul_heal": snappedf(_soul_heal, 0.1),
		"souls_absorbed": _soul_count, "fall_log": _fall_log,
		"max_health": float(_player.get("max_health")) if is_instance_valid(_player) else 0.0, "branch": _branch, "n1": _n1, "outcome": outcome, "problem": _problem,
		"sim_s": snappedf(_tick / 60.0, 0.1), "deaths": _deaths, "damage_total": snappedf(_damage_total, 0.1),
		"falls": _falls, "groups": rows, "maps": _maps, "checkpoint": checkpoint,
		"seal": run != null and run.has_entitlement("Garden.Seal.II"), "chapter_complete": run != null and run.chapter_complete,
		"interactions": _interactions, "max_alive": _max_alive, "max_tokens_over_limit": _max_tokens_over,
		"zones_seen": _zones_seen,
		"isolation": {"user_data_dir": OS.get_user_data_dir(), "blocked_real_writes": UserConfig.blocked_count},
	}
	await _after_run(result)
	var file := FileAccess.open(_out, FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	print("GARDEN_BOT_DONE profile=%s branch=%s n1=%s seed=%d %s sim=%.1f deaths=%d %s" % [_profile, _branch, _n1, _seed, outcome,
		_tick / 60.0, _deaths, _problem])
	quit(0 if outcome == "VICTORY" else 1)


## Per kind in one group, over every attempt: enemies fielded, attacks begun, blows carried through, enemies that
## died without ever beginning one.
func _foe_rows(group: String) -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in _foes.values():
		if row.group != group:
			continue
		if not out.has(row.kind):
			out[row.kind] = {"fielded": 0, "started": 0, "delivered": 0, "died": 0, "died_silent": 0, "stops": [],
				"deaths": []}
		var sum: Dictionary = out[row.kind]
		sum["fielded"] += 1
		sum["started"] += row.started
		sum["delivered"] += row.delivered
		sum["died"] += int(row.dead)
		sum["died_silent"] += int(row.dead and row.started == 0)
		sum["stops"].append_array(row.stops)
		if row.dead:
			sum["deaths"].append("%s after %.1f s%s" % [row.death, row.lived_ticks / 60.0, " silent" if row.started == 0 else ""])
	return out
