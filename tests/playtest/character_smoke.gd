extends SceneTree

# Character roster smoke: registry, persistence, locks, apply_to, abilities, passives, select UI.
#   godot --headless --path . --script res://tests/playtest/character_smoke.gd

const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const KEY_J := 74
const KEY_F := 70
const KEY_L := 76
const CFG := "user://character_smoke.cfg"

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _stub: Node3D
var _issen_signals: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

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

func _real_wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout

func _reset(stub_pos: Vector3) -> void:
	_player.reset_player()
	_player.motor.global_position = Vector3.ZERO
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_stub.global_position = stub_pos
	_stub.threatening = false
	_stub.in_cue = false
	_stub.unblockable = false
	_stub.issen_calls.clear()
	_stub.get_node("HitReceiver").reset_health()
	_stub.alive = true

func _kit() -> CharacterKit:
	return CharacterRegistry.current_kit(_player)

func _run() -> void:
	CharacterRegistry.config_path = CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	PlaytestSession.mode = PlaytestSession.Mode.PLAY

	# ---- current roster and old-save compatibility
	_check(CharacterRegistry.ids() == [&"ronin", &"kagari"], "Kane/Kagari are the only roster ids")
	_check(CharacterRegistry.get_def(&"ronin").display_name == "Kane", "Kane retains the older ronin ID")
	_check(CharacterRegistry.get_def(&"kagari").display_name == "Kagari", "Kagari display name")
	_check(CharacterRegistry.selected() == &"ronin", "fresh selection is Kane")
	_check(CharacterRegistry.is_unlocked(&"ronin"), "Kane playable in fresh PLAY")
	var dev_roster := OS.is_debug_build() or OS.has_feature("dev_roster")
	_check(CharacterRegistry.is_unlocked(&"kagari") == dev_roster, "Kagari requires a development build")
	_check(not CharacterRegistry.unlock(&"kagari"), "a persistent unlock cannot grant access to Kagari")
	_check(CharacterRegistry.select(&"ronin"), "Kane selection persists")
	_check(FileAccess.file_exists(CFG), "character.cfg written")
	var legacy := ConfigFile.new()
	legacy.set_value("skin", "ronin", "ronin_chibi")
	legacy.set_value("skins_unlocked", "ronin_chibi", true)
	legacy.set_value("unlocked", "nokori", true)
	for id: StringName in [&"warden", &"nokori", &"nobody"]:
		legacy.set_value("character", "selected", String(id))
		_check(legacy.save(CFG) == OK, "seed old selection %s" % id)
		var saved_md5 := FileAccess.get_md5(CFG)
		for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING]:
			PlaytestSession.mode = mode
			_check(CharacterRegistry.get_def(id) == null and not CharacterRegistry.is_unlocked(id), "%s retired in mode %s" % [id, mode])
			_check(CharacterRegistry.selected() == &"ronin" and CharacterRegistry.resolve_id(id) == &"ronin", "%s resolves to Kane in mode %s" % [id, mode])
			_check(not CharacterRegistry.select(id) and not CharacterRegistry.unlock(id), "%s cannot be selected or unlocked" % id)
		_check(FileAccess.get_md5(CFG) == saved_md5, "legacy load never rewrites the save")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	legacy.set_value("character", "selected", "kagari")
	legacy.set_value("unlocked", "kagari", true)
	_check(legacy.save(CFG) == OK, "seed a legacy Kagari selection and unlock")
	var legacy_md5 := FileAccess.get_md5(CFG)
	for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING]:
		PlaytestSession.mode = mode
		var expected: StringName = &"kagari" if dev_roster else &"ronin"
		_check(CharacterRegistry.selected() == expected and CharacterRegistry.resolve_id(&"kagari") == expected, "legacy Kagari obeys the build gate in mode %d" % mode)
		_check(CharacterRegistry.is_unlocked(&"kagari") == dev_roster, "legacy Kagari unlock cannot bypass the build gate")
		_check(not CharacterRegistry._is_unlocked_for_build(&"kagari", false), "release policy blocks Kagari even with an old unlock in mode %d" % mode)
		_check(CharacterRegistry._is_unlocked_for_build(&"ronin", false), "Kane remains playable in release mode %d" % mode)
		_check(SkinRegistry.resolve(CharacterRegistry.get_def(&"ronin")).id == &"kane_r4_graphite", "legacy Kane skin respects the NG+ gate")
	_check(FileAccess.get_md5(CFG) == legacy_md5, "resolving a legacy config preserves its contents")
	_check(CharacterRegistry.select(&"kagari") == dev_roster, "selecting Kagari obeys the build gate")
	_check(CharacterRegistry.select(&"ronin"), "reset fixture to Kane")

	# ---- world
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_stub = STUB.new()
	_stub.stable_id = 601
	root.add_child(_stub)
	_stub.global_position = Vector3(0, 0, -5)
	_player.set_target_candidates([_stub])
	await _frames(8)

	# ---- PLAY: retired selection falls back to Kane
	var kit := CharacterRegistry.apply_to(_player, &"nokori")
	_check(kit is RoninKit and kit.def.id == &"ronin", "PLAY apply_to(retired) falls back to Kane")
	_check(_player.get_node_or_null("Motor/Body/CharModel") != null, "ronin uses the rigged model")
	_check(InputMap.has_action(&"character_ability"), "character_ability action registered")
	var has_key := false
	var has_pad := false
	for ev in InputMap.action_get_events(&"character_ability"):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_U:
			has_key = true
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
			has_pad = true
	_check(has_key and has_pad, "ability bound to U and pad Y")

	# ---- TRAINING: apply each character
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	for id in CharacterRegistry.ids():
		kit = CharacterRegistry.apply_to(_player, id)
		_check(kit != null and kit.def.id == id and _kit() == kit, "apply_to %s attaches kit" % id)
		var model := _player.get_node_or_null("Motor/Body/CharModel")
		var def := CharacterRegistry.get_def(id)
		_check(model != null and model.get_parent().has_meta(SkeletalCharacterModel.BODY_META), "%s model presence" % id)
		var ronin_visible := (_player.get_node("Motor/Body/Hakama") as Node3D).visible
		_check(not ronin_visible, "%s hides ronin parts" % id)
		_check(_player.get_children().filter(func(c: Node) -> bool: return c is CharacterKit).size() == 1, "%s single kit" % id)
		var hud := kit.get_hud_data()
		_check(hud.has("cooldown_ratio") and hud.has("ability_name") and hud.has("ready") and hud.has("active_ratio"), "%s hud data" % id)
		_check(hud.ability_name == def.ability_name and hud.has_ability == def.has_ability(), "%s hud ability name" % id)
		await _frames(2)
	_check(_kit().def.id == &"kagari" and _kit().def.has_ability(), "kit swap ended on Kagari")

	# ---- Kagari: ward, slow, cooldown, perfect-guard heal
	_reset(Vector3(1.5, 0, 0))
	kit = CharacterRegistry.apply_to(_player, &"kagari")
	await _frames(3)
	_check(kit.is_ready() and is_zero_approx(kit.cooldown_ratio()), "kagari ready")
	_check(kit.trigger_ability(), "kagari ability fires")
	var ward: AshWardSeal = kit.ward
	_check(is_instance_valid(ward) and kit.ward_active(), "ward spawned")
	_check(kit.cooldown_ratio() > 0.99, "cooldown starts full")
	_check(not kit.trigger_ability(), "no recast on cooldown")
	await _frames(30)
	_check(kit.cooldown_ratio() < 0.99 and kit.cooldown_left < kit.cooldown_total, "cooldown ticks down")
	await _frames(10)
	_check(kit.is_slowed(_stub), "enemy inside ward slowed")
	_check(is_equal_approx(_stub.status.speed_scale(), 0.5), "slowed enemy runs at half speed (scale %.2f)" % _stub.status.speed_scale())
	_stub.global_position = Vector3(8, 0, 0)
	await _frames(4)
	_check(not kit.is_slowed(_stub) and is_equal_approx(_stub.status.speed_scale(), 1.0), "enemy outside ward not slowed")
	_stub.global_position = Vector3(1.5, 0, 0)
	await _frames(3)
	_check(kit.is_slowed(_stub), "enemy re-enters ward")
	# Real perfect guard: heal + ward extension.
	_player.health = 50.0
	var remaining_before := ward.remaining
	_key(KEY_L, true)
	await _frames(3)
	var outcome: String = _player.receive_enemy_attack({"damage": 10.0, "attacker_position": _stub.global_position, "attacker_id": 601})
	_check(outcome == "perfect_guard", "perfect guard outcome " + outcome)
	_check(is_equal_approx(_player.health, 60.0), "perfect guard heals 10 (health %.1f)" % _player.health)
	_check(ward.remaining > remaining_before + 1.0, "perfect guard extends ward")
	_key(KEY_L, false)
	await _frames(20)
	# Ward expiry releases the enemy.
	ward.remaining = 0.02
	await _frames(6)
	_check(not kit.ward_active() and not kit.is_slowed(_stub) and is_equal_approx(_stub.status.speed_scale(), 1.0), "ward expiry releases enemy")
	_player.health = 100.0
	_player.receive_enemy_attack({"damage": 5.0, "attacker_position": Vector3(0, 0, 5), "attacker_id": 601})
	_check(_player.health < 100.0, "non-perfect-guard hit does not heal")

	# ---- Ronin: Issen slow-mo lasts longer than the base 0.25 s
	_reset(Vector3(0, 0, -2.5))
	kit = CharacterRegistry.apply_to(_player, &"ronin")
	_player.issen_performed.connect(func(kind: String, _t: Node) -> void: _issen_signals.append(kind))
	_check(not kit.def.has_ability() and not kit.trigger_ability(), "ronin has no active ability")
	_stub.threatening = true
	await _frames(3)
	_stub.in_cue = true
	await _frames(2)
	_tap(KEY_F)
	await _frames(14)
	_check(_issen_signals == ["true"], "true issen performed")
	_check(is_equal_approx(Engine.time_scale, 0.25), "slow-mo engaged")
	await _real_wait(0.4)
	_check(is_equal_approx(Engine.time_scale, 0.25) and kit.extending, "slow-mo still held after the base 0.25 s")
	await _real_wait(0.6)
	_check(is_equal_approx(Engine.time_scale, 1.0) and not kit.extending, "slow-mo released after the extended window")
	_player.reset_player()
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale 1.0 after reset")

	# ---- select screen
	for mode in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING]:
		var select := CharacterSelect.new()
		root.add_child(select)
		var confirmed: Array[StringName] = []
		select.confirmed.connect(func(id: StringName) -> void: confirmed.append(id))
		select.open(mode)
		await process_frame
		await process_frame
		var tag := "PLAY" if mode == PlaytestSession.Mode.PLAY else "TRAINING"
		_check(select.cards.size() == 2, "%s select shows exactly two cards" % tag)
		var locked_tags := 0
		for card in select.cards:
			if card.find_child("LockedTag", true, false) != null:
				locked_tags += 1
		_check(locked_tags == 0, "%s neither fighter has a lock overlay" % tag)
		var current := CharacterRegistry.ids().find(CharacterRegistry.selected())
		_check(current >= 0 and select._selected_tags[current].visible, "%s persisted choice is marked on open" % tag)
		select.cards[1].pressed.emit()
		_check(confirmed.is_empty(), "%s card selection does not advance" % tag)
		_check(CharacterRegistry.selected() == &"kagari", "%s Kagari is selectable" % tag)
		select.cards[0].pressed.emit()
		_check(confirmed.is_empty() and CharacterRegistry.selected() == &"ronin", "%s card selects without advancing" % tag)
		select.continue_button.pressed.emit()
		_check(confirmed.has(&"ronin"), "%s explicit Continue confirms ronin" % tag)
		select.queue_free()
		await process_frame
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("CHARACTER_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
