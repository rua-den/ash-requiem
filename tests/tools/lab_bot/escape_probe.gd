extends SceneTree
## Can a fighter leave the lancer's thrust or the burster's blast, by how late the answer starts? BOT, NOT HUMAN PLAY.
## One lone enemy against the real player in the arena, the answer goes through the input collector. The delay is
## counted from the first tick of the windup. Walk and dodge go sideways against the lancer and straight out against the
## burster. Run it through `python3 scripts/run_lab_bot.py --escape`.

const ARENA := "res://game/playtest/playtest_arena.tscn"
const SCENES := {
	"lancer": "res://game/enemy/lancer/lancer.tscn",
	"burster": "res://game/enemy/burster/burster.tscn",
}
const DELAYS_MS: Array[int] = [0, 100, 200, 250, 300, 350, 400, 450, 500, 550, 600, 700]
## Where the enemy appears, straight ahead of the fighter.
const SPAWN_M := {"lancer": 3.4, "burster": 2.6}

var _character := &"ronin"
var _out := ""
var _scratch := ""
var _arena: Node
var _player: Node3D
var _held: Dictionary = {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"character": _character = StringName(pair[1])
			"out": _out = pair[1]
			"scratch": _scratch = pair[1]
	call_deferred("_run")


func _fail(message: String) -> void:
	printerr("LAB_BOT ERROR " + message)
	quit(2)


func _run() -> void:
	IsolatedUserConfig.begin("lab_bot_escape")
	InputSettings.config_path = _scratch.path_join("input.cfg")
	CharacterRegistry.config_path = _scratch.path_join("character.cfg")
	WeaponRegistry.config_path = _scratch.path_join("loadout.cfg")
	SkillProfile.config_path = _scratch.path_join("skills.cfg")
	RunRecords.config_path = _scratch.path_join("records.cfg")
	PlaytestLogger.log_dir = _scratch.path_join("playtest_logs")
	SkillRuntime.profile = null
	GameSettings.reload()
	if not CharacterRegistry.select(_character) or CharacterRegistry.resolve_id(_character) != _character:
		_fail("cannot play %s" % _character)
		return
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	_arena = (load(ARENA) as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(60)
	_arena.set("runner", null)
	_player = _arena.get("player") as Node3D
	_player.call("set_loadout", WeaponRegistry.build_loadout([&"katana"]))
	var cases: Array[Dictionary] = []
	for enemy: String in SCENES:
		for answer: String in ["walk", "dodge"]:
			var hit: Array[bool] = []
			for delay: int in DELAYS_MS:
				var taken := await _trial(enemy, answer, roundi(delay * 0.06))
				if taken < 0:
					return
				hit.append(taken > 0)
			cases.append({"enemy": enemy, "answer": answer, "hit": hit})
	var file := FileAccess.open(_out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"source": "BOT, not human play", "character": String(_character),
		"delays_ms": DELAYS_MS, "cases": cases, "outcome": "DONE",
		"isolation": {"user_data_dir": OS.get_user_data_dir(), "blocked_real_writes": UserConfig.blocked_count,
			"real_skills_exists": FileAccess.file_exists(SkillProfile.DEFAULT_PATH),
			"real_records_exists": FileAccess.file_exists(RunRecords.DEFAULT_PATH),
			"repo_log": (_arena.get("logger") as PlaytestLogger).repo_log_path}}, "\t"))
	file.close()
	_arena.queue_free()
	await _frames(5)
	print("LAB_BOT_DONE escape %s" % _character)
	quit(0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _clear() -> void:
	for other: Node in (_arena.get("grunts") as Array).duplicate():
		(_arena.get("director") as Node).call("unregister", other)
		_arena.call("despawn_enemy", other)
	_arena.set("_wave_timer", 1e9)


## 1 if the windup answered `delay` ticks in still hit, 0 if not, -1 on a broken trial.
func _trial(enemy_name: String, answer: String, delay: int) -> int:
	Engine.time_scale = 1.0
	_clear()
	await _frames(120)
	_player.set("health", _player.get("max_health"))
	var motor: Node3D = _player.get("motor")
	motor.global_position = Vector3(0, motor.global_position.y, 0)
	motor.set("facing", Vector3.FORWARD)
	await _frames(30)
	_arena.call("_spawn_grunt", load(SCENES[enemy_name]))
	var enemy: Node3D = (_arena.get("grunts") as Array).back()
	enemy.global_position = Vector3(0, enemy.global_position.y, -float(SPAWN_M[enemy_name]))
	var started := false
	for i in 900:
		await physics_frame
		if String(enemy.call("get_state_label")) == "windup":
			started = true
			break
	if not started:
		_fail("%s never wound up" % enemy_name)
		return -1
	var before: float = _player.get("health")
	var away: Vector3 = motor.global_position - enemy.global_position
	away = Vector3(away.x, 0.0, away.z).normalized()
	var way := away if enemy_name == "burster" else Vector3(-away.z, 0.0, away.x)
	for tick in 150:
		if tick == delay:
			_steer(way)
			if answer == "dodge":
				_key(KEY_F, true)
		if tick == delay + 2 and answer == "dodge":
			_key(KEY_F, false)
			_steer(Vector3.ZERO)
		await physics_frame
	_steer(Vector3.ZERO)
	_key(KEY_F, false)
	Engine.time_scale = 1.0
	return 1 if float(_player.get("health")) < before - 0.001 else 0


func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.get("collector").call("accept_input_event", event)


func _hold(code: int, on: bool) -> void:
	if bool(_held.get(code, false)) != on:
		_held[code] = on
		_key(code, on)


## WASD toward a world direction (ZERO releases), through the player's camera basis.
func _steer(world: Vector3) -> void:
	var x := 0.0
	var y := 0.0
	if world.length_squared() > 0.0001:
		x = world.dot(_player.get("camera_right"))
		y = world.dot(_player.get("camera_back"))
	_hold(KEY_D, x > 0.38)
	_hold(KEY_A, x < -0.38)
	_hold(KEY_S, y > 0.38)
	_hold(KEY_W, y < -0.38)
