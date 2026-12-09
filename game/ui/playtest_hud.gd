extends CanvasLayer

static func controls_text() -> String:
	var t := InputSettings.get_binding_text
	return "%s/%s/%s/%s move   |   %s light   |   %s heavy (after a light or from neutral)\n%s dodge   |   %s during/after dodge = dash attack\n%s guard (tap right as the enemy flashes white = perfect guard)\nISSEN: %s as the enemy flashes white = True Issen   |   perfect guard then %s = Deflect Issen\nRED cue (!!) = unblockable: dodge or Issen it\n%s target lock   |   %s restart   |   Esc pause   |   F1/H hide this" % [t.call("move_up"), t.call("move_left"), t.call("move_down"), t.call("move_right"), t.call("attack"), t.call("heavy_attack"), t.call("dodge"), t.call("attack"), t.call("guard"), t.call("dodge"), t.call("attack"), t.call("target_lock"), t.call("restart")]

var hp_bar: ProgressBar
var hp_label: Label
var info_label: Label
var state_label: Label
var center_label: Label
var controls_panel: PanelContainer
var controls_label: Label
var death_label: Label
var _shown_revision := -1
var death_overlay: ColorRect
var _center_time := 0.0

func _ready() -> void:
	InputSettings.apply_saved()
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top := VBoxContainer.new()
	top.position = Vector2(16, 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(300, 22)
	hp_bar.show_percentage = false
	top.add_child(hp_bar)
	hp_label = Label.new()
	top.add_child(hp_label)
	info_label = Label.new()
	top.add_child(info_label)
	state_label = Label.new()
	top.add_child(state_label)

	center_label = Label.new()
	center_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	center_label.anchor_left = 0.0
	center_label.anchor_right = 1.0
	center_label.offset_top = 120
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.add_theme_font_size_override("font_size", 44)
	center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center_label)

	var hint := Label.new()
	hint.text = "F1: controls"
	hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -12
	hint.offset_top = 8
	hint.modulate = Color(1, 1, 1, 0.6)
	root.add_child(hint)

	var stamp := Label.new()
	stamp.text = "DEV PLAYTEST  |  Godot %s" % Engine.get_version_info().get("string", "")
	stamp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	stamp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stamp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stamp.offset_right = -12
	stamp.offset_bottom = -8
	stamp.modulate = Color(1, 1, 1, 0.6)
	root.add_child(stamp)

	controls_panel = PanelContainer.new()
	controls_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	controls_panel.offset_left = 12
	controls_panel.offset_bottom = -8
	controls_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_label = Label.new()
	controls_panel.add_child(controls_label)
	root.add_child(controls_panel)

	death_overlay = ColorRect.new()
	death_overlay.color = Color(0.3, 0, 0, 0.45)
	death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.visible = false
	root.add_child(death_overlay)
	var dl := Label.new()
	death_label = dl
	dl.set_anchors_preset(Control.PRESET_FULL_RECT)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dl.add_theme_font_size_override("font_size", 56)
	death_overlay.add_child(dl)

func refresh_controls() -> void:
	_shown_revision = InputSettings.revision
	controls_label.text = controls_text()
	death_label.text = "YOU DIED — %s to restart" % InputSettings.get_binding_text("restart")

func _process(delta: float) -> void:
	if _shown_revision != InputSettings.revision:
		refresh_controls()
	if _center_time > 0.0:
		_center_time -= delta
		if _center_time <= 0.0:
			center_label.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_F1 or event.keycode == KEY_H):
		controls_panel.visible = not controls_panel.visible

func flash(text: String, seconds: float = 1.8) -> void:
	center_label.text = text
	_center_time = seconds

func show_death() -> void:
	death_overlay.visible = true

func set_stats(s: Dictionary) -> void:
	var hp := float(s.get("hp", 0.0))
	var max_hp := maxf(float(s.get("max_hp", 1.0)), 1.0)
	hp_bar.max_value = max_hp
	hp_bar.value = clampf(hp, 0.0, max_hp)
	hp_label.text = "HP %d / %d" % [int(ceil(hp)), int(max_hp)]
	var t := float(s.get("time", 0.0))
	var wave_text := "Training" if s.get("training", false) else "Wave %d" % int(s.get("wave", 0))
	info_label.text = "%s   Enemies left: %d   Kills: %d   Time: %02d:%02d" % [wave_text, int(s.get("enemies_left", 0)), int(s.get("kills", 0)), int(t) / 60, int(t) % 60]
	state_label.text = "State: %s" % String(s.get("state", ""))
