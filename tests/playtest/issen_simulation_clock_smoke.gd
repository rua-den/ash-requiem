extends "res://tests/playtest/support/smoke_base.gd"

const PLAYER := preload("res://game/player/player_combat.tscn")
const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
var _player: Node3D
var _target: Node3D
var _hit_tick := -1
var _first_slow := -1

func _run() -> void:
	IsolatedUserConfig.begin("issen_simulation_clock")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor.position.y = -0.5
	floor.add_child(shape)
	root.add_child(floor)

	await _setup(&"kagari")
	await _duration("stock no-kit extension", 15, 0)
	await _setup(&"ronin")
	await _duration("stock Ronin", 45, 0)
	await _setup(&"kagari", &"a")
	_check(is_equal_approx(_player.active_weapon().issen_slowmo_seconds, 0.35), "Longer Breath A actual duration")
	await _duration("Longer Breath A", 21, 0)
	await _setup(&"ronin", &"a")
	await _duration("Longer Breath A + Ronin keeps existing 0.75s", 45, 0)
	await _setup(&"kagari", &"b")
	_check(_player.active_weapon().issen_slowmo_lead_ticks == 3, "Longer Breath B actual lead")
	await _duration("Longer Breath B lead", 15, 3)
	await _setup(&"ronin", &"b")
	await _duration("Longer Breath B lead + Ronin", 45, 3)

	await _setup(&"ronin")
	await _trigger()
	var pausing_tick: int = _player.physics_tick
	paused = true
	# Deliberately consume longer than the old wall-clock deadline without advancing this player.
	var pause_start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - pause_start < 825:
		await process_frame
	_check(_player.physics_tick == pausing_tick and Engine.time_scale == 0.25, "paused Ronin retains the same clock tick and scale")
	paused = false
	await _first_unscaled_tick()
	_check(_player.physics_tick - _hit_tick == 45, "resume completes the same 45 running physics ticks")
	print("ISSEN_PAUSE held_tick=%d resume_end_tick=%d strike_tick=%d" % [pausing_tick, _player.physics_tick, _hit_tick])

	await _setup(&"ronin")
	await _trigger()
	var kit := CharacterRegistry.current_kit(_player) as RoninKit
	_player.reset_player()
	_check(Engine.time_scale == 1.0, "reset releases slowmo immediately")
	_player.set_physics_process(false)
	for i in 8:
		await process_frame
	_check(Engine.time_scale == 1.0 and not kit.extending, "no Ronin process callback can reassert after reset")
	_player.set_physics_process(true)

	await _setup(&"ronin")
	await _trigger()
	_player._invuln_left = 0
	_player.receive_enemy_attack({"damage": _player.max_health + 1.0, "attacker_position": Vector3(0, 0, -2)})
	await _frames(3)
	_check(_player.is_dead() and Engine.time_scale == 1.0 and not (CharacterRegistry.current_kit(_player) as RoninKit).extending,
		"lethal hit releases special slow-mo and cannot reassert")
	await _setup(&"kagari")
	await _trigger()
	CharacterRegistry.apply_to(_player, &"ronin")
	_check(Engine.time_scale == 1.0, "applying a different kit clears a non-Ronin clock")
	await _setup(&"ronin")
	await _trigger()
	CharacterRegistry.apply_to(_player, &"kagari")
	_check(Engine.time_scale == 1.0, "removing Ronin clears extension")
	await _setup(&"ronin")
	await _trigger()
	_player.queue_free()
	_target.queue_free()
	_player = null
	await _frames(4)
	_check(Engine.time_scale == 1.0, "scene exit clears in-progress slow-mo")
	await _setup(&"ronin")
	_check(Engine.time_scale == 1.0, "re-entry begins at normal scale")
	await _duration("fresh re-entry Ronin", 45, 0)

	_player.queue_free()
	_target.queue_free()
	await _frames(3)
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	IsolatedUserConfig.end()
	_finish("ISSEN_SIMULATION_CLOCK_SMOKE")

func _setup(character: StringName, fork: StringName = &"") -> void:
	if is_instance_valid(_player):
		_player.queue_free()
		_target.queue_free()
		await _frames(3)
	SkillTreeFlags.enabled = fork != &""
	SkillRuntime.profile = SkillProfile.new()
	if fork != &"":
		SkillRuntime.profile.unlocked["vigil_longer_breath"] = String(fork)
	_player = PLAYER.instantiate() as Node3D
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"gauntlets"]))
	var kit := CharacterRegistry.apply_to(_player, character)
	_check(kit != null and kit.def.id == character, "stock character kit %s installed" % character)
	input_target = _player
	_target = STUB.new() as Node3D
	_target.stable_id = 1108
	root.add_child(_target)
	_target.global_position = Vector3(0, 0, -2.5)
	_player.set_target_candidates([_target])
	_hit_tick = -1
	_first_slow = -1
	_player.issen_performed.connect(func(kind: String, target: Node) -> void:
		if kind == "true" and target == _target:
			_hit_tick = _player.physics_tick
	)
	await _frames(12)

func _trigger() -> void:
	_target.threatening = true
	await _frames(3)
	_target.in_cue = true
	await _frames(2)
	_tap(KEY_F)
	for i in 30:
		await physics_frame
		if _first_slow < 0 and Engine.time_scale == 0.25:
			_first_slow = _player.physics_tick
		if _hit_tick >= 0:
			break
	_target.threatening = false
	_target.in_cue = false
	_check(_hit_tick >= 0 and _target.issen_calls.size() == 1 and Engine.time_scale == 0.25,
		"stock True Issen actually strikes and starts special slow-mo")

func _duration(label: String, expected: int, lead: int) -> void:
	await _trigger()
	_check(_hit_tick - _first_slow == lead, "%s: exact authored lead" % label)
	await _first_unscaled_tick()
	_check(Engine.time_scale == 1.0 and _player.physics_tick - _hit_tick == expected, "%s: exact pausable clock expires at %d physics ticks" % [label, expected])
	print("ISSEN_CLOCK %s lead=%d duration=%d scale=%.2f" % [label, _hit_tick - _first_slow, _player.physics_tick - _hit_tick, Engine.time_scale])

func _first_unscaled_tick() -> void:
	for i in 95:
		if Engine.time_scale == 1.0:
			return
		await physics_frame
