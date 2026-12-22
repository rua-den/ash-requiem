class_name AshPreviewPanel
extends PanelContainer
## The framed preview stage with its OBJECT / IN HAND toggle and the name and keys of the move being performed.
## Shared by the Armory and the weapon-slot screen. The chosen view is remembered for the session only.

const RESET_KEY := KEY_R
const VIEW_KEY := KEY_V
const FADE_SECONDS := 0.16

static var last_view: int = AshArmoryStage.View.HAND

var stage: AshArmoryStage
var view_buttons: Array[Button] = []
var _toggle: HBoxContainer
var _view_cap: Label
var _move_box: PanelContainer
var _move_title: Label
var _move_keys: HBoxContainer
var _move_steps: Label
var _notice: Label
var _fade: ColorRect

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var frame := AshStatWidgets.card_style()
	frame.bg_color = Color(0.03, 0.024, 0.036, 1.0)
	frame.set_content_margin_all(0.0)
	add_theme_stylebox_override("panel", frame)
	stage = AshArmoryStage.new()
	stage.name = "Stage"
	stage.custom_minimum_size = Vector2(300, 220)
	stage.view = last_view
	stage.move_changed.connect(_show_move)
	add_child(stage)
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.024, 0.036, 1.0)
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toggle = HBoxContainer.new()
	_toggle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toggle.add_theme_constant_override("separation", 6)
	_toggle.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(_toggle)
	_toggle.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toggle.offset_top = 10.0
	_toggle.offset_bottom = 42.0
	for entry: Array in [[AshArmoryStage.View.HAND, "IN HAND", &"fighter"], [AshArmoryStage.View.OBJECT, "OBJECT", &"swords"]]:
		var button := Button.new()
		button.text = entry[1]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.set_meta("view", entry[0])
		AshStatWidgets.style_action_button(button, 13)
		AshStatWidgets.icon_button(button, entry[2], 16.0)
		button.pressed.connect(set_view.bind(entry[0]))
		_toggle.add_child(button)
		view_buttons.append(button)
	var key := AshStatWidgets.keycap(OS.get_keycode_string(VIEW_KEY), 11)
	_view_cap = key.get_child(0) as Label
	_toggle.add_child(key)
	_move_box = PanelContainer.new()
	_move_box.name = "Move"
	_move_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := AshStatWidgets.chip_style()
	plate.bg_color = Color(0.03, 0.022, 0.03, 0.86)
	plate.content_margin_left = 16.0
	plate.content_margin_right = 16.0
	plate.content_margin_top = 5.0
	plate.content_margin_bottom = 6.0
	_move_box.add_theme_stylebox_override("panel", plate)
	overlay.add_child(_move_box)
	_move_box.anchor_left = 0.5
	_move_box.anchor_right = 0.5
	_move_box.anchor_top = 1.0
	_move_box.anchor_bottom = 1.0
	_move_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_move_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_move_box.offset_bottom = -10.0
	_move_box.offset_top = -10.0
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	_move_box.add_child(row)
	_move_title = AshStatWidgets.label("", 18, AshUiTheme.INK, true)
	row.add_child(_move_title)
	_move_steps = AshStatWidgets.label("", 14, AshUiTheme.EMBER)
	_move_steps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_move_steps)
	_move_keys = HBoxContainer.new()
	_move_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_move_keys)
	_notice = AshStatWidgets.label("", 14, AshUiTheme.GOLD)
	_notice.name = "Notice"
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay.add_child(_notice)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_notice.offset_left = 16.0
	_notice.offset_right = -16.0
	_notice.offset_top = 50.0
	_notice.offset_bottom = 94.0
	_refresh_overlay()

func set_view(view: int) -> void:
	last_view = view
	stage.set_view(view)
	_refresh_overlay()
	fade_in()

func toggle_view() -> void:
	set_view(AshArmoryStage.View.OBJECT if stage.view == AshArmoryStage.View.HAND else AshArmoryStage.View.HAND)

## Call after the stage content changed: hides the toggle for characters and the move plate outside IN HAND.
func content_changed(weapons := true) -> void:
	_toggle.visible = weapons
	_refresh_overlay()

func set_notice(text: String) -> void:
	_notice.text = text

## Re-reads the remembered view (another screen may have switched it).
func sync_view() -> void:
	if stage.view != last_view:
		stage.set_view(last_view)
	_refresh_overlay()

## A short cross-fade over the stage; never blocks input.
func fade_in() -> void:
	if not is_inside_tree():
		return
	_fade.modulate.a = 0.85
	create_tween().tween_property(_fade, "modulate:a", 0.0, FADE_SECONDS)

## The key badge follows the device in use.
func _input(event: InputEvent) -> void:
	AshTutorialKeys.note_event(event)
	_refresh_view_cap()

func _refresh_view_cap() -> void:
	_view_cap.text = "X" if AshTutorialKeys.pad_mode() else OS.get_keycode_string(VIEW_KEY)

## V / pad X switches the view, R / pad Y resets the camera. True when the event was used.
func handle_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if not event.is_pressed() or event.is_echo():
		return false
	# A key or button the player bound to accept or to moving keeps that meaning.
	if InputSettings.is_accept(event) or InputSettings.nav_direction(event) != 0 \
			or event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		return false
	if (key != null and key.keycode == VIEW_KEY) or (pad != null and pad.button_index == JOY_BUTTON_X):
		if not _toggle.visible:
			return false
		toggle_view()
		return true
	if (key != null and key.keycode == RESET_KEY) or (pad != null and pad.button_index == JOY_BUTTON_Y):
		stage.reset_view()
		return true
	return false

func _refresh_overlay() -> void:
	_refresh_view_cap()
	for button in view_buttons:
		button.set_pressed_no_signal(int(button.get_meta("view")) == stage.view)
	_move_box.visible = stage.showing_hand() and _toggle.visible

func _show_move(move: Dictionary, step: int) -> void:
	if move.is_empty():
		return
	_move_title.text = String(move["title"]).to_upper()
	var count: int = (move["ids"] as Array).size()
	var dots := ""
	if count > 1 and not move["charge"]:
		for i in count:
			dots += "●" if i <= step else "○"
	elif move["charge"]:
		dots = "HOLD" if step == 0 else "RELEASE"
	_move_steps.text = dots
	_move_steps.visible = dots != ""
	for child in _move_keys.get_children():
		_move_keys.remove_child(child)
		child.queue_free()
	_move_keys.add_child(AshWeaponSheet.bindings(move["inputs"]))
