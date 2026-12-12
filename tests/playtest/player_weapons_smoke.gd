extends SceneTree

# Player weapon module smoke: the slot, switch, carry and charge state lives in PlayerWeapons while the player keeps the
# compatibility properties, signals and combat order. Run:
#   godot --headless --path . --script res://tests/playtest/player_weapons_smoke.gd

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
const KEY_TAB := 4194306
const KEY_K := 75

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _tap(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code as Key
		event.keycode = code as Key
		event.pressed = pressed
		_player.collector.accept_input_event(event)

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

func _rig_visibility(slot_index: int) -> Array[bool]:
	var out: Array[bool] = []
	for key in ["rig", "offhand"]:
		var node: Variant = (_player._slots[slot_index] as Dictionary).get(key)
		if node != null and is_instance_valid(node):
			out.append((node as Node3D).visible)
	return out

func _check_switching() -> void:
	var weapons: RefCounted = _player._weapons
	var switched: Array = []
	var denied: Array = []
	_player.weapon_switched.connect(func(slot: int, def: WeaponDef, cancel: bool) -> void: switched.append([slot, def.id, cancel]))
	_player.weapon_switch_denied.connect(func(reason: String) -> void: denied.append(reason))
	var single := WeaponLoadout.new()
	single.slots = [WeaponRegistry.get_def(&"katana"), null] as Array[WeaponDef]
	_player.set_loadout(single)
	_player.reset_player()
	await _frames(4)
	_tap(KEY_TAB)
	await _frames(3)
	_check(denied == ["only_one_weapon"] and switched.is_empty(), "single weapon: the press is denied and nothing switches (%s)" % str(denied))
	_check(not bool(_player.get_feedback_state().get("switch_ready", true)) and not weapons.switch_legal(), "single weapon: switch_ready is false")

	var pair := WeaponLoadout.new()
	pair.slots = [WeaponRegistry.get_def(&"katana"), WeaponRegistry.get_def(&"twin_blades")] as Array[WeaponDef]
	_player.set_loadout(pair)
	_player.reset_player()
	await _frames(12)
	_check(weapons.switch_legal() == bool(_player.get_feedback_state().get("switch_ready", false)) and weapons.switch_legal(), "two weapons at neutral: switch_ready matches the module")
	switched.clear()
	_tap(KEY_TAB)
	await _frames(2)
	_check(switched.size() == 1 and switched[0][0] == 1 and not switched[0][2], "neutral switch fires one signal on slot 1")
	_check(weapons.active_slot == 1 and _player._active_slot == 1 and pair.active == 1, "module, compat property and loadout agree on the new slot")
	_check(_player.action_runner == weapons.slots[1].runner, "player runner follows the switch")
	_check(not weapons.switch_legal(), "the cooldown blocks an immediate second switch")
	_tap(KEY_TAB)
	await _frames(weapons.SWITCH_COOLDOWN_TICKS + 3)
	_check(switched.size() == 2 and weapons.active_slot == 0, "a press buffered in the cooldown switches back once it ends")

	# A hit drops a buffered press and any pending carry; the weapon stays as it was.
	_player.reset_player()
	await _frames(12)
	switched.clear()
	_tap(KEY_TAB)
	_player.receive_enemy_attack({"damage": 5.0, "attacker_position": Vector3(0, 0, -3), "attacker_id": 9, "attack": "smoke"})
	await _frames(40)
	_check(switched.is_empty() and weapons.active_slot == 0, "a press made on the hit tick does not switch afterwards")
	weapons.clear_switch_state()
	_check(weapons._carry_step == 0 and weapons._switch_buffer_tick == -1000, "clear_switch_state resets the buffer and the carry")

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

## Bow draw: heavy held freezes the charge action, the hold ticks climb through the levels, release starts the shot.
func _check_charge() -> void:
	var weapons: RefCounted = _player._weapons
	var bow := WeaponRegistry.get_def(&"bow")
	var loadout := WeaponLoadout.new()
	loadout.slots = [bow, WeaponRegistry.get_def(&"katana")] as Array[WeaponDef]
	_player.set_loadout(loadout)
	_player.reset_player()
	var charges: Array = []
	var logs: Array = []
	_player.charge_changed.connect(func(level: int, ratio: float) -> void: charges.append([level, ratio]))
	_player.weapon_log.connect(func(event: String, data: Dictionary) -> void: logs.append([event, data]))
	await _frames(10)
	_check(not weapons.charge_frozen and weapons.charge_level == 0 and weapons.charge_ticks == 0, "idle bow: no charge state")
	_key(KEY_K, true)
	await _frames(40)
	_check(weapons.charge_frozen and weapons.charge_ticks > 0, "holding heavy freezes the draw and counts hold ticks")
	_check(_player._charge_frozen == weapons.charge_frozen and _player._charge_ticks == weapons.charge_ticks and _player._charge_level == weapons.charge_level, "compat charge properties mirror the module")
	_check(int(_player.get_feedback_state().get("charge_level", -1)) == weapons.charge_level, "feedback charge_level reads the module")
	_check(not charges.is_empty() and charges[charges.size() - 1][1] > 0.0, "charge_changed carries a growing ratio")
	_check(_player.is_committed() == false, "a frozen draw is not a committed action")
	await _frames(70)
	_check(weapons.charge_level == bow.charge_level_ticks.size() - 1 or weapons.charge_level >= 1, "the hold reaches a higher level")
	var held_level: int = weapons.charge_level
	logs.clear()
	_key(KEY_K, false)
	await _frames(3)
	var released: Array = logs.filter(func(row: Array) -> bool: return row[0] == "weapon_charge_release")
	_check(released.size() == 1 and int(released[0][1].get("level", -1)) == held_level, "release logs the held level once (%s)" % str(logs))
	_check(not weapons.charge_frozen and weapons.charge_ticks == 0 and weapons.charge_level == 0, "release clears the hold state")
	_check(charges[charges.size() - 1] == [0, 0.0], "release publishes level 0 ratio 0")

	# Cancelling by writing the compat property keeps working; reset_charge reports only when something was held.
	charges.clear()
	weapons.reset_charge()
	_check(charges.is_empty(), "reset on an idle player emits nothing")
	_player._charge_frozen = true
	weapons.reset_charge()
	_check(charges == [[0, 0.0]] and not _player._charge_frozen, "reset after a compat write emits once and clears the flag")

func _run() -> void:
	IsolatedUserConfig.begin("player_weapons_smoke")
	_make_floor()
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	await _frames(2)
	var weapons: RefCounted = _player._weapons
	_check(weapons != null and weapons.slots.is_empty() and _player._slots.is_empty(), "no slots before a loadout is installed")
	_check(_player.active_weapon() == null and weapons.slot_count() == 0, "no active weapon without a loadout")

	var loadout := WeaponLoadout.new()
	loadout.slots = [WeaponRegistry.get_def(&"twin_blades"), WeaponRegistry.get_def(&"gauntlets")] as Array[WeaponDef]
	var loadout_events: Array = []
	_player.loadout_changed.connect(func(l: WeaponLoadout) -> void: loadout_events.append(l))
	_check(_player.set_loadout(loadout), "set_loadout accepted")
	_check(loadout_events.size() == 1 and loadout_events[0] == loadout, "loadout_changed emitted once")
	_check(weapons.slots.size() == 2 and weapons.slot_count() == 2, "module owns one slot per loadout entry")
	_check(_player._slots == weapons.slots, "compat _slots is the module array, not a copy")
	_check(_player._active_slot == weapons.active_slot and weapons.active_slot == 0, "compat _active_slot mirrors the module")
	_check(_player.active_weapon() == weapons.active_def() and weapons.active_def().id == &"twin_blades", "active_def is the first weapon")
	var first_slot: Dictionary = weapons.slots[0]
	_check(_player.action_runner == first_slot.runner, "player action_runner points at the active slot runner")
	_check((first_slot.runner as ActionRunner).buffer_ticks == _player.INPUT_BUFFER_TICKS, "slot runners use the player buffer window")
	var visible_first := _rig_visibility(0)
	var visible_second := _rig_visibility(1)
	_check(not visible_first.is_empty() and not visible_first.has(false), "active slot rigs are visible")
	_check(not visible_second.is_empty() and not visible_second.has(true), "inactive slot rigs are hidden")
	var old_rigs: Array = []
	for slot in weapons.slots:
		for key in ["rig", "offhand"]:
			if (slot as Dictionary).get(key) != null:
				old_rigs.append((slot as Dictionary).get(key))

	_player._active_slot = 1
	_check(weapons.active_slot == 1 and weapons.active_def().id == &"gauntlets", "writing the compat property writes the module")
	_player._active_slot = 0

	var forearm_children_before := _player.get_node("Motor/ArmRig/Forearm").get_child_count()
	_check(_player.set_loadout(loadout), "set_loadout can run again")
	await _frames(2)
	var alive := 0
	for rig in old_rigs:
		if is_instance_valid(rig):
			alive += 1
	_check(alive == 0, "reinstalling frees the previous rigs (%d alive)" % alive)
	_check(weapons.slots.size() == 2 and _player.get_node("Motor/ArmRig/Forearm").get_child_count() == forearm_children_before, "reinstall rebuilds without leaking forearm children")

	var holes := WeaponLoadout.new()
	holes.slots = [null, WeaponRegistry.get_def(&"katana")] as Array[WeaponDef]
	_check(_player.set_loadout(holes) and weapons.slot_count() == 1 and weapons.slots[0] == null, "null loadout entries stay null slots and are not counted")
	_check(_player.active_weapon().id == &"katana" and weapons.active_slot == 1, "loadout without slot 0 activates the first real weapon")
	_check(not _player.set_loadout(null), "null loadout is refused")

	await _check_switching()
	await _check_charge()

	IsolatedUserConfig.end()
	print("PLAYER_WEAPONS_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
