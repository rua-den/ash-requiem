extends ColorRect
## A read-only page for one settled run. It owns layout, not a save or a destination.
const ICON := preload("res://game/ui/icons/ash_icon.gd")
const FACE := Color("17131b")
const RULE := Color("4b3c42")
const MAX_WIDTH := 900.0

var body: VBoxContainer
var scroll: ScrollContainer
var advance: Button
var back: Button
var _wrap: VBoxContainer
var _eyebrow: Label
var _hint: Label

func _ready() -> void:
	color = Color("100e14")
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_wrap = VBoxContainer.new()
	_wrap.add_theme_constant_override("separation", 12)
	add_child(_wrap)
	_wrap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_fit)
	_fit()
	_eyebrow = _text("", 13, AshUiTheme.EMBER)
	_wrap.add_child(_eyebrow)
	_wrap.add_child(_text("Progression", 42, AshUiTheme.INK, true))
	_line(_wrap)
	scroll = ScrollContainer.new()
	scroll.name = "Updates"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_wrap.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 9)
	scroll.add_child(body)
	_line(_wrap)
	_hint = _text("", 15, AshUiTheme.MUTED)
	_wrap.add_child(_hint)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	_wrap.add_child(actions)
	back = _button(actions, "BACK TO RESULTS")
	advance = _button(actions, "CONTINUE")
	back.focus_neighbor_left = back.get_path_to(advance)
	back.focus_neighbor_right = back.get_path_to(advance)
	advance.focus_neighbor_left = advance.get_path_to(back)
	advance.focus_neighbor_right = advance.get_path_to(back)

func _fit() -> void:
	var margin := maxf(32, (size.x - MAX_WIDTH) * 0.5)
	_wrap.offset_left = margin
	_wrap.offset_right = -margin
	_wrap.offset_top = clampf(size.y * 0.055, 20, 48)
	_wrap.offset_bottom = -_wrap.offset_top

func _button(parent: Container, caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 45)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AshUiTheme.style_button(button, 18)
	parent.add_child(button)
	return button

func _text(copy: String, points: int, color_of: Color, serif := false) -> Label:
	var label := Label.new()
	label.text = copy
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color_of)
	if serif:
		label.add_theme_font_override("font", AshUiTheme.serif())
	return label

func _line(parent: Container) -> void:
	var rule := ColorRect.new()
	rule.color = RULE
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func _section(copy: String) -> void:
	body.add_child(_text(copy, 14, AshUiTheme.EMBER))

func _card(kind: StringName, caption: String, detail: String, accent: Color) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := AshUiTheme.style(FACE, accent, 3)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	body.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 15)
	panel.add_child(row)
	var glyph: Control = ICON.make(kind, 27, accent)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	var heading := _text(caption, 20, AshUiTheme.INK)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(heading)
	if not detail.is_empty():
		var note := _text(detail, 16, AshUiTheme.MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(note)

func present(receipt: Dictionary, destination: String) -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var mode := String(receipt.get("mode", "")).to_upper().replace("_", " ")
	_eyebrow.text = "AFTER ACTION   /   %s" % (mode if not mode.is_empty() else "RUN")
	# The settled IDs are the authority. Resolve the display name and first-seal reward
	# through the registry and Story rules; shared UI never enumerates particular weapons.
	var seal_reward: StringName = AshStoryArsenal.RULES.seal_weapons.get(VeyrChapter.Run.SEAL_I, &"")
	for id: StringName in receipt.get("weapon_unlocks", []):
		var def := WeaponRegistry.get_def(id)
		var family := String(id).capitalize()
		var weapon_name := def.display_name if def != null and not def.display_name.is_empty() else family
		var caption := weapon_name if weapon_name == family else "%s (%s)" % [weapon_name, family]
		var detail := "Equip in Campaign → Weapons"
		if id == seal_reward:
			detail = "Varkhan · Seal I    /    " + detail
		_card(&"star", "WEAPON UNLOCKED · " + caption, detail, AshUiTheme.GOLD)
	var weapons: Dictionary = receipt.get("weapon_mastery", {})
	if not weapons.is_empty():
		_section("WEAPON MASTERY")
	for id: StringName in weapons:
		var delta: Dictionary = weapons[id]
		var def := WeaponRegistry.get_def(id)
		var weapon := def.display_name if def != null else String(id).capitalize()
		var before := int(delta.rank_before)
		var after := int(delta.rank_after)
		var note := "Rank %d" % after
		if after > before:
			note = "Rank %d → %d" % [before, after]
			var ladder := AshStoryArsenal.RULES.ladder_of(id)
			if def != null:
				for rank in range(before + 1, mini(after, ladder.size()) + 1):
					note += "   ·   " + AshArmoryProgress.reward_text(ladder[rank - 1], AshSkillSet.for_weapon(def))
		_card(&"swords", "%s   ·   %d → %d XP   (+%d)" % [weapon, delta.xp_before, delta.xp_after, delta.xp_delta], note, AshUiTheme.EMBER)
	var chapter_best: Dictionary = receipt.get("chapter_best", {})
	var chapter_cinders := int(receipt.get("chapter_cinders", 0))
	if chapter_cinders > 0 or not chapter_best.is_empty():
		_section("CHAPTER")
		if chapter_cinders > 0:
			_card(&"ember", "+%d Cinders" % chapter_cinders, "Chapter reward", AshUiTheme.GOLD)
		if not chapter_best.is_empty():
			_card(&"star", "New chapter best · %s" % chapter_best.best, "", AshUiTheme.GOLD)
	var scores := int(receipt.get("score_cinders", 0))
	var styles: Dictionary = receipt.get("style_mastery", {})
	var record: Dictionary = receipt.get("record", {})
	if scores > 0 or not styles.is_empty() or not record.is_empty():
		_section("RUN PROGRESS")
		if scores > 0:
			_card(&"ember", "+%d Cinders" % scores, "Run reward", AshUiTheme.GOLD)
		for style: String in styles:
			var entry: Dictionary = styles[style]
			var tier := "Rank %d → %d" % [entry.rank_before, entry.rank] if entry.rank > entry.rank_before else "Rank %d" % entry.rank
			_card(&"star", "%s MASTERY   ·   +%d XP" % [style.to_upper(), entry.xp], "%d XP total   ·   %s" % [entry.total, tier], AshUiTheme.EMBER)
		if not record.is_empty():
			var board := String(record.board)
			var standing := RunRecords.describe(board, record.get("best", {}))
			_card(&"star", "%s · Placed #%d" % [board.capitalize(), record.place], ("New best: " if record.get("is_new_best", false) else "Standing best: ") + standing, AshUiTheme.GOLD)
	advance.visible = not destination.is_empty()
	advance.text = destination
	_hint.text = "Saved changes. Scroll or use ↑ / ↓ to read."
	scroll.scroll_vertical = 0
	show()
	if advance.visible:
		advance.grab_focus()
	else:
		back.grab_focus()

func navigate(vertical: int, horizontal: int) -> void:
	var bar := scroll.get_v_scroll_bar()
	if vertical != 0 and bar.max_value > bar.page + 1:
		scroll.scroll_vertical += vertical * 92
	elif advance.visible and (vertical != 0 or horizontal != 0):
		if advance.has_focus():
			back.grab_focus()
		else:
			advance.grab_focus()
