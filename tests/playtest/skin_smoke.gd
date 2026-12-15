extends SceneTree

# Skin system: registry + validator, per-class persistence (throwaway cfg), every class x skin builds the right
# model family with weapons mounted on the hand bone, armour palette, select-screen skin switcher.
#   godot --headless --path . --script res://tests/playtest/skin_smoke.gd

const CFG := "user://skin_smoke.cfg"

var _failures: Array[String] = []
var _checks := 0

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

## Rest-pose head height of the Quaternius skeleton in metres (feet at y 0 is checked by the capture sheet).
func _rest_height(sk: Skeleton3D) -> float:
	var top := 0.0
	for i in sk.get_bone_count():
		top = maxf(top, sk.get_bone_global_rest(i).origin.y)
	return top

func _run() -> void:
	CharacterRegistry.config_path = CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true

	# ---- registry + validator
	var errors := SkinRegistry.validate()
	_check(errors.is_empty(), "skin data valid %s" % str(errors))
	_check(SkinRegistry.all().size() == 7, "7 skins (%d)" % SkinRegistry.all().size())
	var defaults := {&"ronin": &"ashcroft_plate", &"kagari": &"kagari_hood", &"nokori": &"nokori_ragged", &"warden": &"warden_watch"}
	var bodies := {&"ronin": &"male", &"kagari": &"female", &"nokori": &"female", &"warden": &"male"}
	var variants := {&"ronin": &"heavy_plate", &"kagari": &"light_hood", &"nokori": &"ragged_cloth", &"warden": &"heavy_plate"}
	for def in CharacterRegistry.all():
		var skin := SkinRegistry.get_skin(def.default_skin)
		_check(def.default_skin == defaults[def.id] and skin != null, "%s default skin %s" % [def.id, def.default_skin])
		_check(skin.model_family == SkinDef.FAMILY_QUATERNIUS and skin.armor_variant == variants[def.id] and skin.unlocked_by_default, "%s default is a realistic unlocked skin (%s)" % [def.id, skin.armor_variant])
		_check(skin.body == bodies[def.id], "%s default body %s" % [def.id, skin.body])
		_check(def.skins.size() == (1 if def.id == &"warden" else 2), "%s skin count %d" % [def.id, def.skins.size()])
	_check(SkinRegistry.get_skin(&"nope") == null and not SkinRegistry.is_unlocked(&"nope"), "unknown skin")
	# Broken data is caught.
	var broken := CharacterDef.new()
	broken.id = &"broken"
	CharacterRegistry.all().append(broken)
	_check(SkinRegistry.validate().size() >= 2, "validator flags a class without skins")
	CharacterRegistry.all().erase(broken)

	# ---- unlock/fallback: fresh isolated cfg, Warden is unlocked by default and must resolve to itself
	_check(CharacterRegistry.is_unlocked(&"warden") and CharacterRegistry.resolve_id(&"warden") == &"warden", "warden resolves to itself in PLAY (fresh cfg)")
	_check(CharacterRegistry.resolve_id(&"kagari") == &"ronin" and CharacterRegistry.resolve_id(&"nokori") == &"ronin", "locked kagari/nokori fall back to ronin in PLAY")
	_check(CharacterRegistry.get_def(&"warden").default_skin != CharacterRegistry.get_def(&"ronin").default_skin, "warden and ronin wear different skins")

	# ---- persistence + locks (per class)
	var ronin := CharacterRegistry.get_def(&"ronin")
	var kagari := CharacterRegistry.get_def(&"kagari")
	_check(SkinRegistry.selected_id(ronin) == &"ashcroft_plate", "fresh cfg selects the default")
	_check(not SkinRegistry.is_unlocked(&"ronin_chibi"), "chibi locked in PLAY")
	_check(SkinRegistry.select(ronin, &"ronin_chibi") and SkinRegistry.selected_id(ronin) == &"ronin_chibi", "select persists")
	_check(SkinRegistry.resolve(ronin).id == &"ashcroft_plate", "locked skin resolves to the default")
	_check(not SkinRegistry.select(ronin, &"kagari_hood") and not SkinRegistry.select(ronin, &"nope"), "select rejects foreign/unknown skins")
	_check(SkinRegistry.selected_id(kagari) == &"kagari_hood", "selection is per class")
	_check(SkinRegistry.unlock(&"ronin_chibi") and SkinRegistry.resolve(ronin).id == &"ronin_chibi", "unlock lets the chibi through")
	SkinRegistry.lock(&"ronin_chibi")
	_check(SkinRegistry.resolve(ronin).id == &"ashcroft_plate", "lock reverts")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(SkinRegistry.resolve(ronin).id == &"ronin_chibi", "TRAINING unlocks every skin")

	# ---- armour palette API stays backward compatible
	var plate := SkinRegistry.get_skin(&"ashcroft_plate")
	var hood := SkinRegistry.get_skin(&"kagari_hood")
	var a := SkinRegistry.build_model(plate) as SuperheroCharacterModel
	var b := SkinRegistry.build_model(hood) as SuperheroCharacterModel
	_check(a != null and b != null and a.armor_variant == &"heavy_plate" and b.armor_variant == &"light_hood", "factory sets armour variant")
	_check(a.armor_palette != b.armor_palette and not a.armor_palette.is_empty(), "factory passes distinct palettes")
	a.free()
	b.free()
	var chibi := SkinRegistry.build_model(SkinRegistry.get_skin(&"kagari_chibi"))
	_check(chibi is SkeletalCharacterModel and not chibi is SuperheroCharacterModel, "chibi builds the KayKit model")
	chibi.free()
	_check(SkinRegistry.build_model(null) == null, "null skin builds nothing")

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
	var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(player)
	player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"bow"]))
	await _frames(6)

	# ---- every class x skin
	for def in CharacterRegistry.all():
		for skin_id in def.skins:
			var tag := "%s/%s" % [def.id, skin_id]
			var skin := SkinRegistry.get_skin(skin_id)
			SkinRegistry.select(def, skin_id)
			CharacterRegistry.apply_to(player, def.id)
			await _frames(4)
			var model := player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
			_check(model != null and model.skeleton != null and model.animation_player != null, "%s builds a rigged model" % tag)
			if model == null or model.skeleton == null:
				continue
			var realistic := skin.model_family == SkinDef.FAMILY_QUATERNIUS
			_check(model is SuperheroCharacterModel == realistic, "%s model family" % tag)
			_check((model.animator is SuperheroAnimator) == realistic, "%s animator matches the family" % tag)
			if realistic:
				_check((model as SuperheroCharacterModel).body == skin.body, "%s body %s" % [tag, skin.body])
				var rest_height := _rest_height(model.skeleton)
				_check(rest_height > 1.4 and rest_height < 1.9, "%s body height %.2f m" % [tag, rest_height])
				var armor := (model as SuperheroCharacterModel).armor
				_check(armor != null and armor.get_meta("variant") == skin.armor_variant, "%s armour variant applied" % tag)
			_check(model.hand_attachment != null and model.skeleton.find_bone(model.hand_bone) >= 0, "%s hand bone" % tag)
			await process_frame
			var sword := player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
			var grip := model.hand_attachment.global_transform.basis.orthonormalized() * model.grip_position
			var expected := model.palm_position(false) if realistic and not model._right_palm.is_zero_approx() else model.hand_attachment.global_position + grip
			_check(sword.global_position.distance_to(expected) < 0.02, "%s Katana grip mounted in the hand" % tag)
			if realistic:
				_check(model.bow_pose != null and model.bow_pose.is_usable(), "%s bow pose usable" % tag)
			_check(not (player.get_node("Motor/ArmRig/UpperArm") as Node3D).visible, "%s procedural arm hidden" % tag)
	# Swapping from a realistic skin to chibi and back leaves exactly one model.
	CharacterRegistry.apply_visual(player, ronin, SkinRegistry.get_skin(&"ashcroft_plate"))
	CharacterRegistry.apply_visual(player, ronin, SkinRegistry.get_skin(&"ronin_chibi"))
	await _frames(2)
	var count := 0
	for child in player.get_node("Motor/Body").get_children():
		if String(child.name).begins_with("CharModel"):
			count += 1
	_check(count == 1, "one model after skin swaps (%d)" % count)
	player.queue_free()
	await process_frame

	# ---- select screen skin switcher
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	SkinRegistry.lock(&"ronin_chibi")
	SkinRegistry.select(ronin, &"ashcroft_plate")
	var select := CharacterSelect.new()
	root.add_child(select)
	select.open(PlaytestSession.Mode.PLAY)
	await process_frame
	await process_frame
	_check(select.cards.size() == 4 and select.skin_labels.size() == 4, "4 cards with skin rows")
	_check(select.skin_labels[0].text.contains("BLACKENED PLATE") and select.skin_prev_buttons[0].visible, "ronin shows its default skin and arrows")
	_check(select.skin_prev_buttons[0].focus_mode == Control.FOCUS_ALL and select.skin_next_buttons[0].focus_mode == Control.FOCUS_ALL, "skin buttons take pad focus")
	_check(not select.skin_next_buttons[3].visible, "warden has one skin: no arrows")
	select.skin_next_buttons[0].pressed.emit()
	await process_frame
	_check(select.skin_labels[0].text.contains("CHIBI") and select.skin_labels[0].text.contains("LOCKED"), "chibi shown as locked in PLAY")
	_check(SkinRegistry.selected_id(ronin) == &"ashcroft_plate" and select.status.text.contains("locked"), "locked skin not persisted")
	select.skin_next_buttons[0].pressed.emit()
	_check(select.skin_labels[0].text.contains("BLACKENED PLATE"), "cycle wraps")
	SkinRegistry.unlock(&"ronin_chibi")
	select.skin_prev_buttons[0].pressed.emit()
	await process_frame
	_check(SkinRegistry.selected_id(ronin) == &"ronin_chibi", "unlocked skin persists on cycle")
	var preview_model := select._preview_players[0].get_node_or_null("Motor/Body/CharModel")
	_check(preview_model != null and not preview_model is SuperheroCharacterModel, "preview shows the chibi model")
	var step := InputEventKey.new()
	step.keycode = KEY_PAGEDOWN
	step.pressed = true
	_check(CharacterSelect._skin_cycle_step(step) == 1, "PageDown cycles")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_SHOULDER
	pad.pressed = true
	_check(CharacterSelect._skin_cycle_step(pad) == -1, "left shoulder cycles back")
	select.queue_free()
	await process_frame
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("SKIN_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
