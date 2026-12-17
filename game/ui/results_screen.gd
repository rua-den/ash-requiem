class_name AshResultsScreen
extends CanvasLayer
## End-of-run overlay (VICTORY or DEFEAT). Built in code with the shared ink/ember theme.

signal restart_requested
signal menu_requested
signal retry_requested

var restart_button: Button
var menu_button: Button
## Semantic alias for the secondary defeat action; the same button is reused for victory.
var retry_button: Button
var title_label: Label
var rows: Dictionary = {}
## Skill tree income block (Cinders, Mastery per Style). Hidden, and never filled, while SkillTreeFlags is off.
var economy_box: VBoxContainer
## Local records line: BEST value (Lab: rank + clear time, Endless: wave + kills) and the NEW BEST tag.
## Hidden when the run carries no `record` (Training, old summaries) or the board holds nothing yet.
var best_row: HBoxContainer
var best_label: Label
var new_best_label: Label
## Live figure of the selected fighter beside the panel (standing on victory, dimmed on defeat).
var hero: AshHeroPreview
## Accept/click on the results screen is ignored this long after it appears (no accidental restart).
const INPUT_GRACE_SECONDS := 0.6
var _shown_msec := 0
var _panel: PanelContainer
var _stats_box: VBoxContainer
var _defeat := false
var _defeat_reason_label: Label
var _defeat_tip_label: Label
const HERO_PANEL_GAP := 16.0
const HERO_WIDTH_FRACTION := 0.24
const HERO_MIN_WIDTH := 180.0
const HERO_MAX_WIDTH := 400.0

func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

## Row caption of the run time: a lost run was survived, not cleared.
var _time_name_label: Label

func show_results(stats: Dictionary) -> void:
	_build_once()
	var defeat := String(stats.get("outcome", "")) == "DEFEAT"
	title_label.text = AshUiTheme.spaced(String(stats.get("outcome", "RESULTS")))
	title_label.add_theme_color_override("font_color", AshUiTheme.CRIMSON if defeat else AshUiTheme.GOLD)
	var t := float(stats.get("time", 0.0))
	_put("rank", String(stats.get("rank", "D")))
	_put("combo", str(int(stats.get("max_combo", 0))))
	_put("true", str(int(stats.get("issen_true", 0))))
	_put("deflect", str(int(stats.get("issen_deflect", 0))))
	_put("chain", str(int(stats.get("issen_chain", 0))))
	_put("damage", str(int(round(float(stats.get("damage_taken", 0.0))))))
	_put("time", "%02d:%02d" % [int(t) / 60, int(t) % 60])
	_time_name_label.text = "SURVIVAL TIME" if defeat else "CLEAR TIME"
	_put("kills", str(int(stats.get("kills", 0))))
	_put("wave", str(int(stats.get("wave", 0))))
	_defeat_reason_label.visible = defeat
	_defeat_tip_label.visible = defeat
	_defeat_reason_label.text = String(stats.get("defeat_reason", "DEFEATED"))
	_defeat_tip_label.text = "TIP: %s" % String(stats.get("defeat_tip", "Read the attack cue, then dodge or guard."))
	for key in ["true", "deflect", "chain"]:
		var value := int(stats.get("issen_%s" % key, 0))
		(rows[key] as Label).get_parent().visible = not defeat or value > 0
	_show_best(stats.get("record", {}) as Dictionary)
	_show_economy(stats.get("economy", {}) as Dictionary, stats.get("vows", []) as Array)
	hero.set_dimmed(defeat)
	_shown_msec = Time.get_ticks_msec()
	visible = true
	# Defeat deliberately defaults to the loadout path; Retry is available but never the
	# accidental accept target. Victory keeps the established restart/menu ordering.
	_defeat = defeat
	# Defeat prioritizes the run context beside the cause/tip. Victory retains the
	# established summary order so the two result states do not drift.
	if _stats_box != null and rows.has("wave"):
		var wave_row := (rows["wave"] as Label).get_parent()
		_stats_box.move_child(wave_row, 3 if defeat else 10)
	restart_button.text = "MAIN MENU" if defeat else "RESTART"
	menu_button.text = "RETRY" if defeat else "MAIN MENU"
	restart_button.grab_focus.call_deferred()

## BEST line from `stats["record"]` (see RunRecords.settle): the standing best after this run, plus NEW BEST on a record.
func _show_best(record: Dictionary) -> void:
	var text := RunRecords.describe(String(record.get("board", "")), record.get("best", {}) as Dictionary)
	best_row.visible = text != ""
	best_label.text = text
	new_best_label.visible = best_row.visible and bool(record.get("is_new_best", false))

## Cinders and Mastery lines, only with the skill tree flag on and a settled run (`stats["economy"]`).
## `vows` = the ids of the Vows taken this run (empty without any): shown with the multiplier they paid.
func _show_economy(economy: Dictionary, vows: Array) -> void:
	for child in economy_box.get_children():
		economy_box.remove_child(child)
		child.queue_free()
	economy_box.visible = SkillTreeFlags.enabled and not economy.is_empty()
	if not economy_box.visible:
		return
	var bank: Dictionary = economy.get("cinders", {})
	_economy_row("CINDERS", "+%d" % int(bank.get("total", 0)), AshUiTheme.GOLD)
	var vow_permille := int(bank.get("vow_permille", 1000))
	_economy_note("%d souls value x%d, x%.2f style%s, %s" % [int(bank.get("base", 0)), int(bank.get("per_value", 1)), float(bank.get("rank_permille", 1000)) / 1000.0,
		", x%.2f vows" % (float(vow_permille) / 1000.0) if not vows.is_empty() else "",
		"win" if int(bank.get("loss_permille", 1000)) >= 1000 else "loss pays half"])
	if not vows.is_empty():
		_economy_row("VOWS", "x%.2f" % (float(vow_permille) / 1000.0), AshUiTheme.EMBER)
		var names: Array[String] = []
		for id: Variant in vows:
			var vow := VowSet.shared().find(StringName(id))
			names.append(vow.display_name if vow != null else String(id))
		_economy_note(", ".join(names))
	var mastery: Dictionary = economy.get("mastery", {})
	for style: StringName in SkillNode.STYLE_NAMES:
		var entry: Dictionary = mastery.get(String(style), {})
		var text := "+%d xp" % int(entry.get("xp", 0))
		if int(entry.get("rank", 0)) > int(entry.get("rank_before", 0)):
			text += "  RANK %d" % int(entry.get("rank", 0))
		_economy_row("%s MASTERY" % String(style).to_upper(), text, AshUiTheme.INK)

func _economy_row(label: String, value: String, color: Color) -> void:
	var row := HBoxContainer.new()
	economy_box.add_child(row)
	var name_label := Label.new()
	name_label.text = label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", AshUiTheme.MUTED)
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_font_size_override("font_size", 22)
	value_label.add_theme_color_override("font_color", color)
	row.add_child(value_label)

func _economy_note(text: String) -> void:
	var note := Label.new()
	note.text = text
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", AshUiTheme.MUTED)
	economy_box.add_child(note)

func accepting_input() -> bool:
	return visible and Time.get_ticks_msec() - _shown_msec >= int(INPUT_GRACE_SECONDS * 1000.0)

func _input(event: InputEvent) -> void:
	if visible and not accepting_input() and (event.is_action_pressed("ui_accept") or event.is_action_pressed("attack") or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()

## Let Godot handle native accept first; this adds only the mapped combat key to Results.
func _unhandled_key_input(event: InputEvent) -> void:
	if not accepting_input() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_accept") or not InputSettings.is_accept(event):
		return
	var viewport := get_viewport()
	var focused := viewport.gui_get_focus_owner() as Button
	if focused == null or (focused != restart_button and focused != menu_button):
		return
	if focused.disabled or not focused.is_visible_in_tree():
		return
	viewport.set_input_as_handled()
	focused.pressed.emit()

func _put(key: String, value: String) -> void:
	(rows[key] as Label).text = value

func _build_once() -> void:
	if restart_button != null:
		return
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.82)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero = AshHeroPreview.new()
	hero.yaw_degrees = 28.0
	add_child(hero)
	hero.anchor_left = 0.0
	hero.anchor_right = 0.0
	hero.anchor_top = 0.08
	hero.anchor_bottom = 1.0
	hero.offset_top = 0.0
	hero.offset_bottom = 0.0
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	var panel := _panel
	panel.add_theme_stylebox_override("panel", AshUiTheme.panel_style())
	center.add_child(panel)
	var box := VBoxContainer.new()
	_stats_box = box
	box.custom_minimum_size = Vector2(420, 0)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	title_label = Label.new()
	title_label.add_theme_font_override("font", AshUiTheme.serif())
	title_label.add_theme_font_size_override("font_size", 44)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)
	_defeat_reason_label = Label.new()
	_defeat_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_reason_label.add_theme_font_size_override("font_size", 19)
	_defeat_reason_label.add_theme_color_override("font_color", AshUiTheme.CRIMSON)
	_defeat_reason_label.visible = false
	box.add_child(_defeat_reason_label)
	_defeat_tip_label = Label.new()
	_defeat_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_defeat_tip_label.add_theme_font_size_override("font_size", 16)
	_defeat_tip_label.add_theme_color_override("font_color", AshUiTheme.MUTED)
	_defeat_tip_label.visible = false
	box.add_child(_defeat_tip_label)
	for entry in [["rank", "HIGHEST STYLE"], ["combo", "MAX COMBO"], ["true", "TRUE ISSEN"],
			["deflect", "DEFLECT ISSEN"], ["chain", "CHAIN ISSEN"], ["damage", "DAMAGE TAKEN"],
			["time", "CLEAR TIME"], ["wave", "WAVE REACHED"], ["kills", "KILLS"]]:
		var row := HBoxContainer.new()
		box.add_child(row)
		var name_label := Label.new()
		name_label.text = entry[1]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 18)
		name_label.add_theme_color_override("font_color", AshUiTheme.MUTED)
		row.add_child(name_label)
		if entry[0] == "time":
			_time_name_label = name_label
		var value := Label.new()
		value.add_theme_font_size_override("font_size", 22)
		value.add_theme_color_override("font_color", AshUiTheme.INK)
		row.add_child(value)
		rows[entry[0]] = value
	best_row = HBoxContainer.new()
	best_row.visible = false
	box.add_child(best_row)
	var best_name := Label.new()
	best_name.text = "BEST"
	best_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	best_name.add_theme_font_size_override("font_size", 18)
	best_name.add_theme_color_override("font_color", AshUiTheme.MUTED)
	best_row.add_child(best_name)
	new_best_label = Label.new()
	new_best_label.text = "NEW BEST"
	new_best_label.visible = false
	new_best_label.add_theme_font_size_override("font_size", 16)
	new_best_label.add_theme_color_override("font_color", AshUiTheme.GOLD)
	best_row.add_child(new_best_label)
	best_label = Label.new()
	best_label.add_theme_font_size_override("font_size", 22)
	best_label.add_theme_color_override("font_color", AshUiTheme.INK)
	best_row.add_child(best_label)
	economy_box = VBoxContainer.new()
	economy_box.add_theme_constant_override("separation", 4)
	economy_box.visible = false
	box.add_child(economy_box)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	box.add_child(gap)
	restart_button = _button(box, "RESTART", _on_primary_pressed)
	menu_button = _button(box, "MAIN MENU", _on_secondary_pressed)
	retry_button = menu_button
	restart_button.focus_neighbor_bottom = restart_button.get_path_to(menu_button)
	restart_button.focus_neighbor_top = restart_button.get_path_to(menu_button)
	menu_button.focus_neighbor_bottom = menu_button.get_path_to(restart_button)
	menu_button.focus_neighbor_top = menu_button.get_path_to(restart_button)
	get_viewport().size_changed.connect(layout_hero)
	layout_hero()

## Seats the figure directly left of the centred stat panel (a fixed gap), never under it: the hero column is
## HERO_WIDTH_FRACTION of the width (clamped), pushed against the panel instead of floating at the screen edge.
func layout_hero() -> void:
	if hero == null or _panel == null:
		return
	var width := get_viewport().get_visible_rect().size.x
	var panel_left := (width - _panel.get_combined_minimum_size().x) * 0.5
	var right := maxf(panel_left - HERO_PANEL_GAP, 0.0)
	var hero_width := clampf(width * HERO_WIDTH_FRACTION, HERO_MIN_WIDTH, HERO_MAX_WIDTH)
	hero.offset_right = right
	hero.offset_left = maxf(right - hero_width, 0.0)

func _button(parent: Node, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.focus_mode = Control.FOCUS_ALL
	AshUiTheme.style_button(b, 22)
	b.pressed.connect(func() -> void:
		if accepting_input():
			callback.call())
	parent.add_child(b)
	return b

func _on_primary_pressed() -> void:
	if _defeat:
		menu_requested.emit()
	else:
		restart_requested.emit()

func _on_secondary_pressed() -> void:
	if _defeat:
		retry_requested.emit()
	else:
		menu_requested.emit()
