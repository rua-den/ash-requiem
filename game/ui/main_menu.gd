extends Control
## Main menu presentation and isolated session routing.

const MenuKit := preload("res://game/ui/menu_kit.gd")
const BACKGROUND := preload("res://game/ui/art/ash_menu_background.webp")
const INK := Color("e8dfd4")
const MUTED := Color("b3a7a1")
const EMBER := Color("e08b68")
const COLUMN_SEPARATION := 3
const FOOTER_FADE := 0.7
const MARK_SIZE := 18.0
## Centred a little above the middle so the nine rows and the description line end above the footer hints.
const COLUMN_TOP := -297.0
const COLUMN_BOTTOM := 273.0
const DESCRIPTION_FONT_SIZE := 12
const DESCRIPTION_META := &"menu_description"

var play_button: Button
var buttons: Array[Button] = []
## One quiet line under the buttons: what the focused or hovered one does, for every input device.
var description_line: Label
var controls_menu: ControlsMenu
var character_select: CharacterSelect
var loadout_picker: LoadoutPicker
var armory: AshArmory
var skill_tree: AshSkillTreeScreen
## Optional pre-run Vow picker for normal combat.
var vow_picker: VowPicker
var _pending_mode: int = PlaytestSession.Mode.PLAY
var _pending_character_id: StringName = &""
var _box: VBoxContainer
var _controls_button: Button
var _armory_button: Button
var _skill_button: Button
var _endless_button: Button
var campaign_button: Button
## The scored three-wave run; ENTER LAB above it is the unscored practice.
var challenge_button: Button
var tutorial_button: Button
## Small tag on the TUTORIAL button until the tutorial has been finished once.
var new_tag: Label
## Key-cap hints on the left and the version tag on the right; hidden together with the column.
var _footer: Control
var _accept_latched := false
var _run_loadout_confirmed := false
var _confirmed_loadout_ids: Array = []

func _ready() -> void:
	InputSettings.apply_saved()
	if PlaytestSession.is_campaign():
		VeyrChapter.reset_opening()
		PlaytestSession.mode = PlaytestSession.Mode.PLAY
	SkinRegistry.preload_unlocked_async() # big models stream in while the menu builds, never on a click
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
	loadout_picker = LoadoutPicker.new()
	loadout_picker.visible = false
	loadout_picker.applied.connect(_on_run_loadout_applied)
	loadout_picker.vows_requested.connect(_on_vows_requested)
	loadout_picker.closed.connect(_on_run_loadout_closed)
	add_child(loadout_picker)
	armory = AshArmory.new()
	armory.closed.connect(_on_armory_closed)
	add_child(armory)
	_prepare_skill_tree()
	if PlaytestSession.consume_challenge_setup():
		_on_play()
	else:
		(tutorial_button if not GameSettings.tutorial_completed() else play_button).grab_focus.call_deferred()

func _prepare_skill_tree() -> void:
	if skill_tree != null:
		return
	skill_tree = AshSkillTreeScreen.new()
	skill_tree.closed.connect(_on_skill_tree_closed)
	add_child(skill_tree)
	vow_picker = VowPicker.new()
	vow_picker.visible = false
	vow_picker.confirmed.connect(_on_vows_confirmed)
	vow_picker.closed.connect(_on_vows_closed)
	add_child(vow_picker)

func _build_background() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("101012")
	_fullscreen(backdrop)
	var art := TextureRect.new()
	art.texture = BACKGROUND
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fullscreen(art)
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
	column.offset_top = COLUMN_TOP
	column.offset_bottom = COLUMN_BOTTOM
	column.add_theme_constant_override("separation", COLUMN_SEPARATION)
	_box = column
	var serif: Font = AshUiTheme.serif()
	var kicker := HBoxContainer.new()
	kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kicker.add_theme_constant_override("separation", 8)
	column.add_child(kicker)
	kicker.add_child(AshIcon.make(&"flame", MARK_SIZE, EMBER))
	_label(kicker, "C O M B A T   L A B", 15, EMBER)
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
	_spacer(column, 8)
	tutorial_button = _add_button(column, "TUTORIAL", "A guided, hands-on lesson: every button, one step at a time.", _on_tutorial, &"book")
	_add_new_tag(tutorial_button)
	play_button = _add_button(column, "ENTER LAB", "Practice against the full enemy roster. No rewards.", _on_lab, &"sword")
	challenge_button = _add_button(column, "3-WAVE CHALLENGE", "Scored three-wave run. Pays rewards.", _on_play, &"waves")
	campaign_button = _add_button(column, "CAMPAIGN", "Chapter I: Veyr. Play as Kane, cross the ruins and confront Varkhan.", _on_campaign, &"book")
	_endless_button = _add_button(column, "ENDLESS", "Endless waves with no end.", _on_endless, &"infinity")
	_armory_button = _add_button(column, "ARMORY", "Inspect weapons and fighters with their stats.", _on_armory, &"swords")
	_skill_button = _add_button(column, "SKILL TREE", "Spend earned Cinders on Edge, Vigil and Pyre.", _on_skill_tree, &"tree")
	_controls_button = _add_button(column, "CONTROLS & SETTINGS", "Key bindings, window mode, camera shake and effects.", _on_controls, &"gear")
	_add_button(column, "EXIT", "Close ASH REQUIEM.", _on_quit, &"exit")
	description_line = _label(column, " ", DESCRIPTION_FONT_SIZE, MUTED)
	description_line.clip_text = true # a long text must never widen the column
	_build_footer()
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

func _add_button(parent: Node, text: String, description: String, callback: Callable, icon_kind: StringName) -> Button:
	var b := MenuKit.make_button(text, "", icon_kind) # no tooltip: the description line shows it
	b.pressed.connect(callback)
	b.focus_entered.connect(_describe.bind(description))
	b.mouse_entered.connect(_describe.bind(description))
	b.mouse_exited.connect(_describe_focused)
	b.set_meta(DESCRIPTION_META, description)
	parent.add_child(b)
	buttons.append(b)
	return b

func _describe(description: String) -> void:
	description_line.text = description

## The mouse left a button: the line goes back to the one that holds the focus.
func _describe_focused() -> void:
	if not is_inside_tree():
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused != null and buttons.has(focused):
		_describe(focused.get_meta(DESCRIPTION_META))

## Key-cap hints bottom left, a quiet version tag bottom right.
func _build_footer() -> void:
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 16)
	add_child(footer)
	footer.anchor_left = 0.065
	footer.anchor_right = 0.95
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_top = -42.0
	footer.offset_bottom = -16.0
	_footer = footer
	MenuKit.hint(footer, [InputSettings.get_binding_text("move_up"), InputSettings.get_binding_text("move_down")], "MOVE")
	MenuKit.hint(footer, [InputSettings.get_binding_text("attack"), "Enter"], "SELECT")
	var spring := Control.new()
	spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spring)
	var version := _label(footer, "v%s  DEV" % str(ProjectSettings.get_setting("application/config/version", "")), 12, MUTED)
	version.modulate.a = FOOTER_FADE
	version.size_flags_vertical = Control.SIZE_SHRINK_CENTER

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
	new_tag.offset_left = -92.0
	new_tag.offset_right = -42.0
	new_tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or controls_menu.visible or character_select.visible or loadout_picker.visible or armory.visible or (skill_tree != null and skill_tree.visible) or (vow_picker != null and vow_picker.visible):
		return
	if not event.pressed:
		_accept_latched = false
		return
	if event.echo or _accept_latched:
		return
	var vp := get_viewport()
	var focused := vp.gui_get_focus_owner() as Button
	if focused == null or not buttons.has(focused):
		(tutorial_button if not GameSettings.tutorial_completed() else play_button).grab_focus()
		return
	var idx := buttons.find(focused)
	var dir := InputSettings.nav_direction(event)
	if dir != 0:
		buttons[(idx + dir + buttons.size()) % buttons.size()].grab_focus()
	elif InputSettings.is_accept(event):
		_accept_latched = true
		focused.pressed.emit()
	else:
		return
	vp.set_input_as_handled()

## Pre-GUI accept path for the main menu. It is intentionally scoped to this screen;
## overlays own their own input and are never intercepted here.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed:
		_accept_latched = false
		return
	if key.echo or _accept_latched or controls_menu.visible or character_select.visible or loadout_picker.visible or armory.visible or (skill_tree != null and skill_tree.visible) or (vow_picker != null and vow_picker.visible):
		return
	var accept := key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or InputSettings.is_accept(key)
	if not accept:
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused == null or not buttons.has(focused) or focused.disabled:
		return
	_accept_latched = true
	get_viewport().set_input_as_handled()
	focused.pressed.emit()

## Normal scored setup, reached from 3-WAVE CHALLENGE or the Lab pause handoff. Enter Lab itself stays non-scoring.
func _on_play() -> void:
	PlaytestSession.endless = false
	open_character_select(PlaytestSession.Mode.PLAY)

func _on_lab() -> void:
	PlaytestSession.endless = false
	open_character_select(PlaytestSession.Mode.LAB)

func _on_campaign() -> void:
	# Campaign is Kane's story, not a saved Lab fighter/loadout selection.
	VowRun.set_picked([])
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	if not VeyrChapter.resume():
		campaign_button.text = "SAVE ERROR  /  RETRY"
		return
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	if VeyrChapter.run.opening_complete:
		AshLoadingScreen.enter_arena(get_tree())
	else:
		get_tree().change_scene_to_file(PlaytestSession.CAMPAIGN_INTRO_SCENE)

func _on_endless() -> void:
	PlaytestSession.endless = true
	open_character_select(PlaytestSession.Mode.PLAY)

## Fighter select for the chosen mode; confirming starts the session.
func open_character_select(mode: int) -> void:
	_pending_mode = mode
	_box.visible = false
	_footer.visible = false
	character_select.open(mode)

func _on_character_confirmed(id: StringName) -> void:
	_pending_character_id = id
	VowRun.set_picked([])
	_run_loadout_confirmed = false
	_confirmed_loadout_ids.clear()
	character_select.visible = false
	loadout_picker.call("open_for_run")

func _on_run_loadout_applied(ids: Array) -> void:
	# The picker saves first; this boundary still rejects stale/invalid ids before any scene change.
	if not _valid_run_loadout(ids):
		loadout_picker.visible = true
		return
	VowRun.set_picked([])  # Direct start never inherits an optional Vow draft.
	loadout_picker.visible = false
	_run_loadout_confirmed = true
	_confirmed_loadout_ids = ids.duplicate()
	_start(_pending_mode)

func _on_vows_requested() -> void:
	var draft_ids := _nonempty_loadout_ids(loadout_picker.ids)
	if vow_picker == null or _pending_mode != PlaytestSession.Mode.PLAY or not _valid_draft_loadout(draft_ids):
		return
	loadout_picker.visible = false
	_run_loadout_confirmed = true
	_confirmed_loadout_ids = draft_ids
	vow_picker.open()

func _on_vows_confirmed(_ids: Array) -> void:
	if not _valid_draft_loadout(_confirmed_loadout_ids):
		_on_vows_closed()
		return
	if not WeaponRegistry.save_loadout(_confirmed_loadout_ids):
		_on_vows_closed()
		return
	_start(_pending_mode)

func _on_vows_closed() -> void:
	if loadout_picker == null:
		return
	VowRun.set_picked([])
	_run_loadout_confirmed = false
	_confirmed_loadout_ids.clear()
	vow_picker.visible = false
	loadout_picker.visible = true
	loadout_picker.get("_confirm").grab_focus()

func _valid_draft_loadout(ids: Array) -> bool:
	if _pending_character_id == &"" or CharacterRegistry.selected() != _pending_character_id or not CharacterRegistry.is_unlocked(_pending_character_id):
		return false
	return WeaponRegistry.is_valid_loadout_ids(ids)

func _nonempty_loadout_ids(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		if StringName(id) != &"":
			out.append(StringName(id))
	return out

func _on_run_loadout_closed() -> void:
	loadout_picker.visible = false
	_run_loadout_confirmed = false
	_confirmed_loadout_ids.clear()
	character_select.open(_pending_mode)

func _valid_run_loadout(ids: Array) -> bool:
	if _pending_character_id == &"" or CharacterRegistry.selected() != _pending_character_id or not CharacterRegistry.is_unlocked(_pending_character_id):
		return false
	if not WeaponRegistry.is_valid_loadout_ids(ids):
		return false
	var loadout := WeaponRegistry.load_loadout()
	var saved_ids: Array = []
	for def in loadout.slots:
		if def != null:
			saved_ids.append(String(def.id))
	var expected: Array = []
	for raw_id in ids:
		expected.append(String(raw_id))
	return saved_ids == expected

func _on_select_closed() -> void:
	_box.visible = true
	_footer.visible = true
	var return_button := play_button
	if PlaytestSession.endless:
		return_button = _endless_button
	elif _pending_mode == PlaytestSession.Mode.PLAY:
		return_button = challenge_button
	return_button.grab_focus()

func _start(mode: int) -> void:
	if not _run_loadout_confirmed:
		return
	if not _valid_run_loadout(_confirmed_loadout_ids):
		_run_loadout_confirmed = false
		_confirmed_loadout_ids.clear()
		character_select.open(_pending_mode)
		return
	_run_loadout_confirmed = false
	_confirmed_loadout_ids.clear()
	PlaytestSession.tutorial = false
	PlaytestSession.mode = mode
	AshLoadingScreen.enter_arena(get_tree())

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
	AshLoadingScreen.enter_arena(get_tree())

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
