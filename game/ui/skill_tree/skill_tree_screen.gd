class_name AshSkillTreeScreen
extends Control
## Skill tree screen (ADR-0027, S2/S3): three Style columns (Edge, Vigil, Pyre), Cinder balance, a detail panel with
## buy / fork / refund / respec. Only Styles in SkillRuntime.ENABLED_STYLES can be bought; the rest are shown as
## "soon". Presentation over SkillProfile: every change goes through its own rules and is saved at once.

signal closed

const INK := AshUiTheme.INK
const MUTED := AshUiTheme.MUTED
const EMBER := AshUiTheme.EMBER
const GOLD := AshUiTheme.GOLD
const DIM := Color(0.58, 0.53, 0.53)
const STYLE_ORDER: Array[SkillNode.Style] = [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]
const ICON := preload("res://game/ui/icons/ash_icon.gd")
## A short role subtitle and tooltip copy for each Style column.
const STYLE_BLURB: Dictionary = {
	SkillNode.Style.EDGE: "offense, air, weapons",
	SkillNode.Style.VIGIL: "guard, Issen, survival",
	SkillNode.Style.PYRE: "souls, style",
}
const STYLE_ICONS: Dictionary = {
	SkillNode.Style.EDGE: &"sword",
	SkillNode.Style.VIGIL: &"shield",
	SkillNode.Style.PYRE: &"flame",
}
const STYLE_ICON_SIZE := 26.0
const KEYCAP_FILL := Color(0.1, 0.075, 0.085, 0.95)
## One line per Style: how Mastery xp is earned (mirrors MasteryTracker). Shown as the Mastery tooltip.
const MASTERY_HINT: Dictionary = {
	SkillNode.Style.EDGE: "Earned by variety and aerial hits",
	SkillNode.Style.VIGIL: "Earned by perfect guards and Issen",
	SkillNode.Style.PYRE: "Earned by absorbs under pressure",
}
const NODE_WIDTH := 116.0
const NODE_HEIGHT := 62.0
const NODE_ICON_SIZE := 58.0
const DETAIL_ART_SIZE := 90.0
const TIER_PITCH := 78.0
const GRAPH_TOP := 0.0
const PORT_GAP := TIER_PITCH - NODE_HEIGHT
const STATUS_TEXT: Dictionary = {
	SkillRuntime.Status.OWNED: "OWNED",
	SkillRuntime.Status.AVAILABLE: "READY TO BUY",
	SkillRuntime.Status.UNAFFORDABLE: "NOT ENOUGH CINDERS",
	SkillRuntime.Status.LOCKED: "LOCKED",
	SkillRuntime.Status.PENDING: "NOT YET: needs a game system that does not exist yet",
	SkillRuntime.Status.COMING: "COMING IN A LATER UPDATE",
}

## Presentation-only graph canvas. The data graph remains SkillTree.requires; this draws the
## prerequisite lattice behind the focusable Buttons.
class SkillGraph extends Control:
	var graph_nodes: Array[SkillNode] = []
	var graph_positions: Dictionary = {}
	var graph_status: Dictionary = {}
	var graph_new: Dictionary = {}
	var graph_selected: StringName = &""
	var style: SkillNode.Style = SkillNode.Style.EDGE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(nodes: Array[SkillNode], positions: Dictionary, statuses: Dictionary, new_nodes: Dictionary, selected_id: StringName) -> void:
		graph_nodes = nodes
		graph_positions = positions
		graph_status = statuses
		graph_new = new_nodes
		graph_selected = selected_id
		queue_redraw()

	func _draw() -> void:
		# Six tiers use a deliberate 16px corridor: links remain visible and terminate on ports.
		for tier in 6:
			var y := GRAPH_TOP + float(tier) * TIER_PITCH
			draw_line(Vector2(8, y), Vector2(size.x - 8, y), Color(0.24, 0.16, 0.16, 0.2), 1.0)
		for node in graph_nodes:
			var end: Vector2 = graph_positions.get(node.id, Vector2.ZERO) + Vector2(NODE_WIDTH * 0.5, 0)
			for req in node.requires:
				if not graph_positions.has(req):
					continue
				var start: Vector2 = graph_positions[req] + Vector2(NODE_WIDTH * 0.5, NODE_HEIGHT)
				var owned: bool = graph_status.get(req, SkillRuntime.Status.LOCKED) == SkillRuntime.Status.OWNED
				var target_owned: bool = graph_status.get(node.id, SkillRuntime.Status.LOCKED) == SkillRuntime.Status.OWNED
				var line_color := Color(0.74, 0.31, 0.20, 0.85) if owned and target_owned else Color(0.38, 0.27, 0.26, 0.55)
				var weight := 2.4 if owned else 1.7
				# One selected dependency path, not another icon or a claim that a missing prerequisite is owned.
				if node.id == graph_selected:
					line_color = GOLD if owned else EMBER
					weight = 2.5
				var mid_y := (start.y + end.y) * 0.5
				draw_line(start, Vector2(start.x, mid_y), line_color, weight, true)
				draw_line(Vector2(start.x, mid_y), Vector2(end.x, mid_y), line_color, weight, true)
				draw_line(Vector2(end.x, mid_y), end, line_color, weight, true)
				draw_circle(start, 3.0, line_color)
				draw_circle(end, 3.0, line_color)
		for node in graph_nodes:
			_draw_tile(graph_positions.get(node.id, Vector2.ZERO), graph_status.get(node.id, SkillRuntime.Status.LOCKED),
				node.id == graph_selected, graph_new.has(node.id))

	func _draw_tile(at: Vector2, status: int, selected_node: bool, is_new: bool) -> void:
		var active := status == SkillRuntime.Status.OWNED
		var reachable := status == SkillRuntime.Status.AVAILABLE or status == SkillRuntime.Status.UNAFFORDABLE
		var ink := EMBER if active else GOLD if status == SkillRuntime.Status.AVAILABLE else Color(0.78, 0.48, 0.30) if reachable else Color(0.36, 0.31, 0.31)
		var tile_fill := Color(0.12, 0.06, 0.06, 0.96) if active else Color(0.055, 0.04, 0.05, 0.96)
		var tile_edge := INK if selected_node else ink
		draw_style_box(AshUiTheme.style(tile_fill, tile_edge, 2 if selected_node else 1, 2 if selected_node else 0),
			Rect2(at, Vector2(NODE_WIDTH, NODE_HEIGHT)))
		if selected_node:
			draw_line(Vector2(at.x + 6, at.y + NODE_HEIGHT - 2), Vector2(at.x + NODE_WIDTH - 6, at.y + NODE_HEIGHT - 2), GOLD, 2.0, true)
		# The right pane and hover describe each state. Small shapes distinguish states without words or color alone.
		var marker := at + Vector2(NODE_WIDTH - 13.0, 13.0)
		match status:
			SkillRuntime.Status.OWNED:
				draw_line(marker + Vector2(-4, 0), marker + Vector2(-1, 3), EMBER, 2.0, true)
				draw_line(marker + Vector2(-1, 3), marker + Vector2(4, -3), EMBER, 2.0, true)
			SkillRuntime.Status.AVAILABLE:
				draw_circle(marker, 3.0, GOLD, true, -1.0, true)
			SkillRuntime.Status.UNAFFORDABLE:
				draw_circle(marker, 3.4, GOLD, false, 1.4, true)
			_:
				draw_arc(marker + Vector2(0, -1.5), 2.8, PI, TAU, 10, MUTED, 1.2, true)
				draw_rect(Rect2(marker + Vector2(-4, -1), Vector2(8, 6)), MUTED, false, 1.2, true)
		if is_new:
			var gem := at + Vector2(13.0, 13.0)
			draw_colored_polygon(PackedVector2Array([gem + Vector2(0, -3), gem + Vector2(3, 0),
				gem + Vector2(0, 3), gem + Vector2(-3, 0)]), GOLD)

var tree: SkillTree
var profile: SkillProfile
var selected: SkillNode
## node id -> button, and the same buttons by Style column (rows sorted by tier).
var node_buttons: Dictionary = {}
var columns: Array[Array] = []
var buy_a_button: Button
var buy_b_button: Button
var refund_button: Button
var respec_button: Button
var cinder_label: Label
var message_label: Label
var _body: HBoxContainer
var _built := false
var _respec_armed := false
var _action_buttons: Array[Button] = []
## Style -> {panel: PanelContainer, rank: Label, bar: ProgressBar, xp: Label} of the Mastery panel in each column header.
## The panel tooltip carries the rank thresholds and how xp is earned.
var mastery_ui: Dictionary = {}
var graph_canvases: Dictionary = {}
## Style -> Mastery rank the player has already seen; nodes unlocked above it carry a NEW tag. Rank 0 = every rank-gated
## node that is reachable now but not yet bought. A caller that knows the rank before a run (results screen) may set it.
var seen_ranks: Dictionary = {}
var _detail_name: Label
var _detail_meta: Label
var _detail_status: Label
var _detail_text: Label
var _detail_effects: Label
var _detail_needs: Label
var _detail_art: AshSkillIllustration
var _detail_scroll: ScrollContainer
var _detail_scroll_node: StringName = &""

func _init() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

## Loads the saved profile and the shared tree (`p_profile` and `p_tree` are for tests) and shows the screen on the first buyable node.
func open(p_profile: SkillProfile = null, p_tree: SkillTree = null) -> void:
	_build_ui()
	tree = p_tree if p_tree != null else SkillTree.shared()
	profile = p_profile if p_profile != null else SkillProfile.load_profile()
	SkillRuntime.profile = profile
	visible = true
	_disarm_respec()
	_build_nodes()
	var first: SkillNode = null
	for node in tree.nodes_of_style(SkillNode.Style.PYRE):
		if first == null or _row_key(node) < _row_key(first):
			first = node
	select(first.id if first != null else &"")
	if first != null and is_visible_in_tree():
		node_buttons[first.id].grab_focus.call_deferred()

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

# ------------------------------------------------------------------ actions

## Buys the selected node (`fork` is &"a" or &"b" for forked nodes, ignored otherwise) or, when already owned, switches its fork.
func buy(fork: StringName = &"") -> String:
	if selected == null:
		return "nothing selected"
	var before := _balances()
	var reason := ""
	if not SkillRuntime.is_buyable_kind(selected):
		reason = "not available yet"
	elif profile.is_unlocked(selected.id):
		reason = profile.set_fork(selected.id, fork, tree) if selected.has_fork() else "already owned"
	else:
		reason = profile.unlock(selected.id, fork if selected.has_fork() else &"", tree)
	return _finish(reason, "Updated %s" % selected.display_name, before)

func refund_selected() -> String:
	if selected == null:
		return "nothing selected"
	var name := selected.display_name
	var before := _balances()
	return _finish(profile.refund(selected.id, tree), "Refunded %s (+%d Cinders)" % [name, SkillProfile.refund_value(selected.cost)], before)

func respec_all() -> void:
	var before := _balances()
	var back := profile.respec_value(tree)
	profile.respec(tree)
	_finish("", "Every node refunded (+%d Cinders)" % back, before)

func _balances() -> Dictionary:
	# Menu transactions can only alter the balance and owned forks, not Mastery.
	return {"cinders": profile.cinders, "owned": profile.unlocked.duplicate()}

func _finish(reason: String, success: String, before: Dictionary) -> String:
	_disarm_respec()
	if reason == "" and profile.save() != OK:
		profile.cinders = before["cinders"]
		profile.unlocked = before["owned"]
		reason = "could not save skill progress"
	if reason == "":
		message_label.text = success
		message_label.add_theme_color_override("font_color", GOLD)
	else:
		message_label.text = reason[0].to_upper() + reason.substr(1)
		message_label.add_theme_color_override("font_color", EMBER)
	refresh()
	return reason

func _on_respec_pressed() -> void:
	if profile.unlocked.is_empty():
		return
	if not _respec_armed:
		_respec_armed = true
		respec_button.text = "CONFIRM: REFUND ALL  +%d" % profile.respec_value(tree)
		respec_button.add_theme_color_override("font_color", EMBER)
		return
	respec_all()

func _disarm_respec() -> void:
	_respec_armed = false
	if respec_button != null:
		respec_button.text = "RESPEC ALL"
		respec_button.add_theme_color_override("font_color", MUTED)

# ------------------------------------------------------------------ layout

func _build_ui() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.color = Color(0.03, 0.025, 0.035, 0.97)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 24)
	root.add_child(header)
	header.add_child(ICON.make(&"tree", 34.0, EMBER))
	header.add_child(AshStatWidgets.label("S K I L L   T R E E", 30, INK, true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)
	header.add_child(ICON.make(&"ember", 26.0, GOLD))
	cinder_label = AshStatWidgets.label("", 22, GOLD, true)
	cinder_label.name = "Cinders"
	header.add_child(cinder_label)
	var back := Button.new()
	back.text = "BACK"
	back.focus_mode = Control.FOCUS_NONE
	AshUiTheme.style_button(back, 16)
	back.pressed.connect(close)
	header.add_child(back)

	var body := HBoxContainer.new()
	_body = body
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)
	for style in STYLE_ORDER:
		body.add_child(_build_column(style))
	body.add_child(_build_detail())

	message_label = AshStatWidgets.label("", 14, GOLD)
	root.add_child(message_label)
	var hints := HBoxContainer.new()
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints.add_theme_constant_override("separation", 14)
	root.add_child(hints)
	var legend := AshStatWidgets.label("✓ Owned   ● Ready   ○ Needs Cinders   ▣ Locked / later", 12, MUTED)
	legend.name = "NodeStateLegend"
	hints.add_child(legend)
	var hint_spacer := Control.new()
	hint_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hints.add_child(hint_spacer)
	for pair: Array in [["UP / DOWN", "CHOOSE"], ["LEFT / RIGHT", "COLUMN"], ["ACCEPT", "ACTIONS"], ["ESC / B", "BACK"]]:
		hints.add_child(_key_hint(pair[0], pair[1]))

## A key cap pill ("ESC / B") followed by what it does ("BACK").
func _key_hint(keys: String, action: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := AshUiTheme.style(KEYCAP_FILL, Color(0.55, 0.42, 0.38, 0.9), 1, 1)
	look.set_corner_radius_all(5)
	look.border_width_bottom = 3
	look.content_margin_left = 8.0
	look.content_margin_right = 8.0
	look.content_margin_top = 1.0
	look.content_margin_bottom = 1.0
	cap.add_theme_stylebox_override("panel", look)
	cap.add_child(AshStatWidgets.label(keys, 12, INK))
	row.add_child(cap)
	row.add_child(AshStatWidgets.label(action, 12, MUTED))
	return row

func _build_column(style: SkillNode.Style) -> Control:
	var box := VBoxContainer.new()
	box.name = "Column_%s" % SkillNode.STYLE_NAMES[style]
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(250, 0)
	box.add_theme_constant_override("separation", 5)
	var enabled := SkillRuntime.ENABLED_STYLES.has(style)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	head.tooltip_text = String(STYLE_BLURB[style])
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	head.add_child(ICON.make(STYLE_ICONS[style], STYLE_ICON_SIZE, EMBER if enabled else DIM))
	var branch := VBoxContainer.new()
	branch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	branch.add_theme_constant_override("separation", 0)
	head.add_child(branch)
	branch.add_child(AshStatWidgets.label(AshUiTheme.spaced(String(SkillNode.STYLE_NAMES[style])), 20, EMBER if enabled else DIM, true))
	var role := AshStatWidgets.label(String(STYLE_BLURB[style]).capitalize(), 12, MUTED if enabled else DIM)
	role.name = "Role_%s" % SkillNode.STYLE_NAMES[style]
	branch.add_child(role)
	if not enabled:
		head.add_child(ICON.make(&"lock", 16.0, DIM))
	box.add_child(_build_mastery_panel(style))
	var list := Control.new()
	list.name = "Nodes"
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.custom_minimum_size = Vector2(0, TIER_PITCH * 5.0 + NODE_HEIGHT)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(list)
	return box

func _build_mastery_panel(style: SkillNode.Style) -> Control:
	var panel := PanelContainer.new()
	panel.name = "Mastery"
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var look := AshUiTheme.style(Color(0.06, 0.045, 0.055, 0.6), Color(0.45, 0.32, 0.29, 0.5), 2)
	look.content_margin_left = 10.0
	look.content_margin_right = 8.0
	look.content_margin_top = 4.0
	look.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", look)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	top.add_child(AshStatWidgets.label("MASTERY", 11, MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	var rank := AshStatWidgets.label("", 14, GOLD, true)
	top.add_child(rank)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", AshUiTheme.style(Color(0.12, 0.09, 0.1, 0.9), Color(0.45, 0.32, 0.29, 0.5), 0, 1))
	bar.add_theme_stylebox_override("fill", AshUiTheme.style(EMBER, EMBER, 0))
	box.add_child(bar)
	var xp := AshStatWidgets.label("", 12, INK)
	box.add_child(xp)
	mastery_ui[style] = {"panel": panel, "rank": rank, "bar": bar, "xp": xp}
	return panel

func _build_detail() -> Control:
	var panel := PanelContainer.new()
	panel.name = "Detail"
	panel.custom_minimum_size = Vector2(340, 0)
	panel.add_theme_stylebox_override("panel", AshUiTheme.panel_style())
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	panel.add_child(outer)

	# Keep identity, actual price and eligibility in view while the player reads the longer rules.
	var identity := HBoxContainer.new()
	identity.name = "SelectedIdentity"
	identity.add_theme_constant_override("separation", 10)
	outer.add_child(identity)
	_detail_art = _make_art(&"", SkillNode.Style.EDGE, &"tree", DETAIL_ART_SIZE)
	_detail_art.name = "Illustration"
	_detail_art.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_detail_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity.add_child(_detail_art)
	var nameplate := VBoxContainer.new()
	nameplate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nameplate.add_theme_constant_override("separation", 3)
	identity.add_child(nameplate)
	_detail_name = AshStatWidgets.label("", 24, INK, true)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nameplate.add_child(_detail_name)
	_detail_meta = AshStatWidgets.label("", 13, MUTED)
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nameplate.add_child(_detail_meta)
	_detail_status = AshStatWidgets.label("", 15, GOLD)
	_detail_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var state_look := AshUiTheme.style(Color(0.115, 0.075, 0.065, 0.85), Color(0.57, 0.37, 0.28, 0.5), 2)
	state_look.content_margin_left = 9.0
	state_look.content_margin_right = 9.0
	state_look.content_margin_top = 3.0
	state_look.content_margin_bottom = 3.0
	_detail_status.add_theme_stylebox_override("normal", state_look)
	outer.add_child(_detail_status)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "InfoScroll"
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	outer.add_child(_detail_scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	_detail_scroll.add_child(box)
	_detail_text = AshStatWidgets.label("", 15, INK)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_text)
	# Prerequisites answer "why can't I buy it?" before the longer effect description.
	var requirements := _detail_section(box, "RequirementsSection", "REQUIREMENTS")
	_detail_needs = AshStatWidgets.label("", 14, INK)
	_detail_needs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	requirements.add_child(_detail_needs)
	var effects := _detail_section(box, "EffectsSection", "EFFECTS / TEMPER")
	_detail_effects = AshStatWidgets.label("", 14, INK)
	_detail_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effects.add_child(_detail_effects)

	# The price is in the pinned nameplate. Keep actions reachable without repeating the number.
	buy_a_button = _action_button(outer, "BUY", func() -> void: buy(&"a" if selected != null and selected.has_fork() else &""))
	buy_b_button = _action_button(outer, "BUY B", func() -> void: buy(&"b"))
	for button: Button in [buy_a_button, buy_b_button]:
		button.add_theme_stylebox_override("normal", AshUiTheme.style(Color(0.20, 0.105, 0.065, 0.8), GOLD, 3, 1))
		button.add_theme_stylebox_override("disabled", AshUiTheme.style(Color(0.08, 0.065, 0.07, 0.70), Color(0.24, 0.19, 0.18, 0.8), 1))
		button.add_theme_color_override("font_color", GOLD)
		button.add_theme_color_override("font_disabled_color", DIM)
	refund_button = _action_button(outer, "REFUND", refund_selected)
	respec_button = _action_button(outer, "RESPEC ALL", _on_respec_pressed)
	# Destructive management remains a two-press action, visually quieter than learning.
	respec_button.custom_minimum_size.y = 32.0
	respec_button.add_theme_font_size_override("font_size", 14)
	respec_button.add_theme_stylebox_override("normal", AshUiTheme.style(Color(0.06, 0.04, 0.05, 0.50), Color(0.4, 0.3, 0.29, 0.6), 1))
	var share := "A refund returns %d%% of each node's price, rounded down." % (SkillProfile.ARSENAL.respec_refund_permille / 10)
	refund_button.tooltip_text = share
	respec_button.tooltip_text = share
	return panel

func _detail_section(parent: Control, name_: String, heading: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = name_
	section.add_theme_constant_override("separation", 2)
	parent.add_child(section)
	section.add_child(AshStatWidgets.label(heading, 12, EMBER))
	return section

## The skill's own picture; `glyph` is what an id without one shows.
func _make_art(id: StringName, style: SkillNode.Style, glyph: StringName, px: float) -> AshSkillIllustration:
	var art := AshSkillIllustration.new()
	art.skill_id = id
	art.branch = style
	art.kind = glyph
	art.tint = EMBER
	art.custom_minimum_size = Vector2(px, px)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art

func _action_button(parent: Node, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	AshUiTheme.style_button(b, 16)
	b.pressed.connect(callback)
	parent.add_child(b)
	_action_buttons.append(b)
	return b

## Rows are ordered by tier, then id (the same order in every column, so Left / Right stays on one tier).
func _row_key(node: SkillNode) -> String:
	return "%d_%s" % [node.tier, node.id]

func _build_nodes() -> void:
	node_buttons.clear()
	columns.clear()
	graph_canvases.clear()
	for i in STYLE_ORDER.size():
		var list: Control = _body.get_child(i).get_node("Nodes")
		for child in list.get_children():
			child.free()
		var nodes := tree.nodes_of_style(STYLE_ORDER[i])
		nodes.sort_custom(func(a: SkillNode, b: SkillNode) -> bool: return _row_key(a) < _row_key(b))
		var graph := SkillGraph.new()
		graph.name = "PrerequisiteGraph"
		graph.style = STYLE_ORDER[i]
		graph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		list.add_child(graph)
		graph_canvases[STYLE_ORDER[i]] = graph
		var col: Array[Button] = []
		for node in nodes:
			var b := Button.new()
			b.name = "Node_%s" % node.id
			b.custom_minimum_size = Vector2(NODE_WIDTH, NODE_HEIGHT)
			b.size = Vector2(NODE_WIDTH, NODE_HEIGHT)
			b.position = _graph_position(node, nodes)
			b.focus_mode = Control.FOCUS_ALL
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.accessibility_name = node.display_name
			var art := _make_art(node.id, node.style, STYLE_ICONS[node.style], NODE_ICON_SIZE)
			art.name = "Illustration"
			art.position = Vector2((NODE_WIDTH - NODE_ICON_SIZE) * 0.5, (NODE_HEIGHT - NODE_ICON_SIZE) * 0.5)
			art.size = Vector2.ONE * NODE_ICON_SIZE
			b.add_child(art)
			b.pressed.connect(_on_node_pressed.bind(node.id))
			b.focus_entered.connect(select.bind(node.id))
			list.add_child(b)
			node_buttons[node.id] = b
			col.append(b)
		columns.append(col)
		_refresh_graph(STYLE_ORDER[i])
	for c in columns.size():
		for r in columns[c].size():
			var b: Button = columns[c][r]
			var up: Button = columns[c][(r - 1 + columns[c].size()) % columns[c].size()]
			var down: Button = columns[c][(r + 1) % columns[c].size()]
			b.focus_neighbor_top = b.get_path_to(up)
			b.focus_neighbor_bottom = b.get_path_to(down)
			var left: Button = columns[c - 1][mini(r, columns[c - 1].size() - 1)] if c > 0 else b
			b.focus_neighbor_left = b.get_path_to(left)
			if c < columns.size() - 1:
				var right: Button = columns[c + 1][mini(r, columns[c + 1].size() - 1)]
				b.focus_neighbor_right = b.get_path_to(right)
	refresh()

## The canonical S2/S3 shape is root -> two forks -> junction -> two late nodes -> capstone.
## Positioning follows tiers and sibling order, so custom test trees remain readable too.
func _graph_position(node: SkillNode, nodes: Array[SkillNode]) -> Vector2:
	var siblings: Array[SkillNode] = []
	for other in nodes:
		if other.tier == node.tier:
			siblings.append(other)
	siblings.sort_custom(func(a: SkillNode, b: SkillNode) -> bool: return String(a.id) < String(b.id))
	var index := siblings.find(node)
	# Keep a fork on its parent's lane. This prevents the Edge launcher/twin pair from
	# drawing a false crossover merely because their resource ids sort differently.
	if node.tier == 3 and not node.requires.is_empty():
		var parent := nodes.filter(func(candidate: SkillNode) -> bool: return node.requires.has(candidate.id))
		if not parent.is_empty():
			var parent_siblings: Array[SkillNode] = []
			for candidate in nodes:
				if candidate.tier == 2:
					parent_siblings.append(candidate)
			parent_siblings.sort_custom(func(a: SkillNode, b: SkillNode) -> bool: return String(a.id) < String(b.id))
			index = parent_siblings.find(parent[0])
	var offset := 0.0
	if siblings.size() > 1:
		offset = (float(index) - float(siblings.size() - 1) * 0.5) * 130.0
	return Vector2(71.0 + offset, GRAPH_TOP + float(node.tier - 1) * TIER_PITCH)

func _refresh_graph(style: SkillNode.Style) -> void:
	var graph := graph_canvases.get(style) as SkillGraph
	if graph == null or tree == null or profile == null:
		return
	var nodes := tree.nodes_of_style(style)
	var positions: Dictionary = {}
	var statuses: Dictionary = {}
	var new_nodes: Dictionary = {}
	for node in nodes:
		positions[node.id] = _graph_position(node, nodes)
		statuses[node.id] = status_of(node)
		if gate_line(node).begins_with("NEW"):
			new_nodes[node.id] = true
	graph.configure(nodes, positions, statuses, new_nodes, selected.id if selected != null else &"")

# ------------------------------------------------------------------ state

func select(node_id: StringName) -> void:
	var node := tree.find(node_id) if tree != null else null
	if node == selected and node != null:
		return
	selected = node
	_disarm_respec()
	refresh()

func _on_node_pressed(node_id: StringName) -> void:
	select(node_id)
	_focus_actions()

func _focus_actions() -> void:
	for b in _action_buttons:
		if b.visible and not b.disabled:
			b.grab_focus()
			return

func status_of(node: SkillNode) -> int:
	return SkillRuntime.status(node, profile, tree)

## Repaints every node button and the detail panel from the profile.
func refresh() -> void:
	if profile == null:
		return
	cinder_label.text = "CINDERS  %d" % profile.cinders
	for style in STYLE_ORDER:
		_refresh_mastery_panel(style)
	for id: StringName in node_buttons:
		_style_node_button(node_buttons[id], tree.find(id))
	for style in STYLE_ORDER:
		_refresh_graph(style)
	_refresh_detail()

func _refresh_mastery_panel(style: SkillNode.Style) -> void:
	var view := mastery_view(style, profile, tree)
	var ui: Dictionary = mastery_ui[style]
	(ui["rank"] as Label).text = "RANK %d / %d" % [view["rank"], view["max_rank"]]
	var bar := ui["bar"] as ProgressBar
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = float(view["ratio"])
	if int(view["next"]) < 0:
		(ui["xp"] as Label).text = "%d xp   MAX RANK" % view["xp"]
	else:
		(ui["xp"] as Label).text = "%d / %d xp   to rank %d" % [view["xp"], view["next"], int(view["rank"]) + 1]
	var thresholds: PackedStringArray = []
	for t in view["thresholds"]:
		thresholds.append(str(t))
	(ui["panel"] as PanelContainer).tooltip_text = "%s\nRanks at %s xp" % [MASTERY_HINT[style], " / ".join(thresholds)]

func _style_node_button(b: Button, node: SkillNode) -> void:
	var st := status_of(node)
	var gate_text := gate_line(node)
	var description: String = STATUS_TEXT[st]
	if gate_text != "":
		description += "\n" + gate_text
	b.accessibility_description = description
	b.tooltip_text = "%s\n%s" % [node.display_name, description]
	var art := b.get_node("Illustration") as AshSkillIllustration
	var locked := st == SkillRuntime.Status.LOCKED or st == SkillRuntime.Status.PENDING or st == SkillRuntime.Status.COMING
	art.dimmed = locked and node != selected
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", AshUiTheme.style(Color(0.26, 0.13, 0.12, 0.16), EMBER, 1, 1))
	b.add_theme_stylebox_override("focus", AshUiTheme.style(Color(0.25, 0.12, 0.11, 0.12), INK, 1, 1))
	b.add_theme_stylebox_override("pressed", AshUiTheme.style(Color(0.36, 0.16, 0.12, 0.24), EMBER, 2, 1))

func _refresh_detail() -> void:
	var focused_action: bool = _action_buttons.has(get_viewport().gui_get_focus_owner())
	respec_button.disabled = profile.unlocked.is_empty()
	refund_button.text = "REFUND"
	if selected == null:
		_detail_name.text = ""
		_detail_meta.text = ""
		_detail_status.text = ""
		_detail_text.text = ""
		_detail_needs.text = ""
		_detail_effects.text = ""
		_detail_art.skill_id = &""
		_detail_art.kind = &"tree"
		_detail_scroll_node = &""
		buy_a_button.disabled = true
		buy_b_button.disabled = true
		refund_button.disabled = true
		_wire_action_focus(focused_action)
		return
	var node := selected
	if _detail_scroll_node != node.id:
		_detail_scroll.scroll_vertical = 0
		_detail_scroll_node = node.id
	_detail_art.skill_id = node.id
	_detail_art.branch = node.style
	_detail_art.kind = STYLE_ICONS[node.style]
	var st := status_of(node)
	_detail_name.text = node.display_name
	_detail_meta.text = "%s · TIER %d\n%d CINDERS%s" % [String(node.style_name()).to_upper(), node.tier, node.cost, "" if node.weapon == &"" else "   %s only" % String(node.weapon).replace("_", " ")]
	var status_text: String = STATUS_TEXT[st]
	if st == SkillRuntime.Status.OWNED and node.has_fork():
		status_text += "   (fork %s)" % String(profile.fork_of(node.id)).to_upper()
	elif st == SkillRuntime.Status.UNAFFORDABLE:
		status_text = "NEEDS %d MORE CINDERS" % (node.cost - profile.cinders)
	elif st == SkillRuntime.Status.LOCKED and mastery_gate_reason(node, profile, tree) != "":
		status_text = mastery_gate_reason(node, profile, tree).to_upper()
	elif st == SkillRuntime.Status.AVAILABLE and gate_line(node).begins_with("NEW"):
		status_text = "READY TO BUY   (NEW: Mastery rank %d reached)" % node.mastery_rank_required
	_detail_status.text = status_text
	_detail_status.add_theme_color_override("font_color", GOLD if st == SkillRuntime.Status.OWNED or st == SkillRuntime.Status.AVAILABLE else EMBER if st == SkillRuntime.Status.UNAFFORDABLE or status_text.begins_with("NEEDS") else MUTED)
	_detail_text.text = node.description
	_detail_effects.text = effects_text(node).trim_prefix("Changes:  ")
	var needs := needs_text(node)
	_detail_needs.text = needs if not needs.is_empty() else "No prerequisites."
	var buyable := SkillRuntime.is_buyable_kind(node)
	var owned := profile.is_unlocked(node.id)
	var forked := node.has_fork()
	var current := profile.fork_of(node.id)
	buy_b_button.visible = forked
	if owned and forked:
		buy_a_button.text = "FORK A  (ACTIVE)" if current == &"a" else "SWITCH TO FORK A"
		buy_b_button.text = "FORK B  (ACTIVE)" if current == &"b" else "SWITCH TO FORK B"
		buy_a_button.disabled = current == &"a"
		buy_b_button.disabled = current == &"b"
	else:
		buy_a_button.text = "BUY FORK A" if forked else "BUY"
		buy_b_button.text = "BUY FORK B"
		var can := buyable and not owned and st == SkillRuntime.Status.AVAILABLE
		buy_a_button.disabled = not can
		buy_b_button.disabled = not can
	if owned and not forked:
		buy_a_button.text = "OWNED"
		buy_a_button.disabled = true
	refund_button.disabled = not owned or profile.why_not_refund(node.id, tree) != ""
	if not refund_button.disabled:
		refund_button.text = "REFUND  +%d  (%d%%)" % [SkillProfile.refund_value(node.cost), SkillProfile.ARSENAL.respec_refund_permille / 10]
	elif owned:
		refund_button.text = "REFUND  (other nodes need it)"
	_wire_action_focus(focused_action)

func _wire_action_focus(focused_action: bool = false) -> void:
	var live: Array[Button] = []
	for b in _action_buttons:
		if b.visible and not b.disabled:
			live.append(b)
	var node_button: Button = node_buttons.get(selected.id) if selected != null else null
	for i in live.size():
		var b := live[i]
		b.focus_neighbor_top = b.get_path_to(live[maxi(i - 1, 0)])
		b.focus_neighbor_bottom = b.get_path_to(live[mini(i + 1, live.size() - 1)])
		b.focus_neighbor_right = b.get_path_to(b)
		b.focus_neighbor_left = b.get_path_to(node_button) if node_button != null else b.get_path_to(b)
	# Right from the last column reaches the first eligible action, or stays on the selected tile
	# when nothing can be done. After a purchase/refund/fork switch, focus never remains on a disabled button.
	if not columns.is_empty():
		for b: Button in columns[columns.size() - 1]:
			b.focus_neighbor_right = b.get_path_to(live[0] if not live.is_empty() else b)
	if focused_action and not live.has(get_viewport().gui_get_focus_owner()):
		if not live.is_empty():
			live[0].grab_focus()
		elif node_button != null:
			node_button.grab_focus()

# ------------------------------------------------------------------ text

static func effect_line(effect: SkillEffect) -> String:
	var field := String(effect.field).replace("_", " ")
	if effect.index >= 0: # an element of a per-level array: name the level (1-based) it changes
		var level := "level %d" % (effect.index + 1)
		field = field.replace("level", level) if field.contains("level") else "%s %s" % [field, level]
	var change := ("+" if effect.value >= 0.0 else "") + String.num(effect.value) if effect.op == SkillEffect.Op.ADD else "x" + String.num(effect.value)
	return "%s %s%s" % [field, change, " (pending)" if effect.pending_field else ""]

static func variant_text(effects: Array[SkillEffect]) -> String:
	var parts: PackedStringArray = []
	for effect in effects:
		parts.append(effect_line(effect))
	return ", ".join(parts) if not parts.is_empty() else "no change"

static func effects_text(node: SkillNode) -> String:
	if node.has_fork():
		return "Fork A:  %s\nFork B:  %s" % [variant_text(node.fork_a), variant_text(node.fork_b)]
	return "Changes:  %s" % variant_text(node.effects)

## What the Mastery panel of one Style shows, straight from the profile (read-only): rank, max rank, xp, the xp of the
## next rank (-1 at max), progress 0..1 inside the current rank band and the rank thresholds.
static func mastery_view(style: SkillNode.Style, p: SkillProfile, t: SkillTree) -> Dictionary:
	var rank := p.mastery_rank(style, t)
	var xp := int(p.mastery_xp.get(String(SkillNode.STYLE_NAMES[style]), 0))
	var next := -1 if rank >= t.max_rank() else t.mastery_xp_thresholds[rank]
	var floor_xp := 0 if rank == 0 else t.mastery_xp_thresholds[rank - 1]
	var ratio := 1.0 if next < 0 else clampf(float(xp - floor_xp) / float(maxi(next - floor_xp, 1)), 0.0, 1.0)
	return {"rank": rank, "max_rank": t.max_rank(), "xp": xp, "next": next, "ratio": ratio, "thresholds": Array(t.mastery_xp_thresholds)}

## xp still missing for the rank `node` needs (0 when reached).
static func mastery_missing_xp(node: SkillNode, p: SkillProfile, t: SkillTree) -> int:
	if node.mastery_rank_required <= 0 or p.mastery_rank(node.style, t) >= node.mastery_rank_required:
		return 0
	var xp := int(p.mastery_xp.get(String(node.style_name()), 0))
	return maxi(t.mastery_xp_thresholds[mini(node.mastery_rank_required, t.max_rank()) - 1] - xp, 0)

## "Needs EDGE Mastery rank 2" while the Style rank is too low, otherwise "".
static func mastery_gate_reason(node: SkillNode, p: SkillProfile, t: SkillTree) -> String:
	if node.mastery_rank_required <= 0 or p.mastery_rank(node.style, t) >= node.mastery_rank_required:
		return ""
	return "Needs %s Mastery rank %d" % [String(node.style_name()).to_upper(), node.mastery_rank_required]

## The rank-gate tooltip/accessibility copy, also used to signal a newly reached Mastery gate with a small marker.
## Owned nodes and Styles that are not enabled show nothing.
func gate_line(node: SkillNode) -> String:
	if profile.is_unlocked(node.id) or not SkillRuntime.ENABLED_STYLES.has(node.style) or node.mastery_rank_required <= 0:
		return ""
	var reason := mastery_gate_reason(node, profile, tree)
	if reason != "":
		return "%s, %d xp more" % [reason, mastery_missing_xp(node, profile, tree)]
	if SkillRuntime.is_buyable_kind(node) and node.mastery_rank_required > int(seen_ranks.get(node.style, 0)):
		return "NEW   Mastery rank %d reached" % node.mastery_rank_required
	return ""

func needs_text(node: SkillNode) -> String:
	var lines: PackedStringArray = []
	for req in node.requires:
		var other := tree.find(req)
		lines.append("Requires %s%s" % [other.display_name if other != null else String(req), "" if not profile.is_unlocked(req) else "   (owned)"])
	if node.mastery_rank_required > 0:
		var have := profile.mastery_rank(node.style, tree)
		if have >= node.mastery_rank_required:
			lines.append("Needs %s Mastery rank %d   (reached)" % [String(node.style_name()).to_upper(), node.mastery_rank_required])
		else:
			lines.append("%s Mastery is rank %d now, %d more xp for rank %d" % [String(node.style_name()).to_upper(), have, mastery_missing_xp(node, profile, tree), node.mastery_rank_required])
	return "\n".join(lines)

# ------------------------------------------------------------------ input

func _input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	var owner := get_viewport().gui_get_focus_owner() as Button
	if _respec_armed:
		_disarm_respec()
	elif owner != null and _action_buttons.has(owner) and selected != null and node_buttons.has(selected.id):
		(node_buttons[selected.id] as Button).grab_focus()
	else:
		close()
	get_viewport().set_input_as_handled()
