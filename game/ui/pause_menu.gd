extends CanvasLayer

const MenuKit := preload("res://game/ui/menu_kit.gd")
## Heavy enough that the arena, the lock marker and the controls strip do not read through the buttons.
const PAUSE_DIM_ALPHA := 0.86
const BOX_WIDTH := 340.0
const MARK_SIZE := 18.0
const HINT_GAP := 12.0
const LOG_FONT_SIZE := 11
const LOG_ALPHA := 0.6

var _root: Control
var _resume: Button
var _controls_button: Button
var controls_menu: ControlsMenu
var _box: Control
var loadout_picker: LoadoutPicker
## The arena player; a saved loadout is applied to it at once when it is idle, otherwise on Resume.
var player: Node
var _pending_loadout := false
var _loadout_button: Button
var playtest_logger: PlaytestLogger
var _log_status: Label
var _buttons: Array[Button] = []
var enabled := true

func can_edit_loadout() -> bool:
	return PlaytestSession.is_training() and not PlaytestSession.tutorial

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
	kicker.text = AshUiTheme.spaced("combat lab")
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
		var tutorial := PlaytestSession.tutorial
		_btn(box, "Restart tutorial" if tutorial else "Restart training", _restart, &"book" if tutorial else &"dummy")
	if can_edit_loadout():
		_loadout_button = _btn(box, "Loadout", _on_loadout, &"swords")
	_controls_button = _btn(box, "Controls", _on_controls, &"gear")
	_btn(box, "Main Menu", _menu, &"back")
	_btn(box, "Quit", _quit, &"exit")
	var hint_gap := Control.new()
	hint_gap.custom_minimum_size = Vector2(0.0, HINT_GAP)
	hint_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hint_gap)
	var hints := HBoxContainer.new()
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints.add_theme_constant_override("separation", 14)
	box.add_child(hints)
	MenuKit.hint(hints, ["Esc"], "RESUME")
	MenuKit.hint(hints, [InputSettings.get_binding_text("move_up"), InputSettings.get_binding_text("move_down")], "MOVE")
	MenuKit.hint(hints, [InputSettings.get_binding_text("attack")], "SELECT")
	if PlaytestLogger.wants_repo_log():
		_log_status = Label.new()
		_log_status.add_theme_font_size_override("font_size", LOG_FONT_SIZE)
		_log_status.add_theme_color_override("font_color", AshUiTheme.MUTED)
		_log_status.modulate.a = LOG_ALPHA
		_log_status.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		_log_status.hide()
		box.add_child(_log_status)
	_box = center
	controls_menu = ControlsMenu.new()
	controls_menu.visible = false
	controls_menu.closed.connect(_on_controls_closed)
	_root.add_child(controls_menu)
	if can_edit_loadout():
		loadout_picker = LoadoutPicker.new()
		loadout_picker.visible = false
		loadout_picker.applied.connect(_on_loadout_applied)
		loadout_picker.closed.connect(_on_loadout_closed)
		_root.add_child(loadout_picker)

func _btn(parent: Node, text: String, cb: Callable, icon_kind: StringName) -> Button:
	var b := MenuKit.make_button(text.to_upper(), "", icon_kind)
	_buttons.append(b)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func is_open() -> bool:
	return _root.visible

func _input(event: InputEvent) -> void:
	# Gamepad Start toggles pause while alive; death results require an explicit Results action.
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		var host := get_parent()
		if enabled and not (host != null and host.get("dead") == true) and not (is_open() and (controls_menu.visible or (loadout_picker != null and loadout_picker.visible))):
			if is_open():
				resume()
			else:
				open()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	# A button press below can change the scene and pull this node out of the tree; keep the viewport.
	var vp := get_viewport()
	if is_open() and controls_menu.visible:
		return  # the controls screen handles its own input; game stays paused
	if is_open() and loadout_picker != null and loadout_picker.visible:
		return
	if event.keycode == KEY_ESCAPE and enabled:
		if is_open():
			resume()
		else:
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
	if _log_status != null:
		_log_status.hide()
		if playtest_logger != null and not playtest_logger.repo_log_error.is_empty():
			_log_status.text = "Log unavailable: " + playtest_logger.repo_log_error
			_log_status.show()
		elif playtest_logger != null and not playtest_logger.repo_log_path.is_empty():
			_log_status.text = "Recording: " + playtest_logger.repo_log_path
			_log_status.show()
	_root.visible = true
	get_tree().paused = true
	_resume.grab_focus()

func resume() -> void:
	_apply_pending_loadout()
	if player != null and is_instance_valid(player):
		var collector: Variant = player.get("collector")
		if collector is Node and (collector as Node).has_method("resync_from_devices"):
			(collector as Node).call("resync_from_devices")
	controls_menu.visible = false
	if loadout_picker != null:
		loadout_picker.visible = false
	_box.visible = true
	_root.visible = false
	get_tree().paused = false

func _restart() -> void:
	if not PlaytestSession.is_training():
		return
	_pending_loadout = false  # the reloaded arena reads the saved loadout itself
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()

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
