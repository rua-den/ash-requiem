class_name AshKagariNotice
extends CanvasLayer
## The one-time message after map VIII: Kagari is playable. Modal over Results or the title screen.
## One button, already focused; keyboard, pad and mouse all reach it. Closing it records that the player was told.

signal dismissed

const LAYER := 60
## Held attack buttons from the fight or the ending must not dismiss it unread.
const GRACE_MSEC := 700
const WIDTH := 640.0
const TITLE := "Kagari joins you"
const BODY_TEXT := "Kagari is now playable. Choose her in Training, the Combat Lab and the arenas.\n\nTo play the campaign as her, finish the Finale and start New Game+ from Campaign."

var button: Button
var _shown_msec := 0
var _was_paused := false
var _done := false

## The notice on `host` when the player has earned her and has not been told yet; otherwise null.
static func open_on(host: Node) -> AshKagariNotice:
	if not CharacterRegistry.kagari_unannounced():
		return null
	var notice := AshKagariNotice.new()
	host.add_child(notice)
	return notice

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_shown_msec = Time.get_ticks_msec()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.035, 0.9)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	dim.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = WIDTH
	var style := AshUiTheme.panel_style()
	style.bg_color = Color(0.05, 0.035, 0.05, 0.98)
	style.set_content_margin_all(30.0)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var kicker := HBoxContainer.new()
	kicker.alignment = BoxContainer.ALIGNMENT_CENTER
	kicker.add_theme_constant_override("separation", 8)
	box.add_child(kicker)
	kicker.add_child(AshIcon.make(&"fighter", 22.0, AshUiTheme.EMBER))
	kicker.add_child(_label(AshUiTheme.spaced("new fighter"), 14, AshUiTheme.EMBER))
	var title := _label(TITLE, 42, AshUiTheme.GOLD)
	title.add_theme_font_override("font", AshUiTheme.serif())
	box.add_child(title)
	var body := _label(BODY_TEXT, 19, AshUiTheme.INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	button = preload("res://game/ui/menu_kit.gd").make_button("CONTINUE", "", &"play")
	button.pressed.connect(dismiss)
	box.add_child(button)
	button.grab_focus.call_deferred()

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

## A scene change can free the notice unread: the tree must not stay paused, and she is announced next time.
func _exit_tree() -> void:
	if not _done:
		get_tree().paused = _was_paused

func armed() -> bool:
	return Time.get_ticks_msec() - _shown_msec >= GRACE_MSEC

## Keys and pad input stop here, so nothing behind the notice moves or confirms. Mouse clicks reach the button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if not armed():
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion or not event.is_pressed() or event.is_echo() or not armed():
		return
	var enter := event is InputEventKey and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]
	if enter or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or InputSettings.is_accept(event):
		dismiss()

func dismiss() -> void:
	if _done or not armed():
		return
	_done = true
	CharacterRegistry.mark_kagari_announced()
	get_tree().paused = _was_paused
	hide()
	dismissed.emit()
	queue_free()
