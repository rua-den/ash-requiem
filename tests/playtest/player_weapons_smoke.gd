extends SceneTree

# Player weapon module smoke: the slot, switch, carry and charge state lives in PlayerWeapons while the player keeps the
# compatibility properties, signals and combat order. Run:
#   godot --headless --path . --script res://tests/playtest/player_weapons_smoke.gd

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D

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

	IsolatedUserConfig.end()
	print("PLAYER_WEAPONS_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
