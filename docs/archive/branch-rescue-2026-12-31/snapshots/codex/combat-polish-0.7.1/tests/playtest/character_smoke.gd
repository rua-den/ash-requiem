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

	# ---- roster, persistence, locks
	_check(CharacterRegistry.ids() == [&"ronin", &"kagari", &"nokori", &"warden"], "roster ids %s" % str(CharacterRegistry.ids()))
	_check(CharacterRegistry.selected() == &"ronin", "default selection ronin")
	_check(CharacterRegistry.is_unlocked(&"ronin"), "ronin unlocked in PLAY")
	_check(not CharacterRegistry.is_unlocked(&"kagari") and not CharacterRegistry.is_unlocked(&"nokori"), "kagari/nokori locked in PLAY")
	_check(not CharacterRegistry.is_unlocked(&"nobody"), "unknown id locked")
	_check(CharacterRegistry.select(&"nokori") and CharacterRegistry.selected() == &"nokori", "select persists")
	_check(not CharacterRegistry.select(&"nobody") and CharacterRegistry.selected() == &"nokori", "select rejects unknown")
	_check(FileAccess.file_exists(CFG), "character.cfg written")
	_check(CharacterRegistry.resolve_id(&"nokori") == &"ronin", "locked selection resolves to ronin in PLAY")
	_check(CharacterRegistry.unlock(&"kagari") and CharacterRegistry.is_unlocked(&"kagari"), "unlock persists flag")
	_check(not CharacterRegistry.is_unlocked(&"nokori"), "other character still locked")
	CharacterRegistry.lock(&"kagari")
	_check(not CharacterRegistry.is_unlocked(&"kagari"), "lock reverts flag")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(CharacterRegistry.is_unlocked(&"kagari") and CharacterRegistry.is_unlocked(&"nokori"), "TRAINING unlocks all")
	_check(CharacterRegistry.resolve_id(&"nokori") == &"nokori", "TRAINING resolves selection")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY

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
	var receiver: HitReceiver = _stub.get_node("HitReceiver")
	await _frames(8)

	# ---- PLAY: locked selection falls back to the ronin
	var kit := CharacterRegistry.apply_to(_player, &"nokori")
	_check(kit is RoninKit and kit.def.id == &"ronin", "PLAY apply_to(locked) falls back to ronin")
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
	_check(not _kit().def.has_ability() or _kit().def.id != &"ronin", "kit swap ended on nokori")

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

	# ---- Nokori: blink, crit window, refusal, dodge refund
	_reset(Vector3(0, 0, -5))
	kit = CharacterRegistry.apply_to(_player, &"nokori")
	await _frames(3)
	_check(kit.trigger_ability(), "nokori ability fires with target in range")
	var p: Vector3 = _player.motor.global_position
	_check(absf(p.z + 6.5) < 0.25 and absf(p.x) < 0.25, "blinks behind target (%.2f, %.2f)" % [p.x, p.z])
	_check(_player.motor.facing.z > 0.9, "faces the target after blink")
	_check(kit.has_mark() and kit.mark_target == _stub, "target marked")
	_check(kit.cooldown_ratio() > 0.99 and not kit.trigger_ability(), "cinder step on cooldown")
	await _frames(3)
	var hp0 := receiver.health
	receiver.apply_damage({"damage": 10.0, "style_event": &"light_opener_hit"})
	await _frames(3)
	_check(is_equal_approx(hp0 - receiver.health, 18.0), "crit adds 80%% (took %.1f)" % (hp0 - receiver.health))
	_check(kit.crits == 1, "crit counted")
	kit.mark_left = 0.0
	hp0 = receiver.health
	receiver.apply_damage({"damage": 10.0, "style_event": &"light_opener_hit"})
	await _frames(3)
	_check(is_equal_approx(hp0 - receiver.health, 10.0), "no bonus after window closes")
	# No target in range: refused, cooldown untouched.
	kit.cooldown_left = 0.0
	_stub.global_position = Vector3(0, 0, -30)
	await _frames(3)
	_check(not kit.trigger_ability() and kit.cooldown_left == 0.0, "refused without target; no cooldown spent")
	# Passive: kill shortly after a dodge refunds a charge.
	_reset(Vector3(0, 0, -3))
	kit.reset_tracking()
	await _frames(4)
	_tap(KEY_F)
	await _frames(4)
	_check(_player.is_dodging() and _player.get("_dodge_starts").size() == 1, "dodge registered")
	receiver.apply_damage({"damage": 1.0e9, "style_event": &"light_finish_hit"})
	await _frames(3)
	_check(kit.refunds == 1 and _player.get("_dodge_starts").size() == 0, "kill within window refunds dodge charge (refunds %d)" % kit.refunds)
	await _frames(40)
	_reset(Vector3(0, 0, -3))
	kit.reset_tracking()
	kit.refunds = 0
	await _frames(4)
	receiver.apply_damage({"damage": 1.0e9, "style_event": &"light_finish_hit"})
	await _frames(3)
	_check(kit.refunds == 0, "kill with no recent dodge does not refund")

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
		_check(select.cards.size() == 4, "%s select shows 4 cards" % tag)
		var locked_tags := 0
		for card in select.cards:
			if card.find_child("LockedTag", true, false) != null:
				locked_tags += 1
		_check(locked_tags == (2 if mode == PlaytestSession.Mode.PLAY else 0), "%s select lock overlays (%d)" % [tag, locked_tags])
		var committed: StringName = CharacterRegistry.selected()
		select.cards[1].pressed.emit()
		_check(confirmed.is_empty() and CharacterRegistry.selected() == committed, "%s card only selects and previews" % tag)
		_check(select._preview_holders[1].visible and select.enter_button.is_visible_in_tree(), "%s clicked card preview and Enter Fight visible" % tag)
		if mode == PlaytestSession.Mode.PLAY:
			_check(select.status.text.contains("Unlocks in story"), "PLAY locked message")
		else:
			select.enter_button.pressed.emit()
			_check(confirmed == [&"kagari"] and CharacterRegistry.selected() == &"kagari", "TRAINING Enter Fight confirms the selected fighter")
		select.cards[0].pressed.emit()
		select.enter_button.pressed.emit()
		_check(confirmed.has(&"ronin") and CharacterRegistry.selected() == &"ronin", "%s select ronin confirm persists" % tag)
		select.queue_free()
		await process_frame
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("CHARACTER_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
