extends CanvasLayer

const MenuKit := preload("res://game/ui/menu_kit.gd")
const Hud := preload("res://game/ui/playtest_hud.gd")
const BuildLabel := preload("res://game/ui/build_label.gd")
const HELP_WIDTH := 1000.0
const HELP_FONT_SIZE := 20
## Heavy enough that the arena, the lock marker and the controls strip do not read through the buttons.
const PAUSE_DIM_ALPHA := 0.86
const BOX_WIDTH := 340.0
const MARK_SIZE := 18.0
const HINT_GAP := 12.0
const LOG_FONT_SIZE := 11
const NOTE_FONT_SIZE := 14
const LOG_ALPHA := 0.6

var _root: Control
var _resume: Button
var _controls_button: Button
var controls_menu: ControlsMenu
var _box: Control
var quick_help: CenterContainer
var quick_help_label: Label
var _story_help_rows: VBoxContainer
var _story_help_text := ""
var _quick_resume: Button
var loadout_picker: LoadoutPicker
## The arena player; a saved loadout is applied to it at once when it is idle, otherwise on Resume.
var player: Node
var _pending_loadout := false
var _loadout_button: Button
var playtest_logger: PlaytestLogger
var _log_status: Label
var corruption_note: Label
var _hints: HBoxContainer
var _pad_hints := false
var _buttons: Array[Button] = []
var enabled := true

func can_edit_loadout() -> bool:
	return PlaytestSession.is_training() and not PlaytestSession.tutorial and not AshR2TrainingSession.active_for(get_parent())

func _ready() -> void:
	InputSettings.apply_saved()
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.035, PAUSE_DIM_ALPHA)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(BOX_WIDTH, 0)
	box.add_theme_constant_override("separation", 4)
	center.add_child(box)
	var kicker_row := HBoxContainer.new()
	kicker_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kicker_row.add_theme_constant_override("separation", 8)
	box.add_child(kicker_row)
	kicker_row.add_child(AshIcon.make(&"flame", MARK_SIZE, AshUiTheme.EMBER))
	var kicker := Label.new()
	kicker.text = AshUiTheme.spaced(BuildLabel.pause_kicker())
	kicker.add_theme_font_size_override("font_size", 13)
	kicker.add_theme_color_override("font_color", AshUiTheme.EMBER)
	kicker_row.add_child(kicker)
	var title := Label.new()
	title.text = "P A U S E D"
	title.add_theme_font_override("font", AshUiTheme.serif())
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	title.add_theme_constant_override("outline_size", 2)
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.07, 0.8))
	box.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(0.66, 0.39, 0.29, 0.7)
	rule.custom_minimum_size = Vector2(220, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	box.add_child(gap)
	_resume = _btn(box, "Resume", resume, &"play")
	if PlaytestSession.is_training():
		_btn(box, Hud.restart_button_text(), _restart, &"book" if PlaytestSession.tutorial else &"dummy")
	if PlaytestSession.is_lab():
		_btn(box, "3-Wave Challenge", _start_challenge, &"sword")
	if can_edit_loadout():
		_loadout_button = _btn(box, "Loadout", _on_loadout, &"swords")
	_controls_button = _btn(box, "Controls", _on_controls, &"gear")
	_btn(box, "Main Menu", _menu, &"back")
	_btn(box, "Quit", _quit, &"exit")
	corruption_note = Label.new()
	corruption_note.custom_minimum_size.x = BOX_WIDTH
	corruption_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corruption_note.add_theme_font_size_override("font_size", NOTE_FONT_SIZE)
	corruption_note.add_theme_color_override("font_color", AshUiTheme.INK)
	corruption_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corruption_note.hide()
	box.add_child(corruption_note)
	var hint_gap := Control.new()
	hint_gap.custom_minimum_size = Vector2(0.0, HINT_GAP)
	hint_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hint_gap)
	_hints = HBoxContainer.new()
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints.add_theme_constant_override("separation", 14)
	box.add_child(_hints)
	_fill_hints()
	if PlaytestLogger.wants_repo_log():
		_log_status = Label.new()
		_log_status.add_theme_font_size_override("font_size", LOG_FONT_SIZE)
		_log_status.add_theme_color_override("font_color", AshUiTheme.MUTED)
		_log_status.modulate.a = LOG_ALPHA
		_log_status.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		_log_status.hide()
		box.add_child(_log_status)
	_box = center
	_build_quick_help()
	controls_menu = ControlsMenu.new()
	controls_menu.difficulty_locked = true
	controls_menu.visible = false
	controls_menu.closed.connect(_on_controls_closed)
	_root.add_child(controls_menu)
	if can_edit_loadout():
		loadout_picker = LoadoutPicker.new()
		loadout_picker.visible = false
		loadout_picker.applied.connect(_on_loadout_applied)
		loadout_picker.closed.connect(_on_loadout_closed)
		_root.add_child(loadout_picker)

## Campaign Corruption and what it does, under the buttons; "" hides it.
func set_corruption_note(text: String) -> void:
	corruption_note.text = text
	corruption_note.visible = not text.is_empty()

## Footer keys follow the device in use.
func _fill_hints() -> void:
	for child in _hints.get_children():
		_hints.remove_child(child)
		child.queue_free()
	_pad_hints = AshTutorialKeys.pad_mode()
	if _pad_hints:
		MenuKit.hint(_hints, ["B"], "RESUME")
		MenuKit.hint(_hints, ["D-Pad ↑↓"], "MOVE")
		MenuKit.hint(_hints, ["A"], "SELECT")
		return
	MenuKit.hint(_hints, ["Esc"], "RESUME")
	MenuKit.hint(_hints, [InputSettings.get_binding_text("move_up"), InputSettings.get_binding_text("move_down")], "MOVE")
	MenuKit.hint(_hints, [InputSettings.get_binding_text("attack")], "SELECT")

func _build_quick_help() -> void:
	quick_help = CenterContainer.new()
	quick_help.set_anchors_preset(Control.PRESET_FULL_RECT)
	quick_help.hide()
	_root.add_child(quick_help)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = HELP_WIDTH
	var style := AshUiTheme.panel_style()
	style.bg_color = Color(0.04, 0.035, 0.05, 0.98)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	panel.add_theme_stylebox_override("panel", style)
	quick_help.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "CONTROLS  ·  PAUSED"
	title.add_theme_font_override("font", AshUiTheme.serif())
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", AshUiTheme.EMBER)
	box.add_child(title)
	quick_help_label = Label.new()
	quick_help_label.add_theme_font_size_override("font_size", HELP_FONT_SIZE)
	quick_help_label.add_theme_color_override("font_color", AshUiTheme.INK)
	quick_help_label.add_theme_constant_override("line_spacing", 6)
	quick_help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quick_help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(quick_help_label)
	_story_help_rows = VBoxContainer.new()
	_story_help_rows.add_theme_constant_override("separation", 5)
	_story_help_rows.visible = false
	box.add_child(_story_help_rows)
	_quick_resume = MenuKit.make_button("RESUME", "", &"play")
	_quick_resume.pressed.connect(resume)
	box.add_child(_quick_resume)

## The existing binding-aware campaign guide remains the single source of truth. Only draw its
## concise action groups as rows with local icons; no new input path or duplicated mappings.
func _refresh_quick_help() -> void:
	var campaign := PlaytestSession.is_campaign()
	var words := Hud.controls_text()
	quick_help_label.visible = not campaign
	_story_help_rows.visible = campaign
	if not campaign:
		quick_help_label.text = words
		return
	if words == _story_help_text:
		return
	_story_help_text = words
	for child: Node in _story_help_rows.get_children():
		_story_help_rows.remove_child(child)
		child.queue_free()
	for line: String in words.split("\n"):
		var kind := &"book"
		if "Move" in line:
			kind = &"sword"
		elif "Issen" in line:
			kind = &"star"
		elif "Guard" in line:
			kind = &"shield"
		elif "Launch" in line:
			kind = &"combo"
		elif "Interact" in line:
			kind = &"target"
		elif CharacterRegistry.companion_text("Kagari") in line:
			kind = &"fighter"
		elif "Camera" in line:
			kind = &"focus"
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", AshUiTheme.style(Color(0.12, 0.08, 0.09, 0.52), AshUiTheme.PANEL_EDGE, 1, 1))
		_story_help_rows.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var icon := MenuKit.tile(kind, 28.0, AshUiTheme.EMBER)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var copy := Label.new()
		copy.text = line
		copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.add_theme_font_size_override("font_size", HELP_FONT_SIZE)
		copy.add_theme_color_override("font_color", AshUiTheme.INK)
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(copy)

## Do not cover any existing modal, or intercept Results during its deferred presentation.
func _can_open() -> bool:
	var host := get_parent()
	if not enabled or get_tree().paused or host == null:
		return false
	if host.get("finished") == true or (host.has_method("is_intro_open") and host.is_intro_open()):
		return false
	var tutorial: Variant = host.get("tutorial") if "tutorial" in host else null
	if tutorial is AshTutorialDirector and tutorial.overlay != null and tutorial.overlay.is_card_open:
		return false
	for child in host.get_children():
		if child is CanvasLayer and child.layer == AshLoadingScreen.LAYER and child.visible:
			return false
	return true

func _is_help_key(event: InputEventKey) -> bool:
	var code := event.physical_keycode if event.physical_keycode != 0 else event.keycode
	return code == InputSettings.QUICK_HELP_KEY or (code == KEY_H and Hud.help_keys_text() == "F1/H")

func _open_quick_help() -> void:
	var host := get_parent()
	if not _can_open() or host.get("dead") == true:
		return
	var hud: Node = host.get("hud") if "hud" in host else null
	if hud != null and hud.has_method("dismiss_controls_hint"):
		hud.dismiss_controls_hint()
	open()
	_box.hide()
	_refresh_quick_help()
	quick_help.show()
	_quick_resume.grab_focus()

func _btn(parent: Node, text: String, cb: Callable, icon_kind: StringName) -> Button:
	var b := MenuKit.make_button(text.to_upper(), "", icon_kind)
	_buttons.append(b)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func is_open() -> bool:
	return _root.visible

func _input(event: InputEvent) -> void:
	AshTutorialKeys.note_event(event)
	if AshTutorialKeys.pad_mode() != _pad_hints:
		_fill_hints()
		if quick_help.visible and PlaytestSession.is_campaign():
			_refresh_quick_help()
	if is_open() and (event is InputEventKey or event is InputEventJoypadButton) and not event.is_pressed():
		if is_instance_valid(player) and player.has_method("observe_pause_input"):
			player.call("observe_pause_input", event)
	# Gamepad Start toggles pause, also after a practice death (Restart lives here). A finished run refuses Pause.
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if enabled and not (is_open() and (controls_menu.visible or (loadout_picker != null and loadout_picker.visible))):
			if is_open():
				resume()
				get_viewport().set_input_as_handled()
			elif _can_open():
				open()
				get_viewport().set_input_as_handled()
		return
	# Pad B backs out of the pause menu (or quick help). Handled before the arena sees it, so it never dodges.
	if event is InputEventJoypadButton and is_open() and event.is_action_pressed("ui_cancel"):
		if not controls_menu.visible and not (loadout_picker != null and loadout_picker.visible):
			get_viewport().set_input_as_handled()
			resume()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	# A button press below can change the scene and pull this node out of the tree; keep the viewport.
	var vp := get_viewport()
	if is_open() and controls_menu.visible:
		return  # the controls screen handles its own input; game stays paused
	if is_open() and loadout_picker != null and loadout_picker.visible:
		return
	if quick_help.visible:
		if _is_help_key(event) or event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE or event.is_action_pressed("attack"):
			resume()
			vp.set_input_as_handled()
		return
	if _is_help_key(event):
		if not is_open() and _can_open() and get_parent().get("dead") != true:
			_open_quick_help()
			vp.set_input_as_handled()
		return
	if (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE) and enabled:
		if is_open():
			resume()
			vp.set_input_as_handled()
		elif _can_open():
			open()
			vp.set_input_as_handled()
	elif is_open():
		var f := vp.gui_get_focus_owner() as Button
		var dir := InputSettings.nav_direction(event)
		if dir != 0 and f != null and not event.is_action_pressed("ui_up") and not event.is_action_pressed("ui_down"):
			_buttons[(maxi(_buttons.find(f), 0) + dir + _buttons.size()) % _buttons.size()].grab_focus()
			vp.set_input_as_handled()
		elif event.is_action_pressed("attack") and f != null:
			f.pressed.emit()
			vp.set_input_as_handled()

func _on_controls() -> void:
	_box.visible = false
	controls_menu.open()

func _on_controls_closed() -> void:
	_fill_hints() # Move or Light Attack may have been rebound
	_box.visible = true
	_controls_button.grab_focus()

func _on_loadout() -> void:
	if not can_edit_loadout() or loadout_picker == null:
		return
	_box.visible = false
	loadout_picker.open()

func _on_loadout_closed() -> void:
	_box.visible = true
	if _loadout_button != null:
		_loadout_button.grab_focus()

func _on_loadout_applied(_ids: Array) -> void:
	if not can_edit_loadout() or loadout_picker == null:
		return
	_pending_loadout = true
	if player != null and player.has_method("is_neutral") and player.is_neutral():
		_apply_pending_loadout()

func _apply_pending_loadout() -> void:
	if not can_edit_loadout() or not _pending_loadout:
		return
	_pending_loadout = false
	if player != null and is_instance_valid(player) and player.has_method("set_loadout"):
		player.set_loadout(WeaponRegistry.load_loadout())

func open() -> void:
	if is_open() or not _can_open():
		return
	if _log_status != null:
		_log_status.hide()
		if playtest_logger != null and not playtest_logger.repo_log_error.is_empty():
			_log_status.text = "Log unavailable: " + playtest_logger.repo_log_error
			_log_status.show()
		elif playtest_logger != null and not playtest_logger.repo_log_path.is_empty():
			_log_status.text = "Recording: " + playtest_logger.repo_log_path
			_log_status.show()
	if is_instance_valid(player) and player.has_method("begin_pause_input"):
		player.call("begin_pause_input")
	_fill_hints()
	_root.visible = true
	get_tree().paused = true
	_resume.grab_focus()

func resume() -> void:
	_apply_pending_loadout()
	if not is_open():
		return
	var was_quick_help := quick_help.visible
	if is_instance_valid(player) and player.has_method("resync_after_pause"):
		player.call("resync_after_pause", was_quick_help)
	quick_help.hide()
	controls_menu.visible = false
	if loadout_picker != null:
		loadout_picker.visible = false
	_box.visible = true
	_root.visible = false
	get_tree().paused = false

func _restart() -> void:
	if not PlaytestSession.is_training():
		return
	if AshR2TrainingSession.active_for(get_parent()):
		get_parent().call("restart")  # only a genuine arena reload may retain the RAM selection
		return
	_pending_loadout = false  # the reloaded arena reads the saved loadout itself
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()

## Leave practice without settling anything, then reuse the scored fighter/loadout/Vow setup.
func _start_challenge() -> void:
	if not PlaytestSession.is_lab():
		return
	PlaytestSession.challenge_setup_pending = true
	_menu()

func _abandon_run() -> void:
	var host := get_parent()
	if host != null and host.has_method("abandon_run"):
		host.call("abandon_run")

func _quit() -> void:
	_abandon_run()
	get_tree().quit()

func _menu() -> void:
	_abandon_run()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(PlaytestSession.MENU_SCENE)
