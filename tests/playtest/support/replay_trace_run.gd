extends SceneTree

# Deterministic scripted-input run used by the skill tree replay regression (skill_tree_edge_smoke.gd runs it in cold child
# processes and compares the trace hash). It only uses APIs that exist on main, so the same file can be copied onto an older
# checkout to compare hashes byte for byte.
#   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/support/replay_trace_run.gd -- mode=off|empty|env
# mode=off: tree flag off. mode=empty: flag on with an empty profile. mode=env: whatever ASH_SKILL_TREE_MAX selects.
# Prints REPLAY_TRACE hash=<sha256> ticks=<n>; trace=<path> also writes the full per-tick trace as text.

const GRUNT := preload("res://game/enemy/grunt.tscn")
const KEY_J := 74
const KEY_K := 75
const KEY_O := 79
const KEY_I := 73
const SEGMENT_TICKS := 330
const WEAPONS: Array[StringName] = [&"katana", &"twin_blades", &"gauntlets", &"bow"]

## Per-segment input script: tick -> [key, pressed]. Light chain, launcher + follow jump, air chain, slam, held heavy.
const SCRIPT: Dictionary = {
	10: [[KEY_J, true], [KEY_J, false]],
	24: [[KEY_J, true], [KEY_J, false]],
	38: [[KEY_J, true], [KEY_J, false]],
	60: [[KEY_O, true]],
	76: [[KEY_O, false]],
	86: [[KEY_J, true], [KEY_J, false]],
	98: [[KEY_J, true], [KEY_J, false]],
	112: [[KEY_J, true], [KEY_J, false]],
	124: [[KEY_I, true], [KEY_I, false]],
	190: [[KEY_K, true]],
	250: [[KEY_K, false]],
	262: [[KEY_J, true], [KEY_J, false]],
}

var _lines: PackedStringArray = PackedStringArray()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var mode := "off"
	var trace_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("mode="):
			mode = arg.trim_prefix("mode=")
		elif arg.begins_with("trace="):
			trace_path = arg.trim_prefix("trace=")
	IsolatedUserConfig.begin("replay_trace_run")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	if mode == "empty":
		SkillTreeFlags.enabled = true
		SkillRuntime.profile = SkillProfile.new()
	# mode=env leaves the flag and profile to the ASH_SKILL_TREE_MAX hook.
	_floor()
	var warden := load("res://game/characters/data/warden.tres") as CharacterDef
	for weapon_id in WEAPONS:
		await _segment(weapon_id, warden)
	var text := "\n".join(_lines)
	if trace_path != "":
		var file := FileAccess.open(trace_path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
	print("REPLAY_TRACE hash=%s ticks=%d" % [text.sha256_text(), _lines.size()])
	IsolatedUserConfig.end()
	quit(0)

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

func _key(player: Node, code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	player.collector.accept_input_event(event)

func _segment(weapon_id: StringName, warden: CharacterDef) -> void:
	var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(player)
	player.apply_character_stats(warden.duplicate() as CharacterDef)
	var loadout := WeaponLoadout.new()
	loadout.slots = [WeaponRegistry.get_def(weapon_id)]
	player.set_loadout(loadout)
	var grunts: Array[Node3D] = []
	var receivers: Array[HitReceiver] = []
	var spots: Array[Vector3] = [Vector3(0, 0, -1.3), Vector3(2.0, 0, 0.5), Vector3(-2.5, 0, -3.0)]
	for i in spots.size():
		var grunt := GRUNT.instantiate() as Node3D
		root.add_child(grunt)
		grunt.global_position = spots[i]
		grunt.setup(null, null, 500 + i, 30.0)
		var receiver := grunt.get_node("HitReceiver") as HitReceiver
		receiver.max_health = 100000.0
		receiver.reset_health()
		grunts.append(grunt)
		receivers.append(receiver)
	await physics_frame
	await physics_frame
	for tick in SEGMENT_TICKS:
		for entry: Array in SCRIPT.get(tick, []):
			_key(player, int(entry[0]), bool(entry[1]))
		await physics_frame
		var snap: Dictionary = player.action_runner.snapshot()
		var motor_pos: Vector3 = player.motor.global_position
		var row := "%s %d p=%.4f,%.4f,%.4f a=%s ph=%s el=%.5f id=%d" % [weapon_id, tick, motor_pos.x, motor_pos.y, motor_pos.z, snap.get("action_id", ""), snap.get("phase", ""), float(snap.get("elapsed_seconds", 0.0)), int(snap.get("instance_id", 0))]
		for i in grunts.size():
			row += " g%d=%.3f@%.3f" % [i, receivers[i].health, grunts[i].global_position.y]
		_lines.append(row)
	for grunt in grunts:
		grunt.queue_free()
	player.queue_free()
	await physics_frame
	await physics_frame
