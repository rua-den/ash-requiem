extends SceneTree
## Weapon preview: framing after the HAND view, the in-hand moves of every weapon, the player-language card,
## equipped comparison, the weapon-slot screen's swap / empty slot, and that previewing writes nothing.

## The skins the owner plays: each is its own model and animator, so the HAND view is checked in them too.
const OWNER_SKINS := {&"ronin": &"kane_r4_graphite", &"kagari": &"kagari_r34"}
## Weapons whose swing is longer than the HAND view frames: their far end may leave the stage, the fighter may not.
const CUT_REACH: Array[StringName] = [&"chain_whip"]
## For those, the least the standing fighter may measure, as a share of the stage height.
const MIN_FIGHTER_HEIGHT := 0.3

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL ", what)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _save_stamp() -> String:
	var out := ""
	for file in DirAccess.get_files_at("user://"):
		if file.ends_with(".cfg") or file.ends_with(".json") or file.ends_with(".save"):
			out += file + ":" + FileAccess.get_md5("user://" + file) + ";"
	return out

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(4)
	await _check_steady(menu.armory)
	var saves := _save_stamp()
	var session_mode := PlaytestSession.mode
	var armory: AshArmory = menu.armory
	armory.open(AshArmory.Tab.WEAPONS)
	var stage := armory.stage
	armory.set_view(AshArmoryStage.View.HAND)
	for id in WeaponRegistry.available_ids():
		var def := WeaponRegistry.get_def(id)
		armory.select(id)
		await _frames(2)
		_check(stage.demo != null and stage.demo.weapon == def, "%s: fighter holds it" % id)
		_check(not stage.turntable.visible and stage.demo.visible, "%s: hand view shows the fighter only" % id)
		var moves := AshWeaponDemo.moves_for(def)
		_check(moves.size() >= 3, "%s: at least three moves" % id)
		for move in moves:
			for action_id: StringName in move["ids"]:
				_check(stage.demo.player.action_runner.has_action(action_id), "%s: move %s exists" % [id, action_id])
		var played: Array[String] = []
		for i in 200:
			await physics_frame
			var action: CombatAction = stage.demo.player.action_runner.current_action
			if action != null and not played.has(String(action.action_id)):
				played.append(String(action.action_id))
		_check(not played.is_empty(), "%s: an attack plays" % id)
		_check(stage.demo.player.motor.position.distance_to(AshWeaponDemo.HOME) < 0.5, "%s: fighter stays on the dais" % id)
		_check(armory.sheet.get_node_or_null("Moves") != null and armory.sheet.get_node("Moves").get_child_count() == moves.size(), "%s: card lists the moves" % id)
		var texts := _texts(armory.sheet)
		_check(not " ticks" in texts, "%s: no tick counts on the card" % id)
		var tags := armory.sheet.get_node_or_null("Specials")
		if tags != null:
			var seen: Array[String] = []
			for tag in tags.get_children():
				var text := _texts(tag)
				_check(not seen.has(text), "%s: strength '%s' listed once" % [id, text])
				seen.append(text)
		# Switching to the object view after the hand view still frames the weapon.
		armory.set_view(AshArmoryStage.View.OBJECT)
		await _frames(1)
		var group := stage.turntable.get_child(0) as Node3D
		_check(stage.turntable.visible and group.position.y > 0.4 and group.scale.x > 0.0, "%s: object framed above the dais" % id)
		armory.set_view(AshArmoryStage.View.HAND)
	armory.set_tab(AshArmory.Tab.CHARACTERS)
	await _frames(2)
	var figure := stage.turntable.get_child(0) as Node3D
	_check(figure.position.y > 0.7, "character stands on the dais after the hand view (y %.2f)" % figure.position.y)
	_check(stage.demo == null, "characters tab frees the fighter preview")
	armory.set_tab(AshArmory.Tab.WEAPONS)
	var saved := WeaponRegistry.load_loadout()
	var main: WeaponDef = saved.slots[0]
	armory.select(main.id)
	_check("Equipped as main weapon".to_upper() in _texts(armory.sheet), "equipped weapon is marked")
	for id in WeaponRegistry.available_ids():
		if id != main.id:
			armory.select(id)
			_check(("COMPARED WITH " + main.display_name.to_upper()) in _texts(armory.sheet).to_upper(), "%s compared with the equipped one" % id)
			_check("▲" in _texts(armory.sheet) or "▼" in _texts(armory.sheet), "%s difference marked by shape" % id)
	for pair: Array in [[&"bow", &"katana"], [&"chain_whip", &"bow"], [&"bow", &"gauntlets"]]:
		armory.select(pair[0])
		await _frames(30)
		armory.select(pair[1])
		await _frames(2)
	armory.close()
	_check(stage.demo == null and stage.turntable.get_child_count() == 0, "closing frees the preview")

	var picker: LoadoutPicker = menu.loadout_picker
	picker.open_for_run()
	await _frames(4)
	var two := WeaponRegistry.available_ids()
	picker.choose(0, two[0])
	picker.choose(1, two[1])
	picker._slot_pressed(0)
	picker.swap()
	_check(picker.ids[0] == two[1] and picker.ids[1] == two[0], "swap exchanges the slots")
	picker.pick(picker.ids[1])
	_check(picker.ids[0] == two[0] and picker.ids[1] == two[1], "picking the other slot's weapon swaps")
	picker.choose(1, &"")
	picker.swap()
	_check(picker.ids[0] == two[0] and picker.ids[1] == &"", "an empty slot cannot be swapped into slot 1")
	picker._slot_buttons[1].grab_focus()
	await _frames(2)
	_check("Slot 2 is empty" in _texts(picker.preview), "empty slot says so")
	var held := picker.ids.duplicate()
	picker.pick(picker.ids[0])
	_check(picker.ids == held and "already in slot 1" in _texts(picker.preview), "a tile that cannot be taken says why")
	# A key the player bound to accept is not eaten by the preview's or the swap shortcut.
	var attack_key := InputSettings.current_key("attack")
	InputSettings.set_binding("attack", AshPreviewPanel.VIEW_KEY)
	var press := InputEventKey.new()
	press.keycode = AshPreviewPanel.VIEW_KEY
	press.physical_keycode = AshPreviewPanel.VIEW_KEY
	press.pressed = true
	var shown := picker.preview.stage.view
	_check(not picker.preview.handle_input(press) and picker.preview.stage.view == shown, "attack bound to V stays accept")
	InputSettings.set_binding("attack", attack_key)
	# A bow has no melee reach, so its card holder gets no reach comparison on either bar or numbers.
	var box := VBoxContainer.new()
	AshWeaponSheet.fill(box, WeaponRegistry.get_def(&"katana"), WeaponRegistry.get_def(&"bow"), "", 320.0)
	var reach_bar := box.get_node("Ratings/Bar_reach") as AshWeaponSheet.CompareBar
	_check(reach_bar != null and reach_bar.other == -1, "no reach comparison against a bow")
	box.free()
	_check(picker.preview.stage.demo != null, "the fighter is on the weapon screen")
	picker.visible = false
	_check(picker.preview.stage.demo == null, "hidden weapon screen frees the preview")
	picker.visible = true
	await _frames(2)
	_check(picker.preview.stage.demo != null, "shown again, it rebuilds")
	picker.hide()

	_check(_save_stamp() == saves, "previewing writes no save")
	_check(PlaytestSession.mode == session_mode, "previewing leaves the session alone")
	print("WEAPON_PREVIEW_SMOKE checks=%d failures=%d %s" % [checks, failures.size(), failures])
	quit(1 if not failures.is_empty() else 0)

## Both fighters in their default and owner skins: over a whole loop of every weapon the camera does not move between
## moves and the figure stays put.
func _check_steady(armory: AshArmory) -> void:
	var config := CharacterRegistry.config_path
	CharacterRegistry.config_path = "user://weapon_preview_fighter.tmp"
	for fighter in CharacterRegistry.ids():
		var def := CharacterRegistry.get_def(fighter)
		CharacterRegistry.select(fighter)
		for skin: StringName in [def.default_skin, OWNER_SKINS[fighter]]:
			_check(SkinRegistry.select(def, skin) and SkinRegistry.resolve(def).id == skin, "%s: skin %s selected" % [fighter, skin])
			armory.open(AshArmory.Tab.WEAPONS)
			armory.set_view(AshArmoryStage.View.HAND)
			var stage := armory.stage
			for id in WeaponRegistry.available_ids():
				armory.select(id)
				await _frames(3)
				var demo := stage.demo
				var held := stage.camera.global_transform
				var moved := 0.0
				var drift := 0.0
				var last := demo.move_index
				for i in 3000:
					await physics_frame
					moved = maxf(moved, stage.camera.global_position.distance_to(held.origin))
					drift = maxf(drift, demo.player.motor.position.distance_to(AshWeaponDemo.HOME))
					if demo.move_index != last:
						last = demo.move_index
						if last == 0:
							break
				_check(moved < 0.001, "%s %s: camera holds still over all moves (moved %.3f m)" % [skin, id, moved])
				_check(drift < 0.001, "%s %s: figure holds its place (moved %.3f m)" % [skin, id, drift])
			await _check_framing(armory, stage, skin)
			armory.close()
	DirAccess.remove_absolute(CharacterRegistry.config_path)
	CharacterRegistry.config_path = config

## Plays every move of every weapon through once and projects what is actually drawn: nothing may leave the stage.
## A skinned mesh keeps its bind-pose box, so the posed bones are projected as well. A weapon in CUT_REACH is held to
## the fighter alone (every bone, hands on the grip included), clear of the overlays, and to a minimum size.
func _check_framing(armory: AshArmory, stage: AshArmoryStage, skin: StringName) -> void:
	armory.set_view(AshArmoryStage.View.HAND)
	for id in WeaponRegistry.available_ids():
		armory.select(id)
		await _frames(3)
		var demo := stage.demo
		var cut := CUT_REACH.has(id)
		var full := Vector2(stage.viewport.size)
		var view := Rect2(Vector2.ZERO, full).grow(2.0)
		if cut:
			view = Rect2(0.0, AshArmoryStage.HAND_TOP_PX, full.x, full.y - AshArmoryStage.HAND_TOP_PX - AshArmoryStage.HAND_BOTTOM_PX)
		var standing := 0.0
		var skeleton := demo.player.get_node("Motor/Body").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		# Read where the pose layer's blend is applied: after the skeleton's modifiers.
		var bones := PackedVector3Array()
		var read := func() -> void:
			bones.clear()
			for bone in skeleton.get_bone_count():
				bones.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin)
		skeleton.skeleton_updated.connect(read)
		var worst: Dictionary = {}
		var seen: Dictionary = {}
		var last := demo.move_index
		var wrapped := false
		for i in 3000:
			# Start of the next tick: the last frame's final pose and camera.
			await physics_frame
			var title := String(demo.current_move()["title"])
			seen[title] = true
			if standing == 0.0 and not bones.is_empty() and demo.player.action_runner.current_action == null:
				var top := INF
				var bottom := -INF
				for bone in bones:
					var y := stage.camera.unproject_position(bone).y
					top = minf(top, y)
					bottom = maxf(bottom, y)
				standing = bottom - top
			var drawn := bones if cut else AshArmoryStage.motion_points(demo.player) + bones
			for point in drawn:
				var at := stage.camera.unproject_position(point)
				var outside := maxf(maxf(view.position.x - at.x, at.x - view.end.x), maxf(view.position.y - at.y, at.y - view.end.y))
				if outside > float(worst.get(title, 0.0)):
					worst[title] = outside
			if demo.move_index != last:
				last = demo.move_index
				wrapped = wrapped or last == 0
				if wrapped and seen.size() == demo.moves.size():
					break
		skeleton.skeleton_updated.disconnect(read)
		_check(not bones.is_empty(), "%s %s: posed bones were read" % [skin, id])
		_check(seen.size() == demo.moves.size(), "%s %s: every move was watched (%d of %d)" % [skin, id, seen.size(), demo.moves.size()])
		if cut:
			_check(worst.is_empty(), "%s %s: the fighter stays in frame (px outside per move: %s)" % [skin, id, worst])
			_check(standing >= full.y * MIN_FIGHTER_HEIGHT, "%s %s: the fighter is not dwarfed (%.0f px of %.0f)" % [skin, id, standing, full.y])
		else:
			_check(worst.is_empty(), "%s %s: swings stay in frame (px outside per move: %s)" % [skin, id, worst])
	armory.set_view(AshArmoryStage.View.HAND)

func _texts(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	for child in node.get_children():
		out += _texts(child)
	return out
