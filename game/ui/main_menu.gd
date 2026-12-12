extends Control
## Development menu presentation. Session routes and settings remain unchanged.

const BACKGROUND := preload("res://game/ui/art/ash_menu_background.webp")
const INK := Color("e8dfd4")
const MUTED := Color("b3a7a1")
const EMBER := Color("e08b68")
## The art has a small chibi figure baked in (art-space px of the 1600x900 image). The live hero replaces it; this box
## is darkened out so it never shows twice.
const ART_SIZE := Vector2(1600.0, 900.0)
const BAKED_FIGURE := Rect2(860.0, 420.0, 250.0, 320.0)

var play_button: Button
var buttons: Array[Button] = []
var controls_menu: ControlsMenu
var character_select: CharacterSelect
var armory: AshArmory
var skill_tree: AshSkillTreeScreen
## Pre-run Vow picker (skill tree flag on only): between fighter select and a non-Training run.
var vow_picker: VowPicker
var _pending_mode: int = PlaytestSession.Mode.PLAY
var _box: VBoxContainer
var _controls_button: Button
var _armory_button: Button
var _skill_button: Button
var tutorial_button: Button
## Small tag on the TUTORIAL button until the tutorial has been finished once.
var new_tag: Label
var _footer: Label
var hero: AshHeroPreview
var _art: TextureRect
var _figure_patch: TextureRect

func _ready() -> void:
	InputSettings.apply_saved()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Engine.time_scale = 1.0  # never inherit a slow-motion scale from the arena we just left
	_build_background()
	_build_menu()
	controls_menu = ControlsMenu.new()
	controls_menu.visible = false
	controls_menu.closed.connect(_on_controls_closed)
	add_child(controls_menu)
	character_select = CharacterSelect.new()
	character_select.confirmed.connect(_on_character_confirmed)
	character_select.closed.connect(_on_select_closed)
	add_child(character_select)
	armory = AshArmory.new()
	armory.closed.connect(_on_armory_closed)
	add_child(armory)
	if SkillTreeFlags.enabled:
		skill_tree = AshSkillTreeScreen.new()
		skill_tree.closed.connect(_on_skill_tree_closed)
		add_child(skill_tree)
		vow_picker = VowPicker.new()
		vow_picker.visible = false
		vow_picker.confirmed.connect(func(_ids: Array) -> void: _start(_pending_mode))
		vow_picker.closed.connect(func() -> void: character_select.open(_pending_mode))
		add_child(vow_picker)
	play_button.grab_focus.call_deferred()

func _build_background() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("101012")
	_fullscreen(backdrop)
	var art := TextureRect.new()
	art.texture = BACKGROUND
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fullscreen(art)
	_art = art
	_build_figure_patch()
	var wash := ColorRect.new()
	wash.color = Color(0.035, 0.025, 0.035, 0.19)
	_fullscreen(wash)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.56, 1.0])
	gradient.colors = PackedColorArray([Color(0.035, 0.037, 0.052, 0.96), Color(0.035, 0.037, 0.052, 0.87), Color(0.035, 0.037, 0.052, 0.29), Color(0.035, 0.037, 0.052, 0.0)])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.width = 512
	fade.height = 2
	fade.fill_from = Vector2(0.0, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var overlay := TextureRect.new()
	overlay.texture = fade
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_SCALE
	_fullscreen(overlay)
	hero = AshHeroPreview.new()
	add_child(hero)
	hero.anchor_left = 0.50
	hero.anchor_right = 0.94
	hero.anchor_top = 0.06
	hero.anchor_bottom = 1.0
	hero.offset_left = 0.0
	hero.offset_right = 0.0
	hero.offset_top = 0.0
	hero.offset_bottom = 0.0

## Soft dark patch over the baked chibi, tracking the art's cover-fit scale at any window size.
func _build_figure_patch() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gradient.colors = PackedColorArray([Color(0.03, 0.028, 0.04, 0.98), Color(0.03, 0.028, 0.04, 0.95), Color(0.03, 0.028, 0.04, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_figure_patch = TextureRect.new()
	_figure_patch.texture = tex
	_figure_patch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure_patch.stretch_mode = TextureRect.STRETCH_SCALE
	_figure_patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figure_patch)
	resized.connect(_place_figure_patch)
	_place_figure_patch()

func _place_figure_patch() -> void:
	if _figure_patch == null:
		return
	var scale := maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	var origin := (size - ART_SIZE * scale) * 0.5
	var pad := BAKED_FIGURE.grow(40.0)
	_figure_patch.position = origin + pad.position * scale
	_figure_patch.size = pad.size * scale

func _fullscreen(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_menu() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.anchor_left = 0.065
	column.anchor_right = 0.395
	column.anchor_top = 0.5
	column.anchor_bottom = 0.5
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.offset_top = -285.0
	column.offset_bottom = 285.0
	column.add_theme_constant_override("separation", 5)
	_box = column
	# Every full-screen overlay hides the menu column; the 3D hero must not keep rendering behind it.
	_box.visibility_changed.connect(func() -> void:
		if hero != null:
			hero.set_active(_box.visible))
	var serif: Font = AshUiTheme.serif()
	_label(column, "C O M B A T   L A B", 15, EMBER)
	var ash := _label(column, "ASH", 88, INK)
	ash.add_theme_font_override("font", serif)
	ash.add_theme_constant_override("outline_size", 2)
	ash.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.07, 0.8))
	var requiem := _label(column, "R E Q U I E M", 32, INK)
	requiem.add_theme_font_override("font", serif)
	var rule := ColorRect.new()
	rule.color = Color(0.66, 0.39, 0.29, 0.7)
	rule.custom_minimum_size = Vector2(260, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	_label(column, "T H E   A S H E S   R E M E M B E R", 12, MUTED)
	_spacer(column, 26)
	play_button = _add_button(column, "ENTER THE LAB", "Enter combat and face the arena.", _on_play)
	_add_button(column, "TRAINING", "Practice actions in the training mode.", _on_training)
	_add_button(column, "ENDLESS", "Endless waves with no end.", _on_endless)
	_armory_button = _add_button(column, "ARMORY", "Inspect weapons and fighters with their stats.", _on_armory)
	if SkillTreeFlags.enabled:
		_skill_button = _add_button(column, "SKILL TREE", "Spend Cinders on Pyre and Vigil nodes (Edge follows).", _on_skill_tree)
	tutorial_button = _add_button(column, "TUTORIAL", "A guided, hands-on lesson: every button, one step at a time.", _on_tutorial)
	_add_new_tag(tutorial_button)
	_controls_button = _add_button(column, "CONTROLS & SETTINGS", "Key bindings, window mode, camera shake and effects.", _on_controls)
	_add_button(column, "EXIT", "Close ASH REQUIEM.", _on_quit)
	_footer = Label.new()
	_footer.text = "DEVELOPMENT PLAYTEST   /   NOT FINAL CONTENT"
	if not GameSettings.tutorial_completed():
		_footer.text = "NEW HERE?  START WITH THE TUTORIAL   /   " + _footer.text
	_footer.add_theme_font_size_override("font_size", 12)
	_footer.add_theme_color_override("font_color", MUTED)
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_footer)
	_footer.anchor_left = 0.065
	_footer.anchor_top = 1.0
	_footer.anchor_bottom = 1.0
	_footer.offset_top = -40.0
	_footer.offset_bottom = -16.0
	_footer.offset_right = 530.0
	# Explicit focus graph keeps keyboard and built-in GUI navigation consistent.
	for i in range(buttons.size()):
		var button := buttons[i]
		var previous := buttons[(i - 1 + buttons.size()) % buttons.size()]
		var next := buttons[(i + 1) % buttons.size()]
		button.focus_neighbor_top = button.get_path_to(previous)
		button.focus_neighbor_bottom = button.get_path_to(next)
		button.focus_previous = button.get_path_to(previous)
		button.focus_next = button.get_path_to(next)

func _label(parent: Node, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _spacer(parent: Node, height: float) -> void:
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.custom_minimum_size = Vector2(0.0, height)
	parent.add_child(space)

func _button_style(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.border_width_left = width
	style.content_margin_left = 18.0
	style.content_margin_right = 12.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style

func _add_button(parent: Node, text: String, description: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = description
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 44)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", MUTED)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_stylebox_override("normal", _button_style(Color(0.08, 0.06, 0.07, 0.22), Color(0.45, 0.32, 0.29, 0.35), 1))
	b.add_theme_stylebox_override("hover", _button_style(Color(0.26, 0.13, 0.12, 0.75), EMBER, 3))
	b.add_theme_stylebox_override("pressed", _button_style(Color(0.36, 0.16, 0.12, 0.9), EMBER, 4))
	b.add_theme_stylebox_override("focus", _button_style(Color(0.25, 0.12, 0.11, 0.38), EMBER, 3))
	b.pressed.connect(callback)
	parent.add_child(b)
	buttons.append(b)
	return b

func _add_new_tag(button: Button) -> void:
	new_tag = Label.new()
	new_tag.text = "NEW"
	new_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	new_tag.add_theme_font_size_override("font_size", 13)
	new_tag.add_theme_color_override("font_color", Color("101012"))
	var plate := StyleBoxFlat.new()
	plate.bg_color = EMBER
	plate.content_margin_left = 7.0
	plate.content_margin_right = 7.0
	plate.content_margin_top = 1.0
	plate.content_margin_bottom = 1.0
	new_tag.add_theme_stylebox_override("normal", plate)
	new_tag.visible = not GameSettings.tutorial_completed()
	button.add_child(new_tag)
	new_tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	new_tag.offset_left = -64.0
	new_tag.offset_right = -14.0
	new_tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or controls_menu.visible or character_select.visible or armory.visible or (skill_tree != null and skill_tree.visible):
		return
	var vp := get_viewport()
	var focused := vp.gui_get_focus_owner() as Button
	if focused == null or not buttons.has(focused):
		play_button.grab_focus()
		return
	var idx := buttons.find(focused)
	var dir := InputSettings.nav_direction(event)
	if dir != 0:
		buttons[(idx + dir + buttons.size()) % buttons.size()].grab_focus()
	elif InputSettings.is_accept(event):
		focused.pressed.emit()
	else:
		return
	vp.set_input_as_handled()

func _on_play() -> void:
	PlaytestSession.endless = false
	open_character_select(PlaytestSession.Mode.PLAY)

func _on_training() -> void:
	PlaytestSession.endless = false
	open_character_select(PlaytestSession.Mode.TRAINING)

func _on_endless() -> void:
	PlaytestSession.endless = true
	open_character_select(PlaytestSession.Mode.PLAY)

## Fighter select for the chosen mode; confirming starts the session.
func open_character_select(mode: int) -> void:
	_pending_mode = mode
	_box.visible = false
	_footer.visible = false
	character_select.open(mode)

func _on_character_confirmed(_id: StringName) -> void:
	if vow_picker != null and _pending_mode == PlaytestSession.Mode.PLAY:
		character_select.visible = false
		vow_picker.open()
		return
	_start(_pending_mode)

func _on_select_closed() -> void:
	_box.visible = true
	_footer.visible = true
	(buttons[2] if PlaytestSession.endless else (play_button if _pending_mode == PlaytestSession.Mode.PLAY else buttons[1])).grab_focus()

func _start(mode: int) -> void:
	PlaytestSession.tutorial = false
	PlaytestSession.mode = mode
	get_tree().change_scene_to_file(PlaytestSession.ARENA_SCENE)

func _on_armory() -> void:
	_box.visible = false
	_footer.visible = false
	armory.open()

func _on_armory_closed() -> void:
	_box.visible = true
	_footer.visible = true
	_armory_button.grab_focus()

func _on_skill_tree() -> void:
	_box.visible = false
	_footer.visible = false
	skill_tree.open()

func _on_skill_tree_closed() -> void:
	_box.visible = true
	_footer.visible = true
	_skill_button.grab_focus()

## The guided tutorial runs in the training arena with the saved fighter; the arena starts the director.
func _on_tutorial() -> void:
	PlaytestSession.endless = false
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = true
	get_tree().change_scene_to_file(PlaytestSession.ARENA_SCENE)

func _on_controls() -> void:
	_box.visible = false
	_footer.visible = false
	controls_menu.open()

func _on_controls_closed() -> void:
	_box.visible = true
	_footer.visible = true
	_controls_button.grab_focus()

func _on_quit() -> void:
	get_tree().quit()
