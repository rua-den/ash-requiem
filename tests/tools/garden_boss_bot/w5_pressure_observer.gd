extends SceneTree
## A bot fights demon Kagari in the fountain court with Kane's own controls. BOT NUMBERS, NOT HUMAN PLAY: they show
## that the fight can be answered and roughly how it paces, not how hard it is for a person.
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/garden_boss_bot/boss_bot.gd -- \
##     weapon=katana seeds=1,2,3,4,5 [style=cautious] [defence=off] [out=<results.json>]
## style=press (default) attacks whenever it is in reach. style=cautious waits a few metres off and goes in only during
## her openings. defence=off ignores every attack (the control).
## It reacts to sweep geometry and projectile trajectories after a 250–350 ms delay. Every action is a key
## through the input collector.

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const LIMIT_TICKS := 60 * 60 * 6
const REACTION_MIN_TICKS := 15
const REACTION_MAX_TICKS := 21
const REACH := {&"katana": 2.3, &"gauntlets": 1.7, &"twin_blades": 2.3, &"chain_whip": 4.0, &"bow": 7.0}
## How far inside a lane's edge or past it the bot still counts as in the way.
const LANE_MARGIN_M := 0.12
const FLOOR_HALF_M := 11.4

var _weapon := &"katana"
var _seeds: Array[int] = [1]
var _defence := true
var _cautious := false
var _out := ""

var _room: Node3D
var _route := "isolated"
var _stationary := false
var _difficulty := &"normal"
var _phase_metrics: Dictionary = {}
var _seen_release: Dictionary = {}
var _quiet := 0
var _previous_phase := 0
var _last_release := -1
var _dmg_phase: Dictionary = {}
var _punish_phase: Dictionary = {}
var _quiet_episode: Dictionary = {}
var _episodes: Array = []
var _prev_pos := Vector3.ZERO
var _player: Node3D
var _boss: AshGardenKagari
var _rng := RandomNumberGenerator.new()
var _tick := 0
var _held: Dictionary = {}
var _queue: Array[Dictionary] = []
var _next_attack := 0
var _swings := 0
var _arc_plans: Dictionary = {}
var _lane_seen: Dictionary = {}
var _arrow_plans: Dictionary = {}
var _guard_until := -1
var _deflect_at := -1
var _taken: Dictionary = {}
var _outcomes: Dictionary = {}
var _issen: Dictionary = {}
var _phase_at: Array[float] = []
var _attacks: Array[String] = []
## Every sweep that struck ("outcome at distance, degrees off its middle") and how every arrow ended.
var _sweeps: Array[String] = []
var _bursts: Array[String] = []
var _arrows: Dictionary = {}
var _watched: Dictionary = {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"weapon": _weapon = StringName(pair[1])
			"seeds": _seeds.assign(Array(pair[1].split(",")).map(func(s: String) -> int: return int(s)))
			"defence": _defence = pair[1] != "off"
			"style":
				_cautious = pair[1] == "cautious"
				_stationary = pair[1] == "stationary"
			"route": _route = pair[1]
			"difficulty": _difficulty = StringName(pair[1])
			"out": _out = pair[1]
	_run.call_deferred()


func _run() -> void:
	IsolatedUserConfig.begin("g7_boss_bot")
	var rows: Array[Dictionary] = []
	for value in _seeds:
		var row: Dictionary = await _fight(value)
		rows.append(row)
		print("BOT ", JSON.stringify(row))
	IsolatedUserConfig.end()
	if not _out.is_empty():
		var file := FileAccess.open(_out, FileAccess.WRITE)
		file.store_string(JSON.stringify(rows, "\t"))
		file.close()
	quit(0)


func _fight(value: int) -> Dictionary:
	_rng.seed = hash("garden boss %s %d" % [_weapon, value])
	seed(value)
	PlaytestSession.fixed_seed = value
	GameSettings.set_difficulty(_difficulty)
	_phase_metrics.clear()
	_seen_release.clear()
	_dmg_phase.clear()
	_punish_phase.clear()
	_quiet_episode.clear()
	_episodes.clear()
	_prev_pos = Vector3.ZERO
	_quiet = 0
	_previous_phase = 0
	_last_release = -1
	_tick = 0
	_held.clear()
	_queue.clear()
	_next_attack = 0
	_swings = 0
	_arc_plans.clear()
	_lane_seen.clear()
	_arrow_plans.clear()
	_guard_until = -1
	_deflect_at = -1
	_taken.clear()
	_outcomes.clear()
	_issen.clear()
	_phase_at.clear()
	_attacks.clear()
	_sweeps.clear()
	_bursts.clear()
	_arrows.clear()
	_watched.clear()
	if _route == "isolated":
		_room = ROOM.instantiate() as Node3D
		_room.court = true
		root.add_child(_room)
		current_scene = _room
		_player = _room.player
		_boss = _room.boss
	else:
		if not await _mount_route(value):
			return {"error": "route failed", "seed": value, "route": _route}
	for i in 20:
		await physics_frame
	if _weapon != &"katana" and not bool(_player.set_loadout(WeaponRegistry.build_loadout([_weapon]))):
		push_error("cannot equip %s" % _weapon)
		quit(2)
	_player.damaged.connect(_on_damaged)
	_boss.hit_taken.connect(_on_boss_hit)
	_boss.phase_changed.connect(func(_phase: int) -> void: _phase_at.append(snappedf(_tick / 60.0, 0.1)))
	_boss.attack_started.connect(func(attack: StringName) -> void: _attacks.append("%s%s@%.1f" % [{AshGardenKagari.State.HOP: "hop+", AshGardenKagari.State.BURST: "burst+"}.get(_boss.state, ""), attack, _tick / 60.0]))
	if _route == "isolated":
		_boss.begin()
	while _tick < mini(LIMIT_TICKS, 7200) and not _boss.is_dead() and not _player.is_dead():
		_watch()
		_measure()
		if not _stationary:
			_think()
		await physics_frame
		_tick += 1
	var row := {
		"seed": value, "weapon": String(_weapon), "style": "stationary" if _stationary else ("cautious" if _cautious else "press"), "defence": _defence, "route": _route, "difficulty": String(_difficulty),
		"pressure_by_phase": _phase_metrics.duplicate(true), "quiet_episodes": _episodes.duplicate(true), "damage_phase": _dmg_phase.duplicate(true), "punishes": _punish_phase.duplicate(true),
		"result": "win" if _boss.is_dead() else ("loss" if _player.is_dead() else "timeout"),
		"seconds": snappedf(_tick / 60.0, 0.1), "phase": _boss.phase, "gate_at_s": _phase_at.duplicate(),
		"boss_health": _boss.receiver.health, "player_health": _player.health, "player_max": _player.max_health,
		"damage_by_attack": _taken.duplicate(true), "outcomes": _outcomes.duplicate(), "issen": _issen.duplicate(),
		"attacks": _attacks.duplicate(), "sweeps": _sweeps.duplicate(), "bursts": _bursts.duplicate(), "arrows": _arrows.duplicate(),
	}
	_release_all()
	_room.queue_free()
	for i in 10:
		await physics_frame
	return row


## Listens to each new sweep and arrow, for the report only.
func _watch() -> void:
	var arc := _boss.arc
	if is_instance_valid(arc) and not _watched.has(arc.get_instance_id()):
		_watched[arc.get_instance_id()] = true
		arc.struck.connect(_on_sweep.bind(arc))
	var burst := _boss.burst
	if is_instance_valid(burst) and not _watched.has(burst.get_instance_id()):
		_watched[burst.get_instance_id()] = true
		burst.struck.connect(func(outcome: String) -> void: _bursts.append(outcome))
	for arrow: AshGardenArrow in get_nodes_in_group(AshGardenArrow.GROUP):
		if not _watched.has(arrow.get_instance_id()):
			_watched[arrow.get_instance_id()] = true
			arrow.resolved.connect(func(how: String) -> void: _arrows[how] = int(_arrows.get(how, 0)) + 1)


func _on_sweep(outcome: String, arc: AshGardenLowArc) -> void:
	var off := _flat(_me() - arc.global_position)
	_sweeps.append("%s %.1fm %.0fdeg" % [outcome, off.length(), rad_to_deg(arc.facing.angle_to(off.normalized()))])


func _on_damaged(result: Dictionary) -> void:
	var outcome := String(result.get("outcome", ""))
	var key := str(_boss.phase) + ":" + String(result.get("attack", "")) + ":" + outcome
	_dmg_phase[key] = int(_dmg_phase.get(key, 0)) + 1
	_outcomes[outcome] = int(_outcomes.get(outcome, 0)) + 1
	var damage := float(result.get("damage", 0.0))
	if damage > 0.0:
		var attack := String(result.get("attack", ""))
		var row: Dictionary = _taken.get(attack, {"hits": 0, "damage": 0.0})
		row.hits += 1
		row.damage += damage
		_taken[attack] = row
	if outcome == "perfect_guard" and String(result.get("attack", "")) == "garden_arrow":
		_deflect_at = _tick + _rng.randi_range(8, 14)


func _on_boss_hit(_boss_hit: AshGardenKagari, event: Dictionary) -> void:
	if _boss.state == AshGardenKagari.State.RECOVERY and float(event.get("damage", 0.0)) > 0.0:
		var key := str(_boss.phase) + ":" + String(_boss.attack)
		_punish_phase[key] = int(_punish_phase.get(key, 0)) + 1
	var style := String(event.get("style_event", ""))
	if style.begins_with("issen"):
		_issen[style] = int(_issen.get(style, 0)) + 1


# ---- input -------------------------------------------------------------------

func _hold(code: int, on: bool) -> void:
	if bool(_held.get(code, false)) == on:
		return
	_held[code] = on
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = on
	_player.collector.accept_input_event(event)


func _release_all() -> void:
	_queue.clear()
	for code: int in _held.keys():
		_hold(code, false)


func _press(code: int, delay := 0) -> void:
	_queue.append({"at": _tick + delay, "code": code, "on": true})
	_queue.append({"at": _tick + delay + 2, "code": code, "on": false})


func _run_queue() -> void:
	var later: Array[Dictionary] = []
	for row in _queue:
		if int(row.at) <= _tick:
			_hold(int(row.code), bool(row.on))
		else:
			later.append(row)
	_queue = later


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


# ---- what is on screen -------------------------------------------------------

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _me() -> Vector3:
	return _player.motor.global_position


## Lanes the bot has had time to notice: {from, dir, length, radius, arrow}.
func _lanes() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for arrow: AshGardenArrow in get_nodes_in_group(AshGardenArrow.GROUP):
		if arrow.state != AshGardenArrow.State.GONE and not arrow.slipped:
			found.append({"from": arrow.global_position, "dir": arrow.direction, "length": arrow.remaining_m(), "arrow": arrow})
	var known: Array[Dictionary] = []
	var live: Dictionary = {}
	for lane in found:
		var dir: Vector3 = lane.dir
		var from: Vector3 = lane.from
		# Use the projectile heading and line offset to track the same threat as it moves.
		var key := "%d:%d" % [roundi(atan2(dir.x, dir.z) * 30.0), roundi((from.x * dir.z - from.z * dir.x) * 2.0)]
		live[key] = true
		if not _lane_seen.has(key):
			_lane_seen[key] = _tick + _rng.randi_range(REACTION_MIN_TICKS, REACTION_MAX_TICKS)
		if _tick >= int(_lane_seen[key]):
			known.append(lane)
	for key: String in _lane_seen.keys():
		if not live.has(key):
			_lane_seen.erase(key)
	return known


func _in_lane(at: Vector3, lanes: Array[Dictionary]) -> bool:
	for lane in lanes:
		var from := AshGardenShape.flat(lane.from)
		var to := from + AshGardenShape.flat(lane.dir) * float(lane.length)
		if AshGardenShape.distance_to_segment(AshGardenShape.flat(at), from, to) < _boss.tuning.arrow.hit_radius_m + LANE_MARGIN_M:
			return true
	return false


func _safe_spot(lanes: Array[Dictionary]) -> Vector3:
	var me := _me()
	for step in range(1, 9):
		for turn in 16:
			var at := me + Vector3.FORWARD.rotated(Vector3.UP, TAU * turn / 16.0) * (0.35 * step)
			var off: Vector3 = at - _boss._arena_center
			if absf(off.x) < FLOOR_HALF_M and absf(off.z) < FLOOR_HALF_M and not _in_lane(at, lanes):
				return at
	return me


# ---- behaviour ---------------------------------------------------------------

func _think() -> void:
	_run_queue()
	if _player.is_dead():
		return
	if _deflect_at >= 0 and _tick >= _deflect_at:
		_deflect_at = -1
		_guard_until = -1
		_hold(KEY_L, false)
		_press(KEY_J)
		_run_queue()
		_next_attack = _tick + 20
		return
	if _guard_until >= 0:
		if _tick < _guard_until:
			_steer(Vector3.ZERO)
			return
		_guard_until = -1
		_hold(KEY_L, false)
	var lanes := _lanes()
	if _defence and (_answer_arc() or _answer_arrows(lanes)):
		return
	_approach(lanes)


## Frames left before something `seconds` of game time away happens.
func _frames_left(seconds: float) -> float:
	return seconds * 60.0 / maxf(Engine.time_scale, 0.05)


## The sweep or the burst whose warning is up. The sweep is stepped into; the burst, a full disc, is stepped out of.
func _answer_arc() -> bool:
	var arc := _boss.arc
	var burst := is_instance_valid(_boss.burst) and _boss.burst.phase == AshGardenLowArc.Phase.WARN
	if burst:
		arc = _boss.burst
	if not is_instance_valid(arc) or arc.phase != AshGardenLowArc.Phase.WARN:
		return false
	var id := arc.get_instance_id()
	if not _arc_plans.has(id):
		_arc_plans[id] = {"at": _tick + _rng.randi_range(REACTION_MIN_TICKS, REACTION_MAX_TICKS), "answer": "", "done": false}
	var plan: Dictionary = _arc_plans[id]
	if _tick < int(plan.at) or bool(plan.done):
		return false
	var to_her := _flat(arc.global_position - _me())
	var left := _frames_left(arc.seconds_to_strike())
	if String(plan.answer).is_empty():
		if not arc.contains(_me()):
			plan.done = true
			return false
		var walk := arc.def.outer_radius_m - to_her.length() if burst else to_her.length() - arc.def.inner_radius_m
		var walk_frames := (walk + 0.25) / 5.0 * 60.0
		var roll := _rng.randf()
		if roll < 0.3 and walk_frames + 3.0 <= left:
			plan.answer = "in"
		elif roll < 0.55:
			plan.answer = "jump"
		elif roll < 0.8:
			plan.answer = "dodge"
		else:
			plan.answer = "guard"
		plan.lead = float(_rng.randi_range(5, 11)) if plan.answer != "jump" else float(_rng.randi_range(9, 15))
		_release_all()
	var away := -to_her if to_her.length() > 0.05 else Vector3.RIGHT
	var clear_way := away if burst else to_her
	match String(plan.answer):
		"in":
			if arc.contains(_me()):
				_steer(clear_way)
			else:
				plan.done = true
				_steer(Vector3.ZERO)
			return true
		"jump":
			if left <= float(plan.lead):
				plan.done = true
				_press(KEY_SPACE)
				_run_queue()
				_next_attack = _tick + 30
		"dodge":
			_steer(clear_way)
			if left <= float(plan.lead):
				plan.done = true
				_press(KEY_F)
				_run_queue()
				_next_attack = _tick + 22
		"guard":
			_steer(to_her if left > float(plan.lead) else Vector3.ZERO)
			if left <= float(plan.lead):
				plan.done = true
				_hold(KEY_L, true)
				_guard_until = _tick + int(left) + 8
	return true


func _answer_arrows(lanes: Array[Dictionary]) -> bool:
	var me := _me()
	var soon: AshGardenArrow = null
	var soon_frames := 999.0
	for lane in lanes:
		var arrow := lane.arrow as AshGardenArrow
		if arrow == null or arrow.state != AshGardenArrow.State.FLYING:
			continue
		var off := _flat(me - arrow.global_position)
		var along := off.dot(arrow.direction)
		if along <= 0.0 or along > arrow.remaining_m() or (off - arrow.direction * along).length() > arrow.def.hit_radius_m:
			continue
		var frames := _frames_left(along / arrow.def.speed_mps)
		if frames < soon_frames:
			soon = arrow
			soon_frames = frames
	if soon != null:
		var id := soon.get_instance_id()
		if not _arrow_plans.has(id):
			var roll := _rng.randf()
			_arrow_plans[id] = {"answer": "guard" if roll < 0.4 else ("dodge" if roll < 0.65 else "walk"), "done": false,
				"lead": float(_rng.randi_range(3, 8))}
		var plan: Dictionary = _arrow_plans[id]
		if not bool(plan.done) and soon_frames <= float(plan.lead) + 2.0:
			match String(plan.answer):
				"guard":
					plan.done = true
					_release_all()
					_steer(Vector3.ZERO)
					_hold(KEY_L, true)
					_guard_until = _tick + int(soon_frames) + 6
					return true
				"dodge":
					plan.done = true
					_release_all()
					_steer(soon.direction.cross(Vector3.UP))
					_press(KEY_F)
					_run_queue()
					_next_attack = _tick + 22
					return true
		if String(plan.answer) == "guard" and not bool(plan.done):
			_steer(-soon.direction if soon_frames > 14.0 else Vector3.ZERO)  # turn into it
			return true
	if _in_lane(me, lanes):
		_steer(_flat(_safe_spot(lanes) - me))
		return true
	return false


func _approach(lanes: Array[Dictionary]) -> void:
	if _boss.is_entering():
		_steer(Vector3.ZERO)
		return
	var off := _flat(_boss.global_position - _me())
	if _cautious and _boss.state != AshGardenKagari.State.RECOVERY:
		var keep := Vector3.ZERO
		if off.length() > 3.6:
			keep = off
		elif off.length() < 2.8:
			keep = -off
		_steer(keep if not _in_lane(_me() + keep.normalized() * 0.5, lanes) else Vector3.ZERO)
		return
	var reach := float(REACH.get(_weapon, 2.0))
	if off.length() > reach:
		var ahead := _me() + off.normalized() * 0.5
		_steer(off if not _defence or not _in_lane(ahead, lanes) else Vector3.ZERO)
		return
	var facing: Vector3 = _player.motor.facing
	_steer(off if facing.dot(off.normalized()) < 0.7 else Vector3.ZERO)
	if _boss.is_immune() or _tick < _next_attack:
		return
	_swings += 1
	_press(KEY_K if _swings % 4 == 0 else KEY_J)
	_next_attack = _tick + (30 if _swings % 4 == 0 else 14)

# QA-only instrumentation. The clock units below are physics frames, not rendered FPS; no writes to gameplay state.
func _measure() -> void:
	if _boss.is_entering() or _boss.state == AshGardenKagari.State.GATE:
		_close_episode()
		_last_release = -1
		_quiet = 0
		return
	var key := str(_boss.phase)
	if not _phase_metrics.has(key):
		_phase_metrics[key] = {"frames": 0, "first_release": -1, "max_release_gap": 0, "idle_no_hazard": 0, "reposition": 0, "rest_idle": 0, "longest_quiet": 0, "recovery": 0, "releases": []}
	if _previous_phase != _boss.phase:
		_last_release = -1
		_quiet = 0
		_previous_phase = _boss.phase
	var m: Dictionary = _phase_metrics[key]
	m.frames += 1
	var hazard := not _boss.arrows.is_empty() or is_instance_valid(_boss.zone)
	if _boss.state == AshGardenKagari.State.RECOVERY:
		m.recovery += 1
	if _boss.state == AshGardenKagari.State.IDLE and not hazard:
		var distance := _flat(_boss.global_position - _me()).length()
		var plan := String(_boss._planned)
		if _quiet_episode.is_empty():
			_quiet_episode = {"phase": _boss.phase, "start": _tick, "plan": plan, "d0": distance, "dlast": distance, "dmin": distance, "dmax": distance, "move_m": 0.0, "max_walked": 0.0, "max_rest": 0.0, "frames": 0, "d_at_84": -1.0, "t_at_84": -1}
			_prev_pos = _boss.global_position
		if not plan.is_empty():
			_quiet_episode.plan = plan
		_quiet_episode.frames += 1
		_quiet_episode.dlast = distance
		_quiet_episode.dmin = minf(_quiet_episode.dmin, distance)
		_quiet_episode.dmax = maxf(_quiet_episode.dmax, distance)
		_quiet_episode.move_m += _flat(_boss.global_position - _prev_pos).length()
		_prev_pos = _boss.global_position
		_quiet_episode.max_walked = maxf(_quiet_episode.max_walked, _boss._walked)
		_quiet_episode.max_rest = maxf(_quiet_episode.max_rest, _boss._rest)
		if _boss._walked >= 84.0 and _quiet_episode.d_at_84 < 0.0:
			_quiet_episode.d_at_84 = distance
			_quiet_episode.t_at_84 = _tick
		m.idle_no_hazard += 1
		if _boss._pose == &"walk":
			m.reposition += 1
		else:
			m.rest_idle += 1
		_quiet += 1
		m.longest_quiet = maxi(m.longest_quiet, _quiet)
	else:
		_close_episode()
		_quiet = 0
	for arc in [_boss.arc, _boss.burst]:
		if is_instance_valid(arc) and arc.phase != AshGardenLowArc.Phase.WARN:
			_release(m, arc, String(_boss.attack) if arc == _boss.arc else "burst")
	for arrow in _boss.arrows:
		if is_instance_valid(arrow) and arrow.state == AshGardenArrow.State.FLYING and not arrow.slipped:
			_release(m, arrow, "flying_arrow")
func _release(m: Dictionary, n: Node, label: String) -> void:
	var id := n.get_instance_id()
	if _seen_release.has(id):
		return
	_seen_release[id] = true
	if m.first_release < 0:
		m.first_release = m.frames
	if _last_release >= 0:
		m.max_release_gap = maxi(m.max_release_gap, _tick - _last_release)
	_last_release = _tick
	m.releases.append([_tick, label])

func _clear_fixture(run: Variant, groups: Array) -> void:
	for id: String in groups:
		if not run.activate(id):
			continue
		for actor: Dictionary in run.actors(id):
			run.register_spawn(actor["id"], run.active_attempt)
			run.record_death(actor["id"], run.active_attempt)
func _mount_route(value: int) -> bool:
	CampaignBook.reset()
	BossRematch.leave()
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = GardenChapter.ID
	VeyrChapter.save_path = "user://w5pressure_v_%s.cfg" % value
	GardenChapter.save_path = "user://w5pressure_g_%s.cfg" % value
	PlaytestLogger.log_dir = "user://w5pressure_logs"
	var veyr = VeyrChapter.Run.new(VeyrChapter.save_path)
	veyr.complete_opening()
	_clear_fixture(veyr, ["01a","01b","02a","02b","A1","A2","A3","A4","04a","04b"])
	veyr.operate_court_winch()
	_clear_fixture(veyr, ["04c"])
	veyr.change_map(2)
	_clear_fixture(veyr, ["05a","05b"])
	veyr.stop_machine()
	_clear_fixture(veyr, ["05c","05d","05e"])
	veyr.open_red_door()
	_clear_fixture(veyr, ["06"])
	var run = GardenChapter.Run.new(GardenChapter.save_path)
	if not run.start_new():
		return false
	_clear_fixture(run, ["07a","07b","07c","07d","07e","07f","07g"])
	if not run.change_map(4):
		return false
	_clear_fixture(run, ["08a","08b","U1","U2","U3","08c","08d"])
	if run.local_checkpoint() != "M4_STEPS":
		return false
	if _route == "rematch":
		_clear_fixture(run, ["09"])
		if not run.finish_rebirth():
			return false
		BossRematch.start(self, GardenChapter.ID)
	else:
		if GardenChapter.resume() != OK:
			return false
		change_scene_to_file(GardenChapter.destination())
	for i in 600:
		await process_frame
		if current_scene != null and is_instance_valid(current_scene) and bool(current_scene.get("ready_ok")):
			break
	_room = current_scene
	if not is_instance_valid(_room) or not bool(_room.get("ready_ok")):
		return false
	_player = _room.player
	for i in 12:
		await physics_frame
	var field: Variant = _room._campaign_route.field
	var at: Vector3 = _room._campaign_route.layout.point("09") + Vector3.FORWARD
	_player.motor.global_position = at + Vector3.UP * AshPlayerAerial.STAND_HEIGHT
	_player.motor.velocity = Vector3.ZERO
	_player.motor.reset_physics_interpolation()
	for i in 120:
		await physics_frame
		if is_instance_valid(field.boss):
			break
	_boss = field.boss
	return is_instance_valid(_boss)

func _close_episode() -> void:
	if _quiet_episode.is_empty():
		return
	_quiet_episode["end_state"] = _boss.get_state_label()
	_quiet_episode["end_attack"] = String(_boss.attack)
	_episodes.append(_quiet_episode.duplicate(true))
	_quiet_episode.clear()
