extends Control
## Main menu presentation and isolated session routing.

const MenuKit := preload("res://game/ui/menu_kit.gd")
const MenuDialog := preload("res://game/ui/menu_dialog.gd")
const FeedbackPage := preload("res://game/ui/feedback_page.gd")
const BuildLabel := preload("res://game/ui/build_label.gd")
const RematchList := preload("res://game/campaign/rematch/rematch_list.gd")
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
## With BOSS REMATCH there are ten rows; each gives up a little so the column still fits.
const TIGHT_ROW_HEIGHT := 40.0
const TIGHT_SEPARATION := 2
const DESCRIPTION_FONT_SIZE := 14
const DESCRIPTION_META := &"menu_description"
const FEEDBACK_SIZE := Vector2(230.0, 32.0)
const INVITE_WIDTH := 620.0

var play_button: Button
## Secondary, session-only Training entry alongside ENTER LAB (not a legacy saved-loadout route).
var training_button: Button
var training_picker: AshR2TrainingPicker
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
## Only once a campaign boss is beaten; null before that.
var rematch_button: Button
## Built on first use.
var rematch_list: RematchList
var _part_i_complete := false
var _part_i_heading: Label
## The scored three-wave run; ENTER LAB above it is the unscored practice.
var challenge_button: Button
var tutorial_button: Button
## Small tag on the TUTORIAL button until the tutorial has been finished once.
var new_tag: Label
## Key-cap hints on the left and the version tag on the right; hidden together with the column.
var _footer: Control
## FEEDBACK & LOGS sits in the footer so the column keeps its height; the ring is the column plus this button.
var feedback_button: Button
var _title_ring: Array[Button] = []
## Built on first use.
var feedback_page: FeedbackPage
## Offered once, on the first Campaign start of a player who has not done the tutorial.
var tutorial_invite: MenuDialog
## Chapter chooser behind CAMPAIGN once the Garden is available. Built on first use, so the title screen is
## untouched until then; its buttons are not part of `buttons`.
var chapter_box: VBoxContainer
var chapter_line: Label
var veyr_continue_button: Button
var veyr_replay_button: Button
var _veyr_new_game_plus_offered: bool = false
## Fighter select is open to choose who plays New Game+.
var _picking_campaign_fighter := false
var garden_continue_button: Button
var garden_replay_button: Button
## Shown only when the Garden save cannot be read.
var veyr_set_aside_button: Button
var garden_set_aside_button: Button
var chapter_back_button: Button
## The campaign's two weapon slots, reached from the chooser. Built on first use.
var weapons_button: Button
var arsenal_screen: AshStoryArsenalScreen
## Chapter III's buttons: built only when it is offered, so the two-chapter chooser stays as it was.
var morthis_continue_button: Button
var morthis_replay_button: Button
var morthis_set_aside_button: Button
var veyr_status: Label
var garden_status: Label
var morthis_status: Label
const GateStatus := preload("res://game/campaign/throne/ui/gate_status.gd")
var _locked_throne_hint: Label
var _late_rows: Dictionary[StringName, Dictionary] = {}
var bragor_status: Label
var bragor_continue_button: Button
var bragor_replay_button: Button
var bragor_set_aside_button: Button
var _chapter_scroll: ScrollContainer
var _chapter_ring: Array[Button] = []
var _accept_latched := false
var _run_loadout_confirmed := false
var _confirmed_loadout_ids: Array = []

func _ready() -> void:
	AshR2TrainingSession.clear()
	InputSettings.apply_saved()
	if PlaytestSession.is_campaign():
		CampaignBook.reset()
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
	var back_to_bosses := BossRematch.reopen_list and rematch_button != null
	BossRematch.reopen_list = false
	if PlaytestSession.consume_challenge_setup():
		_on_play()
	elif back_to_bosses:
		_on_rematch.call_deferred()
	else:
		_title_choice().grab_focus.call_deferred()
		_announce_kagari()

## Told once, here for a save that was past map VIII before she could be earned (or quit on the way out of it).
func _announce_kagari() -> void:
	var notice := AshKagariNotice.open_on(self)
	if notice != null:
		notice.dismissed.connect(func() -> void: _title_choice().grab_focus())

func _title_choice() -> Button:
	if _part_i_complete:
		return campaign_button
	return tutorial_button if not GameSettings.tutorial_completed() else play_button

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

## The left-hand column shared by the title and the chapter chooser.
func _new_column() -> VBoxContainer:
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
	return column

func _build_menu() -> void:
	var column := _new_column()
	# A little more width for readable mode descriptions, without taking over the illustration.
	column.anchor_right = 0.445
	_box = column
	var unlocked := AshLateChapters.unlocked_entries()
	_part_i_complete = CampaignBook.new_game_plus_available()
	var serif: Font = AshUiTheme.serif()
	var kicker := HBoxContainer.new()
	kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kicker.add_theme_constant_override("separation", 8)
	column.add_child(kicker)
	kicker.add_child(AshIcon.make(&"flame", MARK_SIZE, EMBER))
	_part_i_heading = _label(kicker, "PART I COMPLETE" if _part_i_complete else "PART I  ·  CAMPAIGN", 16, EMBER)
	var ash := _label(column, "ASH", 74, INK)
	ash.add_theme_font_override("font", serif)
	ash.add_theme_constant_override("outline_size", 2)
	ash.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.07, 0.8))
	var requiem := _label(column, "R E Q U I E M", 30, INK)
	requiem.add_theme_font_override("font", serif)
	var rule := ColorRect.new()
	rule.color = Color(0.66, 0.39, 0.29, 0.7)
	rule.custom_minimum_size = Vector2(260, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	_label(column, "THE ASHES REMEMBER", 14, MUTED)
	_spacer(column, 8)
	tutorial_button = _add_button(column, "TUTORIAL", "A guided, hands-on lesson: every button, one step at a time.", _on_tutorial, &"book")
	_add_new_tag(tutorial_button)
	var practice := HBoxContainer.new()
	practice.add_theme_constant_override("separation", 6)
	column.add_child(practice)
	play_button = _add_button(practice, "ENTER LAB", "Practice against the full enemy roster. No rewards.", _on_lab, &"sword")
	play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Keep normal title rows and their vertical navigation stable; the prototype is a distinct adjacent entry.
	training_button = Button.new()
	training_button.text = "SKILL TRAINING · PROTOTYPE"
	AshUiTheme.style_button(training_button, 13)
	training_button.pressed.connect(_on_training)
	var training_description := "Skill experiments. No rewards; choices last for this Training session only."
	training_button.set_meta(DESCRIPTION_META, training_description)
	training_button.focus_entered.connect(_describe.bind(training_description))
	training_button.mouse_entered.connect(_describe.bind(training_description))
	training_button.mouse_exited.connect(_describe_focused)
	practice.add_child(training_button)
	challenge_button = _add_button(column, "3-WAVE CHALLENGE", "Scored three-wave run. Pays rewards.", _on_play, &"waves")
	var story := "Kane's story. Chapter I: Veyr, or Chapter II: the Garden." if CampaignBook.garden_available() \
		else "Chapter I: Veyr. Play as Kane, cross the ruins and confront Varkhan."
	if CampaignBook.morthis_available():
		story = "Kane's story. Veyr, the Garden, or Chapter III: Morthis."
	if not unlocked.is_empty():
		story = "Kane's story. The road now reaches " + unlocked.back().place + "."
	if _part_i_complete:
		story = "Part I complete. Choose a chapter or start New Game+ in Veyr."
	campaign_button = _add_button(column, "CAMPAIGN", story, _on_campaign, &"book")
	if not BossRematch.beaten().is_empty():
		rematch_button = _add_button(column, "BOSS REMATCH", "Fight a beaten campaign boss again. Nothing is saved or paid.",
			_on_rematch, &"combo")
	_endless_button = _add_button(column, "ENDLESS", "Endless waves with no end.", _on_endless, &"infinity")
	_armory_button = _add_button(column, "ARMORY", "Inspect weapons and fighters with their stats.", _on_armory, &"swords")
	_skill_button = _add_button(column, "SKILL TREE", "Spend earned Cinders on Edge, Vigil and Pyre.", _on_skill_tree, &"tree")
	_controls_button = _add_button(column, "CONTROLS & SETTINGS", "Key bindings, window, shake, effects and credits.", _on_controls, &"gear")
	_add_button(column, "EXIT", "Close ASH REQUIEM.", _on_quit, &"exit")
	description_line = _label(column, " ", DESCRIPTION_FONT_SIZE, MUTED)
	description_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_line.custom_minimum_size.y = 36.0 # reserve two lines; focus changes never move the menu
	if rematch_button != null:
		column.add_theme_constant_override("separation", TIGHT_SEPARATION)
		for button in buttons:
			button.custom_minimum_size.y = TIGHT_ROW_HEIGHT
	_build_footer()
	_title_ring = buttons.duplicate()
	_title_ring.append(feedback_button)
	_link_ring(_title_ring)
	play_button.focus_neighbor_right = play_button.get_path_to(training_button)
	training_button.focus_neighbor_left = training_button.get_path_to(play_button)
	training_button.focus_neighbor_right = training_button.get_path_to(training_button)
	training_button.focus_neighbor_top = training_button.get_path_to(tutorial_button)
	training_button.focus_neighbor_bottom = training_button.get_path_to(challenge_button)
	training_button.focus_previous = training_button.get_path_to(play_button)
	training_button.focus_next = training_button.get_path_to(challenge_button)

## Explicit focus graph keeps keyboard and built-in GUI navigation consistent.
func _link_ring(ring: Array[Button]) -> void:
	for i in range(ring.size()):
		var button := ring[i]
		var previous := ring[(i - 1 + ring.size()) % ring.size()]
		var next := ring[(i + 1) % ring.size()]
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
	if focused != null and (_title_ring.has(focused) or focused == training_button):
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
	footer.offset_bottom = -10.0
	_footer = footer
	MenuKit.hint(footer, [InputSettings.get_binding_text("move_up"), InputSettings.get_binding_text("move_down")], "MOVE")
	MenuKit.hint(footer, [InputSettings.get_binding_text("attack"), "Enter"], "SELECT")
	var spring := Control.new()
	spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spring)
	_add_feedback_button(footer)
	var version := _label(footer, "v%s  ·  %s" % [str(ProjectSettings.get_setting("application/config/version", "")), BuildLabel.title_tag()], 14, MUTED)
	version.modulate.a = 1.0
	version.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _add_feedback_button(footer: Control) -> void:
	var description := "Where the logs are, and what to check before you send them."
	feedback_button = MenuKit.make_button("FEEDBACK & LOGS", "", &"scroll", DESCRIPTION_FONT_SIZE)
	feedback_button.custom_minimum_size = FEEDBACK_SIZE
	feedback_button.set_meta(DESCRIPTION_META, description)
	feedback_button.pressed.connect(_on_feedback)
	feedback_button.focus_entered.connect(_describe.bind(description))
	feedback_button.mouse_entered.connect(_describe.bind(description))
	feedback_button.mouse_exited.connect(_describe_focused)
	footer.add_child(feedback_button)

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
	new_tag.visible = not GameSettings.tutorial_completed() and not _part_i_complete
	button.add_child(new_tag)
	new_tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	new_tag.offset_left = -92.0
	new_tag.offset_right = -42.0
	new_tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _unhandled_input(event: InputEvent) -> void:
	if (arsenal_screen != null and arsenal_screen.visible) or (training_picker != null and training_picker.visible):
		return
	if _chapters_open() and event.is_action_pressed("ui_cancel"):
		_close_chapters()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or controls_menu.visible or character_select.visible or loadout_picker.visible or armory.visible or (skill_tree != null and skill_tree.visible) or (vow_picker != null and vow_picker.visible):
		return
	if not event.pressed:
		_accept_latched = false
		return
	if event.echo or _accept_latched:
		return
	var vp := get_viewport()
	var focused := vp.gui_get_focus_owner() as Button
	if not _chapters_open():
		if focused == play_button and event.is_action_pressed("move_right"):
			training_button.grab_focus()
			vp.set_input_as_handled()
			return
		if focused == training_button:
			var direction := InputSettings.nav_direction(event)
			if event.is_action_pressed("move_left"):
				play_button.grab_focus()
			elif direction != 0:
				(tutorial_button if direction < 0 else challenge_button).grab_focus()
			else:
				return
			vp.set_input_as_handled()
			return
	var list := _chapter_ring if _chapters_open() else _title_ring
	if focused == null or not list.has(focused):
		if _chapters_open():
			_default_chapter_button().grab_focus()
		else:
			_title_choice().grab_focus()
		return
	var idx := list.find(focused)
	var dir := InputSettings.nav_direction(event)
	if dir != 0:
		list[(idx + dir + list.size()) % list.size()].grab_focus()
	elif InputSettings.is_accept(event):
		_accept_latched = true
		focused.pressed.emit()
	else:
		return
	vp.set_input_as_handled()

## Pre-GUI accept path for the main menu. It is intentionally scoped to this screen;
## overlays own their own input and are never intercepted here.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or (arsenal_screen != null and arsenal_screen.visible) or (training_picker != null and training_picker.visible):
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
	var list := _chapter_ring if _chapters_open() else _title_ring
	if focused == null or (not list.has(focused) and not (focused == training_button and not _chapters_open())) or focused.disabled:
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

func _on_training() -> void:
	if training_picker == null:
		training_picker = AshR2TrainingPicker.new()
		training_picker.closed.connect(_on_training_closed)
		training_picker.confirmed.connect(_on_training_confirmed)
		add_child(training_picker)
	_box.visible = false
	_footer.visible = false
	training_picker.open()

func _on_training_closed() -> void:
	_accept_latched = false
	_box.visible = true
	_footer.visible = true
	training_button.grab_focus()

## begin() already validated and staged the session; never use the normal save-writing confirm path.
func _on_training_confirmed() -> void:
	VowRun.set_picked([])
	_run_loadout_confirmed = false
	_confirmed_loadout_ids.clear()
	AshLoadingScreen.enter_arena(get_tree())

func _on_campaign() -> void:
	# An unreadable Veyr save opens the chooser too: it holds the way to set the file aside.
	if VeyrChapter.unreadable() or CampaignBook.garden_available() or CampaignBook.morthis_available() or not AshLateChapters.unlocked_entries().is_empty() or GateStatus.reached_last_region():
		_open_chapters()
	elif _offers_tutorial():
		_open_tutorial_invite()
	else:
		_resume_veyr(campaign_button)

## A first Campaign start: no Veyr save yet, the tutorial not finished and the offer not answered before.
func _offers_tutorial() -> bool:
	return not GameSettings.tutorial_completed() and not GameSettings.tutorial_offered() \
		and VeyrChapter.Run.new(VeyrChapter.save_path).load_save() == ERR_FILE_NOT_FOUND

func _open_tutorial_invite() -> void:
	if tutorial_invite == null:
		tutorial_invite = MenuDialog.new("first time here", "Learn the blade first?", INVITE_WIDTH)
		tutorial_invite.add_line("The tutorial teaches every button, one step at a time. You can leave it from the pause menu, and it stays on the title screen.")
		tutorial_invite.add_choice("PLAY THE TUTORIAL", &"book", _answer_invite.bind(true))
		tutorial_invite.add_choice("SKIP, START THE CAMPAIGN", &"play", _answer_invite.bind(false))
		tutorial_invite.add_choice("BACK", &"back", _close_invite)
		tutorial_invite.cancelled.connect(_close_invite)
		add_child(tutorial_invite)
	tutorial_invite.open()

func _answer_invite(tutorial: bool) -> void:
	if not tutorial_invite.visible:
		return
	tutorial_invite.visible = false
	GameSettings.set_tutorial_offered(true)
	if tutorial:
		_on_tutorial()
		return
	campaign_button.grab_focus()
	_resume_veyr(campaign_button)

func _close_invite() -> void:
	tutorial_invite.visible = false
	campaign_button.grab_focus()

func _on_rematch() -> void:
	if rematch_list == null:
		rematch_list = RematchList.new()
		rematch_list.cancelled.connect(_close_rematch)
		add_child(rematch_list)
	rematch_list.open()

func _close_rematch() -> void:
	rematch_list.visible = false
	rematch_button.grab_focus()

func _on_feedback() -> void:
	if feedback_page == null:
		feedback_page = FeedbackPage.new()
		feedback_page.cancelled.connect(_close_feedback)
		add_child(feedback_page)
	feedback_page.open()

func _close_feedback() -> void:
	feedback_page.visible = false
	feedback_button.grab_focus()

## Campaign is Kane's story, not a saved Lab fighter/loadout selection.
func _prepare_campaign() -> void:
	VowRun.set_picked([])
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false

## `source` reads "retry" when the Veyr save cannot be read or written.
func _resume_veyr(source: Button) -> void:
	_prepare_campaign()
	if not VeyrChapter.resume():
		source.text = "SAVE ERROR  /  RETRY"
		return
	_start_chapter(VeyrChapter.ID)

func _start_chapter(id: StringName) -> void:
	CampaignBook.chapter = id
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.start(get_tree())

# ------------------------------------------------------------------ chapter chooser

func _chapters_open() -> bool:
	return chapter_box != null and chapter_box.visible

## Reads both saves and writes nothing.
func _open_chapters() -> void:
	if chapter_box == null:
		_build_chapters()
	_box.visible = false
	feedback_button.visible = false
	chapter_box.visible = true
	_refresh_chapters()
	_default_chapter_button().grab_focus()
	_reveal_chapter_focus.call_deferred()

## During first layout a focused row can still be at the origin. Use the live
## focus after sorting so early navigation never snaps back to the default.
func _reveal_chapter_focus() -> void:
	if not _chapters_open() or _chapter_scroll == null:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and _chapter_scroll.is_ancestor_of(focused):
		_chapter_scroll.ensure_control_visible(focused)

func _chapter_visible(button: Button) -> bool:
	if not button.is_visible_in_tree() or button.size.y <= 0.0:
		return false
	if _chapter_scroll == null or not _chapter_scroll.is_ancestor_of(button):
		return true
	return _chapter_scroll.get_global_rect().grow(0.5).encloses(button.get_global_rect())

func _activate_chapter(button: Button, callback: Callable) -> void:
	if not _chapter_visible(button):
		_reveal_chapter_focus()
		return
	callback.call()

func _close_chapters() -> void:
	chapter_box.visible = false
	_box.visible = true
	feedback_button.visible = true
	campaign_button.grab_focus()

func _build_chapters() -> void:
	var unlocked := AshLateChapters.unlocked_entries()
	var blocked_throne := ""
	var throne := AshLateChapters.by_id(ThroneChapter.ID)
	if not unlocked.has(throne):
		blocked_throne = GateStatus.explanation()
	var four := not unlocked.is_empty() or not blocked_throne.is_empty()
	var three := CampaignBook.morthis_available()
	var gap := 4.0 if three else 14.0
	var column := _new_column()
	column.anchor_right = 0.445
	chapter_box = column
	var kicker := HBoxContainer.new()
	kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kicker.add_theme_constant_override("separation", 8)
	column.add_child(kicker)
	kicker.add_child(AshIcon.make(&"flame", MARK_SIZE, EMBER))
	_label(kicker, "C A M P A I G N", 15, EMBER)
	_label(column, "Choose a chapter", 34, INK).add_theme_font_override("font", AshUiTheme.serif())
	_spacer(column, gap)
	# Completed territories remain replayable without making the fourth row fall off the screen.
	var frame := column
	if four:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		_chapter_scroll = scroll
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.add_child(scroll)
		column = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", COLUMN_SEPARATION)
		scroll.add_child(column)
		column.sort_children.connect(_reveal_chapter_focus, CONNECT_DEFERRED)
		scroll.resized.connect(_reveal_chapter_focus, CONNECT_DEFERRED)
	_label(column, "I  ·  VEYR", 18, EMBER)
	veyr_status = _status_label(column)
	var row := _chapter_row(column, three or four)
	veyr_continue_button = _chapter_button(row, "CONTINUE", &"play", func() -> void: _resume_veyr(veyr_continue_button))
	veyr_replay_button = _chapter_button(row, "REPLAY", &"flame", _on_veyr_replay)
	veyr_set_aside_button = _chapter_button(column, "SET THE SAVE ASIDE", &"scroll", _on_veyr_set_aside)
	_spacer(column, gap)
	_label(column, "II  ·  THE GARDEN", 18, EMBER)
	garden_status = _status_label(column)
	row = _chapter_row(column, three or four)
	garden_continue_button = _chapter_button(row, "CONTINUE", &"play", _on_garden_continue)
	garden_replay_button = _chapter_button(row, "REPLAY", &"flame", _on_garden_replay)
	garden_set_aside_button = _chapter_button(column, "SET THE SAVE ASIDE", &"scroll", _on_garden_set_aside)
	if three:
		_spacer(column, gap)
		_label(column, "III  ·  MORTHIS", 18, EMBER)
		morthis_status = _status_label(column)
		row = _chapter_row(column, three)
		morthis_continue_button = _chapter_button(row, "CONTINUE", &"play", _on_morthis_continue)
		morthis_replay_button = _chapter_button(row, "REPLAY", &"flame", _on_morthis_replay)
		morthis_set_aside_button = _chapter_button(column, "SET THE SAVE ASIDE", &"scroll", _on_morthis_set_aside)
	for region: AshLateChapters.Entry in unlocked:
		_spacer(column, gap)
		_label(column, region.heading, 18, EMBER)
		var status := _status_label(column)
		row = _chapter_row(column, true)
		var resume := _chapter_button(row, "CONTINUE", &"play", _open_region.bind(region, false))
		var replay := _chapter_button(row, "REPLAY", &"flame", _open_region.bind(region, true))
		var aside := _chapter_button(column, "SET THE SAVE ASIDE", &"scroll", _set_aside_region.bind(region))
		_late_rows[region.id] = {"entry": region, "status": status, "resume": resume, "replay": replay, "aside": aside}
		if region.id == BragorChapter.ID:
			bragor_status = status
			bragor_continue_button = resume
			bragor_replay_button = replay
			bragor_set_aside_button = aside
	if not blocked_throne.is_empty():
		_spacer(column, gap)
		_label(column, "FINALE  ·  THE EIGHT GROOVES", 18, EMBER)
		_locked_throne_hint = _label(column, blocked_throne, 16, INK)
		_locked_throne_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_locked_throne_hint.clip_text = false
		_locked_throne_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column = frame
	_spacer(column, gap)
	var foot := _chapter_row(column, true)
	weapons_button = _chapter_button(foot, "WEAPONS", &"swords", _on_story_weapons)
	chapter_back_button = _chapter_button(foot, "BACK", &"back", _close_chapters)
	chapter_line = _label(column, " ", DESCRIPTION_FONT_SIZE, MUTED)
	chapter_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chapter_line.custom_minimum_size.y = 48.0 # two full 14px lines; focus does not resize the scroll viewport

## Three chapters do not fit one under the other: each then has its two buttons side by side.
func _chapter_row(column: VBoxContainer, side_by_side: bool) -> Container:
	if not side_by_side:
		return column
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	return row

func _status_label(parent: Node) -> Label:
	var status := _label(parent, " ", 14, MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return status

func _chapter_button(parent: Node, text: String, icon_kind: StringName, callback: Callable) -> Button:
	var b := MenuKit.make_button(text, "", icon_kind)
	b.add_theme_color_override("font_disabled_color", MUTED)
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	b.pressed.connect(_activate_chapter.bind(b, callback))
	b.focus_entered.connect(_reveal_chapter_focus, CONNECT_DEFERRED)
	var describe := func() -> void: chapter_line.text = b.get_meta(DESCRIPTION_META, " ")
	b.focus_entered.connect(describe)
	b.mouse_entered.connect(describe)
	b.mouse_exited.connect(_describe_chapter_focused)
	if parent is HBoxContainer:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	return b

func _describe_chapter_focused() -> void:
	if not is_inside_tree():
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused != null and _chapter_ring.has(focused):
		chapter_line.text = focused.get_meta(DESCRIPTION_META)

func _offer(button: Button, text: String, description: String, enabled: bool = true) -> void:
	button.text = text
	button.set_meta(DESCRIPTION_META, description)
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	button.modulate.a = 1.0 if enabled else 0.45

func _set_status(status: Label, text: String, bad: bool = false) -> void:
	status.text = text
	status.add_theme_color_override("font_color", AshUiTheme.CRIMSON if bad else MUTED)

func _refresh_chapters() -> void:
	var veyr := VeyrChapter.Run.new(VeyrChapter.save_path)
	var veyr_done := veyr.load_save() == OK and veyr.outro_seen
	_veyr_new_game_plus_offered = CampaignBook.new_game_plus_available()
	_set_status(veyr_status, "Complete" if veyr_done else "In progress")
	_offer(veyr_continue_button, "CONTINUE", "Resume Veyr from its last checkpoint.", not veyr_done)
	if _veyr_new_game_plus_offered:
		var description := "Restart Veyr with earned rewards and unlock Kane's archived outfits."
		if veyr.has_entitlement(VeyrChapter.Run.NEW_GAME_PLUS):
			description = "Restart Veyr with earned rewards and your chosen Kane outfit."
		_offer(veyr_replay_button, "NEW GAME+", description)
	else:
		_offer(veyr_replay_button, "REPLAY", "Restart Veyr and keep its earned rewards.")
	var veyr_unreadable := VeyrChapter.unreadable()
	if veyr_unreadable:
		_set_status(veyr_status, "Save error: %s" % error_string(veyr.save_error), true)
		_offer(veyr_continue_button, "CONTINUE", "The Veyr save could not be read. Continue reads it again.")
		_offer(veyr_replay_button, "REPLAY", "Set the unreadable save aside first.", false)
	_offer(veyr_set_aside_button, "SET THE SAVE ASIDE",
		"Renames the unreadable Veyr save, keeping it. Later chapters open again once Veyr is finished.")
	veyr_set_aside_button.visible = veyr_unreadable
	var garden := GardenChapter.peek()
	var unreadable := garden.save_error not in [OK, ERR_FILE_NOT_FOUND]
	var done := not unreadable and garden.chapter_complete and not garden.rebirth_pending
	var state := "In progress"
	var resume := "Resume the Garden from its last checkpoint."
	if unreadable:
		state = "Save error: %s" % error_string(garden.save_error)
		resume = "The Garden save could not be read. Continue reads it again."
	elif garden.save_error == ERR_FILE_NOT_FOUND:
		state = "Not started"
		resume = "Enter the Garden."
	elif done:
		state = "Complete"
		resume = "Chapter complete. Replay plays it again."
	elif garden.rebirth_pending:
		state = "Kagari's rebirth is waiting"
		resume = "See what happens to Kagari."
	_set_status(garden_status, state, unreadable)
	_offer(garden_continue_button, "CONTINUE", resume, not done)
	# Replay would drop a waiting rebirth for good (start_new clears it unwatched).
	var waiting := not unreadable and garden.rebirth_pending
	_offer(garden_replay_button, "REPLAY", "Continue first: Kagari's rebirth has not been seen." if waiting
		else "Start the Garden again. Its rewards are kept; Veyr is not touched.", not waiting)
	_offer(garden_set_aside_button, "SET THE SAVE ASIDE", "Renames the unreadable Garden save, keeping it, so a new run can start.")
	garden_set_aside_button.visible = unreadable
	if veyr_unreadable and not CampaignBook.garden_available():
		_offer(garden_continue_button, "CONTINUE", "Finish Veyr first.", false)
		_offer(garden_replay_button, "REPLAY", "Finish Veyr first.", false)
	if morthis_status != null:
		_refresh_morthis()
	for late: Dictionary in _late_rows.values():
		_refresh_region(late)
	_offer(weapons_button, "WEAPONS", "Choose the two weapons taken into a chapter and see their Mastery.")
	_offer(chapter_back_button, "BACK", "Return to the title menu.")
	_chapter_ring.clear()
	for button: Button in [veyr_continue_button, veyr_replay_button, veyr_set_aside_button, garden_continue_button,
			garden_replay_button, garden_set_aside_button,
			morthis_continue_button, morthis_replay_button, morthis_set_aside_button]:
		if button != null and button.visible and not button.disabled:
			_chapter_ring.append(button)
	for late: Dictionary in _late_rows.values():
		for button: Button in [late.resume, late.replay, late.aside]:
			if button.visible and not button.disabled:
				_chapter_ring.append(button)
	_chapter_ring.append(weapons_button)
	_chapter_ring.append(chapter_back_button)
	_link_ring(_chapter_ring)
	_describe_chapter_focused()

func _on_story_weapons() -> void:
	if arsenal_screen == null:
		arsenal_screen = AshStoryArsenalScreen.new()
		arsenal_screen.closed.connect(func() -> void: weapons_button.grab_focus())
		add_child(arsenal_screen)
	arsenal_screen.open()

## The Garden's rows, for chapter III.
func _refresh_morthis() -> void:
	var morthis := MorthisChapter.peek()
	var unreadable := morthis.save_error not in [OK, ERR_FILE_NOT_FOUND]
	var done := not unreadable and morthis.chapter_complete and not morthis.ending_pending
	var waiting := not unreadable and morthis.ending_pending
	var state := "In progress"
	var resume := "Resume Morthis from its last checkpoint."
	if unreadable:
		state = "Save error: %s" % error_string(morthis.save_error)
		resume = "The Morthis save could not be read. Continue reads it again."
	elif morthis.save_error == ERR_FILE_NOT_FOUND:
		state = "Not started"
		resume = "Go down to the city of the dead."
	elif done:
		state = "Complete"
		resume = "Chapter complete. Replay plays it again."
	elif waiting:
		state = "The ending is waiting"
		resume = "See how Morthis ends."
	_set_status(morthis_status, state, unreadable)
	_offer(morthis_continue_button, "CONTINUE", resume, not done)
	# Replay would drop a waiting ending for good.
	_offer(morthis_replay_button, "REPLAY", "Continue first: the ending has not been seen." if waiting
		else "Start Morthis again. Its rewards are kept; the other chapters are not touched.", not waiting)
	_offer(morthis_set_aside_button, "SET THE SAVE ASIDE", "Renames the unreadable Morthis save, keeping it, so a new run can start.")
	morthis_set_aside_button.visible = unreadable

## The next thing to play: an unfinished Veyr, else the Garden, else Morthis.
func _default_chapter_button() -> Button:
	var last: Dictionary = _late_rows.get(ThroneChapter.ID, {})
	if not last.is_empty() and not last.resume.disabled:
		return last.resume
	for button: Button in [veyr_continue_button, garden_continue_button, morthis_continue_button]:
		if button != null and not button.disabled:
			return button
	var last_replay: Button
	for late: Dictionary in _late_rows.values():
		if not late.resume.disabled:
			return late.resume
		if not late.replay.disabled:
			last_replay = late.replay
	if last_replay != null:
		return last_replay
	return garden_replay_button if morthis_replay_button == null or morthis_replay_button.disabled else morthis_replay_button

func _on_veyr_set_aside() -> void:
	if not VeyrChapter.set_aside_unreadable_save():
		_set_status(veyr_status, "The save could not be renamed", true)
		return
	_refresh_chapters()
	veyr_continue_button.grab_focus()

func _on_veyr_replay() -> void:
	_prepare_campaign()
	if _veyr_new_game_plus_offered:
		# Nothing is written until the fighter is confirmed.
		_picking_campaign_fighter = true
		chapter_box.visible = false
		_footer.visible = false
		character_select.open(PlaytestSession.Mode.PLAY, "NEW GAME+  ·  CHOOSE YOUR FIGHTER")
		return
	if not CampaignBook.replay_saved_veyr():
		veyr_replay_button.text = "SAVE ERROR  /  RETRY"
		return
	_start_chapter(VeyrChapter.ID)

func _start_new_game_plus(fighter: StringName) -> void:
	if not CampaignBook.start_new_game_plus() or not CharacterRegistry.set_campaign_fighter(fighter):
		character_select.visible = false
		_show_chapters_again()
		veyr_replay_button.text = "SAVE ERROR  /  RETRY"
		return
	character_select.visible = false
	_picking_campaign_fighter = false
	_start_chapter(VeyrChapter.ID)

func _show_chapters_again() -> void:
	_picking_campaign_fighter = false
	chapter_box.visible = true
	_footer.visible = true
	_refresh_chapters()
	veyr_replay_button.grab_focus()

func _on_garden_continue() -> void:
	_prepare_campaign()
	_enter_garden(GardenChapter.resume())

func _on_garden_replay() -> void:
	_prepare_campaign()
	GardenChapter.reset()
	_enter_garden(GardenChapter.replay())

## Any load or write error stays on the chooser; the same button tries again.
func _enter_garden(error: Error) -> void:
	if error == OK:
		_start_chapter(GardenChapter.ID)
		return
	_refresh_chapters()
	_set_status(garden_status, "Save error: %s  /  choose again to retry" % error_string(error), true)

func _on_garden_set_aside() -> void:
	if not GardenChapter.set_aside_unreadable_save():
		_set_status(garden_status, "The save could not be renamed", true)
		return
	_refresh_chapters()
	garden_continue_button.grab_focus()

func _on_morthis_continue() -> void:
	_prepare_campaign()
	_enter_morthis(MorthisChapter.resume())

func _on_morthis_replay() -> void:
	_prepare_campaign()
	MorthisChapter.reset()
	_enter_morthis(MorthisChapter.replay())

func _enter_morthis(error: Error) -> void:
	if error == OK:
		_start_chapter(MorthisChapter.ID)
		return
	_refresh_chapters()
	_set_status(morthis_status, "Save error: %s  /  choose again to retry" % error_string(error), true)

func _on_morthis_set_aside() -> void:
	if not MorthisChapter.set_aside_unreadable_save():
		_set_status(morthis_status, "The save could not be renamed", true)
		return
	_refresh_chapters()
	morthis_continue_button.grab_focus()

## Like the earlier chapters, an unreadable save is never overwritten by Continue.
func _refresh_region(card: Dictionary) -> void:
	var entry: AshLateChapters.Entry = card.entry
	var foundry: Variant = entry.peek()
	var bad: bool = foundry.save_error not in [OK, ERR_FILE_NOT_FOUND]
	var done: bool = not bad and foundry.chapter_complete and not foundry.ending_pending
	var waiting: bool = not bad and foundry.ending_pending
	var state := "In progress"
	if bad:
		state = "Save error: %s" % error_string(foundry.save_error)
	elif foundry.save_error == ERR_FILE_NOT_FOUND:
		state = "Not started"
	elif waiting:
		state = "The ending is waiting"
	elif done:
		state = "Complete"
	_set_status(card.status, state, bad)
	_offer(card.resume, "CONTINUE", "See the ending." if waiting else "Enter %s from the last checkpoint." % entry.place, not done)
	_offer(card.replay, "REPLAY", "Continue first to see the ending." if waiting else "Start %s again. Earned seals are kept." % entry.place, not waiting and not bad)
	_offer(card.aside, "SET THE SAVE ASIDE", "Keep the unreadable file under a new name and start fresh.")
	if entry.id == ThroneChapter.ID and not bad:
		if done:
			_set_status(card.status, "Part I complete · the Cradle is open", false)
			_offer(card.replay, "REPLAY THE DUEL", "Play this chapter again. The withdrawal and the opened Cradle stay on record.")
		elif waiting:
			_set_status(card.status, "The withdrawal has begun", false)
			_offer(card.resume, "CONTINUE", "See the evacuation, the Cradle and the quiet steps.")
		elif foundry.rooms == 3:
			_set_status(card.status, "The crown is yours · your order is still awaited", false)
			_offer(card.resume, "CONTINUE", "Return to the waiting soldier. Only you can give the order.")
			_offer(card.replay, "REPLAY", "Finish this choice before starting another duel.", false)
	card.aside.visible = bad

func _open_region(entry: AshLateChapters.Entry, restart: bool) -> void:
	var card: Dictionary = _late_rows[entry.id]
	_prepare_campaign()
	var error := entry.enter(restart)
	if error == OK:
		_start_chapter(entry.id)
	else:
		_refresh_chapters()
		_set_status(card.status, "Save error: %s  /  choose again to retry" % error_string(error), true)

func _set_aside_region(entry: AshLateChapters.Entry) -> void:
	var card: Dictionary = _late_rows[entry.id]
	if not entry.adapter.call("set_aside_unreadable_save"):
		_set_status(card.status, "The save could not be renamed", true)
		return
	_refresh_chapters()
	card.resume.grab_focus()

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
	if _picking_campaign_fighter:
		_start_new_game_plus(id)
		return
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
	if _picking_campaign_fighter:
		_show_chapters_again()
		return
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
