extends SceneTree

# Weapon framework smoke: instant switch, cooldown, switch-cancel combo carry, charge hold, legacy path.
#   godot --headless --path . --script res://tests/playtest/weapon_switch_smoke.gd

const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const KEY_J := 74
const KEY_K := 75
const KEY_SWITCH := KEY_TAB

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _stub: Node3D
var _switches: Array = []
var _logs: Array = []
var _denied: Array = []
var _charge: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _weapon_id() -> String:
	return String(_player.get_feedback_state().get("weapon_id", ""))

func _reset(stub_pos: Vector3) -> void:
	_player.reset_player()
	_player.motor.global_position = Vector3.ZERO
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_stub.global_position = stub_pos
	_stub.get_node("HitReceiver").reset_health()
	_switches.clear()
	_logs.clear()
	_denied.clear()

func _bind(player: Node) -> void:
	player.weapon_switched.connect(func(slot: int, def: WeaponDef, cancel: bool) -> void: _switches.append({"slot": slot, "id": def.id, "cancel": cancel, "tick": player.physics_tick}))
	player.weapon_log.connect(func(event: String, data: Dictionary) -> void: _logs.append({"event": event, "data": data}))
	player.weapon_switch_denied.connect(func(reason: String) -> void: _denied.append(reason))
	player.charge_changed.connect(func(level: int, ratio: float) -> void: _charge.append([level, ratio]))

func _make_floor() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)

func _run() -> void:
	_make_floor()
	var katana := WeaponRegistry.get_def(&"katana")
	_check(katana != null and katana.validate().is_empty(), "katana def validates: %s" % str(katana.validate() if katana != null else "missing"))
	# Test stub weapon: katana moveset under another identity, reversed chain so a carry is distinguishable.
	var alt := katana.duplicate() as WeaponDef
	alt.id = &"katana_alt"
	alt.display_name = "Alt Katana"
	alt.light_chain = [&"light_opener", &"light_finish", &"light_follow"] as Array[StringName]
	alt.heavy_by_step = [&"heavy_neutral", &"heavy_finish"] as Array[StringName]
	alt.trail = WeaponTrailStyle.new()
	alt.trail.color_light = Color(1.0, 0.1, 0.1)
	WeaponRegistry.overrides[&"katana_alt"] = alt

	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_stub = STUB.new()
	_stub.stable_id = 501
	root.add_child(_stub)
	_stub.global_position = Vector3(0, 0, -1.6)
	_player.set_target_candidates([_stub])
	_bind(_player)
	var loadout := WeaponLoadout.new()
	loadout.slots = [katana, alt] as Array[WeaponDef]
	_check(loadout.is_valid(), "two distinct slots form a valid loadout")
	_check(_player.set_loadout(loadout), "set_loadout accepted")
	await _frames(10)
	_check(_weapon_id() == "katana" and int(_player.get_feedback_state().get("weapon_slot", -1)) == 0, "starts on slot 0 katana")
	_check(bool(_player.get_feedback_state().get("switch_ready", false)), "switch_ready at neutral")
	_check(_player.action_runner.opener_id == &"light_opener", "slot 0 runner active")

	# 1. Neutral switch is instant (same tick as the press is processed).
	_reset(Vector3(0, 0, -8))
	await _frames(4)
	_switches.clear()
	_tap(KEY_SWITCH)
	await _frames(2)
	_check(_switches.size() == 1 and _switches[0].id == &"katana_alt" and _switches[0].slot == 1 and not _switches[0].cancel, "neutral switch: one signal, slot 1, no cancel (%s)" % str(_switches))
	_check(_weapon_id() == "katana_alt", "weapon_id reports the new weapon")
	_check(_player.active_weapon().id == &"katana_alt", "active_weapon() swapped")
	var trail := _player.get_node("SwordTrail") as SwordTrail
	_check(trail._style == alt.trail, "trail style applied on switch")
	_check(_logs.size() == 1 and _logs[0].event == "weapon_switch" and _logs[0].data.to == "katana_alt" and _logs[0].data.from == "katana", "weapon_switch log row: %s" % str(_logs))
	var first_tick: int = _switches[0].tick

	# 2. Cooldown: an immediate second press waits for SWITCH_COOLDOWN_TICKS.
	_tap(KEY_SWITCH)
	await _frames(1)
	_check(_switches.size() == 1, "cooldown blocks an immediate re-switch")
	await _frames(12)
	_check(_switches.size() == 2 and _switches[1].tick - first_tick >= 6 and _switches[1].tick - first_tick <= 9, "buffered press fires once the cooldown ends (gap %d ticks)" % (int(_switches[1].tick) - first_tick if _switches.size() > 1 else -1))
	_check(_weapon_id() == "katana", "switched back to katana")

	# 3. Press during startup/active stays buffered; fires at the hit-cancel point and carries the combo.
	_reset(Vector3(0, 0, -1.6))
	await _frames(14)
	_tap(KEY_J)
	await _frames(1)
	var start_tick: int = _player.physics_tick
	# The opener's hit-cancel point is now ~16 ticks in (was ~10); press late enough that the 18-tick switch buffer still reaches it.
	await _frames(5)
	_tap(KEY_SWITCH)
	await _frames(3)
	_check(_switches.is_empty() and _player.action_runner.current_action != null, "switch during startup/active is held back")
	var waited := 0
	while _switches.is_empty() and waited < 40:
		await _frames(1)
		waited += 1
	_check(_switches.size() == 1 and _switches[0].cancel, "buffered switch fires as a switch-cancel after the hit (%s)" % str(_switches))
	_check(int(_switches[0].tick) - start_tick >= 8 if not _switches.is_empty() else false, "switch-cancel waited for the recovery cancel point")
	_check(not _logs.is_empty() and int(_logs[_logs.size() - 1].data.carry_step) == 1, "carry_step recorded (%s)" % str(_logs))
	_check(_weapon_id() == "katana_alt", "now on the alternate weapon after cancel")
	_tap(KEY_J)
	await _frames(3)
	_check(_player.action_runner.current_action_id == &"light_finish", "attack after switch-cancel continues at new.light_chain[1] (got %s)" % _player.action_runner.current_action_id)

	# 4. Heavy whiff cannot be switched out of until it ends.
	_reset(Vector3(0, 0, -9))
	await _frames(70)
	_check(_weapon_id() == "katana_alt" or _weapon_id() == "katana", "heavy whiff test starts at neutral")
	var before := _weapon_id()
	_tap(KEY_K)
	await _frames(1)
	_tap(KEY_SWITCH)
	var rejected_during := true
	var guard := 0
	while _player.action_runner.current_action != null and guard < 120:
		await _frames(1)
		guard += 1
		if _player.action_runner.current_action != null and _weapon_id() != before:
			rejected_during = false
	_check(rejected_during and guard > 5, "switch rejected for the whole heavy whiff (%d ticks)" % guard)
	await _frames(30)
	_check(_denied.is_empty(), "no denial signal with two weapons")

	# 5. Charge hold (stub config): freeze at end of startup while held, release picks the level.
	var charger := katana.duplicate() as WeaponDef
	charger.id = &"katana_charge"
	charger.charge_action_id = &"heavy_neutral"
	charger.charge_release_ids = [&"light_opener", &"light_follow", &"light_finish"] as Array[StringName]
	charger.charge_level_ticks = PackedInt32Array([0, 10, 20])
	var charge_loadout := WeaponLoadout.new()
	charge_loadout.slots = [charger, katana] as Array[WeaponDef]
	_check(_player.set_loadout(charge_loadout), "charge loadout installed")
	_reset(Vector3(0, 0, -9))
	await _frames(20)
	_charge.clear()
	_key(KEY_K, true)
	await _frames(70)
	var frozen: bool = _player.action_runner.current_action_id == &"heavy_neutral" and String(_player.action_runner.snapshot().phase) == "startup"
	_check(frozen, "charge action held in startup while heavy is held (%s)" % str(_player.action_runner.snapshot().phase))
	_check(int(_player.get_feedback_state().charge_level) == 2 and not _charge.is_empty() and _charge[_charge.size() - 1][0] == 2, "charge reached the top level (%s)" % str(_charge.slice(-1)))
	_key(KEY_K, false)
	await _frames(2)
	_check(_player.action_runner.current_action_id == &"light_finish", "release starts charge_release_ids[2] (got %s)" % _player.action_runner.current_action_id)
	await _frames(60)

	# 6. Single available weapon: the key flashes instead of erroring.
	var solo := WeaponLoadout.new()
	solo.slots = [katana, null] as Array[WeaponDef]
	_check(_player.set_loadout(solo), "solo loadout installed")
	_reset(Vector3(0, 0, -9))
	await _frames(10)
	_tap(KEY_SWITCH)
	await _frames(3)
	_check(_denied == ["only_one_weapon"] and _switches.is_empty() and _weapon_id() == "katana", "single weapon: denied once, no switch (%s)" % str(_denied))

	# 7. Legacy player (no loadout) is unchanged.
	var legacy := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(legacy)
	var legacy_switches := []
	legacy.weapon_switched.connect(func(_s: int, _d: WeaponDef, _c: bool) -> void: legacy_switches.append(1))
	await _frames(10)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SWITCH as Key
	event.keycode = KEY_SWITCH as Key
	event.pressed = true
	legacy.collector.accept_input_event(event)
	await _frames(5)
	_check(legacy.weapon_loadout == null and legacy_switches.is_empty() and legacy.active_weapon() == null, "legacy player ignores the switch key")
	_check(legacy.action_runner != null and legacy.action_runner.opener_id == &"light_opener", "legacy runner untouched")
	_check(String(legacy.get_feedback_state().weapon_id) == "katana", "legacy feedback reports katana")

	print("WEAPON_SWITCH_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
