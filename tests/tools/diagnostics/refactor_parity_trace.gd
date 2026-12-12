extends SceneTree

# Refactor parity trace: seeded random input fuzz against a bare combat player with Issen stub enemies, per loadout.
# Every physics tick records the player's observable state plus every public signal; the segment and total SHA-256 are
# printed. Run it on the baseline checkout and on the candidate checkout and diff the output: any difference is a
# behaviour change. Only public/state-label APIs are read, so the same file runs on both trees.
#   godot --headless --fixed-fps 60 --path . --script res://tests/tools/diagnostics/refactor_parity_trace.gd -- [ticks=1500] [seed=7] [trace=<file>]
# Prints PARITY_SEGMENT <loadout> hash=... rows=... and PARITY_TOTAL hash=...; coverage counters show which features ran.

const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const KEYS := {"W": 87, "A": 65, "S": 83, "D": 68, "J": 74, "K": 75, "F": 70, "L": 76, "SPACE": 32, "TAB": 4194306, "O": 79, "I": 73}
const KEY_NAMES: Array = ["W", "A", "S", "D", "J", "K", "F", "L", "SPACE", "TAB", "O", "I"]
const LOADOUTS: Array = [
	[&"katana", &"bow"],
	[&"twin_blades", &"gauntlets"],
	[&"chain_whip", &"katana"],
	[&"bow", &"twin_blades"],
]

var _rng := RandomNumberGenerator.new()
var _lines: PackedStringArray = PackedStringArray()
var _events: PackedStringArray = PackedStringArray()
var _coverage: Dictionary = {}
var _down: Dictionary = {}
var _player: Node3D
var _stubs: Array[Node3D] = []

func _initialize() -> void:
	call_deferred("_run")

func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.trim_prefix(name + "=")
	return fallback

func _cover(name: String) -> void:
	_coverage[name] = int(_coverage.get(name, 0)) + 1

func _event(name: String, payload: String) -> void:
	_events.append("E t=%d %s %s" % [_player.physics_tick, name, payload])
	_cover(name)

func _floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, -0.5, 0)
	root.add_child(body)

func _key(name: String, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = int(KEYS[name]) as Key
	event.keycode = int(KEYS[name]) as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)
	_down[name] = pressed

func _connect_signals() -> void:
	_player.damaged.connect(func(r: Dictionary) -> void: _event("damaged", "%s %.3f %.3f" % [r.get("outcome", ""), float(r.get("damage", 0.0)), float(r.get("health", 0.0))]))
	_player.died.connect(func() -> void: _event("died", ""))
	_player.issen_performed.connect(func(kind: String, target: Node) -> void: _event("issen_performed", "%s %d" % [kind, int(target.get("stable_id")) if target != null else 0]))
	_player.issen_chain.connect(func(count: int, kind: String, target: Node) -> void: _event("issen_chain", "%d %s %d" % [count, kind, int(target.get("stable_id")) if target != null else 0]))
	_player.dodge_denied.connect(func(reason: String) -> void: _event("dodge_denied", reason))
	_player.weapon_switched.connect(func(slot: int, def: WeaponDef, cancel: bool) -> void: _event("weapon_switched", "%d %s %s" % [slot, def.id, cancel]))
	_player.weapon_switch_denied.connect(func(reason: String) -> void: _event("weapon_switch_denied", reason))
	_player.loadout_changed.connect(func(l: WeaponLoadout) -> void: _event("loadout_changed", str(l.ids())))
	_player.charge_changed.connect(func(level: int, ratio: float) -> void: _event("charge_changed", "%d %.4f" % [level, ratio]))
	_player.weapon_log.connect(func(name: String, data: Dictionary) -> void: _event("weapon_log:" + name, JSON.stringify(data, "", true, true)))
	_player.aerial_event.connect(func(kind: StringName, data: Dictionary) -> void: _event("aerial:" + String(kind), str(data.get("hits", ""))))
	_player.landed.connect(func(speed: float) -> void: _event("landed", "%.3f" % speed))

func _row(label: String) -> String:
	var snap: Dictionary = _player.action_runner.snapshot() if _player.action_runner != null else {}
	var p: Vector3 = _player.motor.global_position
	var v: Vector3 = _player.motor.velocity
	var feedback: Dictionary = _player.get_feedback_state()
	var fb := JSON.stringify(feedback, "", true, true)
	var row := "%s %d p=%.4f,%.4f,%.4f v=%.4f,%.4f,%.4f f=%.4f st=%s a=%s ph=%s el=%.5f id=%d hp=%.2f chain=%d fb=%s" % [
		label, _player.physics_tick, p.x, p.y, p.z, v.x, v.y, v.z, _player.motor.facing.x,
		_player.get_state_label(), snap.get("action_id", ""), snap.get("phase", ""), float(snap.get("elapsed_seconds", 0.0)),
		int(snap.get("instance_id", 0)), float(_player.health), _player.chain_count(), fb]
	for i in _stubs.size():
		row += " s%d=%d" % [i, (_stubs[i].issen_calls as Array).size()]
	return row

func _segment(ids: Array, warden: CharacterDef, ticks: int) -> String:
	var label := "+".join(PackedStringArray(ids.map(func(x: Variant) -> String: return String(x))))
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_connect_signals()
	_player.apply_character_stats(warden.duplicate() as CharacterDef)
	var loadout := WeaponLoadout.new()
	var slots: Array[WeaponDef] = []
	for id in ids:
		slots.append(WeaponRegistry.get_def(id))
	loadout.slots = slots
	_player.set_loadout(loadout)
	_stubs.clear()
	var spots: Array[Vector3] = [Vector3(0, 0, -2.5), Vector3(2.5, 0, 0.5), Vector3(-3.0, 0, -3.0), Vector3(1.0, 0, 3.5)]
	var next_id := 700
	for spot in spots:
		var stub: Node3D = STUB.new()
		next_id += 1
		stub.stable_id = next_id
		root.add_child(stub)
		stub.global_position = spot
		_stubs.append(stub)
	_player.set_target_candidates(_stubs)
	_down.clear()
	var lines := PackedStringArray()
	await physics_frame
	await physics_frame
	for tick in ticks:
		# Keys: bursts of random presses/releases, weighted towards attack, heavy, switch and guard.
		if _rng.randf() < 0.14:
			var name: String = KEY_NAMES[_rng.randi() % KEY_NAMES.size()]
			var bias := _rng.randf()
			if bias < 0.3:
				name = ["J", "K", "TAB", "L", "F"][_rng.randi() % 5]
			var is_down: bool = bool(_down.get(name, false))
			if is_down or _rng.randf() < 0.55:
				_key(name, not is_down)
			else:
				_key(name, true)
				if name != "K" and name != "L":
					_key(name, false)
		if _rng.randf() < 0.05:
			var stub: Node3D = _stubs[_rng.randi() % _stubs.size()]
			stub.threatening = _rng.randf() < 0.6
			stub.in_cue = stub.threatening and _rng.randf() < 0.6
			stub.unblockable = _rng.randf() < 0.1
			stub.seconds_to_strike = _rng.randf_range(0.05, 0.4)
		if _rng.randf() < 0.012:
			var attacker: Node3D = _stubs[_rng.randi() % _stubs.size()]
			_player.receive_enemy_attack({"damage": 6.0, "attacker_position": attacker.global_position, "attacker_id": int(attacker.get("stable_id")), "attack": "parity", "unblockable": attacker.unblockable})
		if _rng.randf() < 0.0012:
			_player.set_loadout(loadout)
		if _player.health < 40.0 and not _player.is_dead():
			_player.health = _player.max_health
		await physics_frame
		lines.append(_row(label))
		for ev in _events:
			lines.append(ev)
		_events.clear()
	for name in _down.keys():
		if _down[name]:
			_key(name, false)
	for i in 40:
		await physics_frame
	_player.queue_free()
	for stub in _stubs:
		stub.queue_free()
	await physics_frame
	await physics_frame
	_lines.append_array(lines)
	var text := "\n".join(lines)
	print("PARITY_SEGMENT %s hash=%s rows=%d" % [label, text.sha256_text(), lines.size()])
	return text

func _run() -> void:
	IsolatedUserConfig.begin("refactor_parity_trace")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_floor()
	var ticks := int(_arg("ticks", "1500"))
	var first_seed := int(_arg("seed", "7"))
	var warden := load("res://game/characters/data/warden.tres") as CharacterDef
	var index := 0
	for ids in LOADOUTS:
		_rng.seed = first_seed + index
		index += 1
		await _segment(ids, warden, ticks)
	var text := "\n".join(_lines)
	var trace_path := _arg("trace", "")
	if trace_path != "":
		var file := FileAccess.open(trace_path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
	print("PARITY_COVERAGE %s" % JSON.stringify(_coverage, "", true, true))
	print("PARITY_TOTAL hash=%s rows=%d" % [text.sha256_text(), _lines.size()])
	IsolatedUserConfig.end()
	quit(0)
