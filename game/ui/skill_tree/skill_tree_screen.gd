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
const DIM := Color(0.45, 0.42, 0.43)
const STYLE_ORDER: Array[SkillNode.Style] = [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]
const STYLE_BLURB: Dictionary = {
	SkillNode.Style.EDGE: "offense, air, weapons",
	SkillNode.Style.VIGIL: "guard, Issen, survival",
	SkillNode.Style.PYRE: "souls, style",
}
## One line per Style: how Mastery xp is earned (mirrors MasteryTracker).
const MASTERY_HINT: Dictionary = {
	SkillNode.Style.EDGE: "Earned by variety and aerial hits",
	SkillNode.Style.VIGIL: "Earned by perfect guards and Issen",
	SkillNode.Style.PYRE: "Earned by absorbs under pressure",
}
const NODE_ROW_HEIGHT := 36.0
const NODE_ROW_HEIGHT_GATED := 52.0
const STATUS_TEXT: Dictionary = {
	SkillRuntime.Status.OWNED: "OWNED",
	SkillRuntime.Status.AVAILABLE: "READY TO BUY",
	SkillRuntime.Status.UNAFFORDABLE: "NOT ENOUGH CINDERS",
	SkillRuntime.Status.LOCKED: "LOCKED",
	SkillRuntime.Status.PENDING: "NOT YET: needs a game system that does not exist yet",
	SkillRuntime.Status.COMING: "COMING IN A LATER UPDATE",
}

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
## Style -> {rank: Label, bar: ProgressBar, xp: Label, ranks: Label, hint: Label} of the Mastery panel in each column header.
var mastery_ui: Dictionary = {}
## node id -> the second-line Label of a node button (Mastery reason or NEW tag).
var gate_labels: Dictionary = {}
## Style -> Mastery rank the player has already seen; nodes unlocked above it carry a NEW tag. Rank 0 = every rank-gated
## node that is reachable now but not yet bought. A caller that knows the rank before a run (results screen) may set it.
var seen_ranks: Dictionary = {}
var _detail_name: Label
var _detail_meta: Label
var _detail_status: Label
var _detail_text: Label
var _detail_effects: Label
var _detail_needs: Label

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
	var reason := ""
	if not SkillRuntime.is_buyable_kind(selected):
		reason = "not available yet"
	elif profile.is_unlocked(selected.id):
		reason = profile.set_fork(selected.id, fork, tree) if selected.has_fork() else "already owned"
	else:
		reason = profile.unlock(selected.id, fork if selected.has_fork() else &"", tree)
	return _finish(reason, "Updated %s" % selected.display_name)

func refund_selected() -> String:
	if selected == null:
		return "nothing selected"
	var name := selected.display_name
	return _finish(profile.refund(selected.id, tree), "Refunded %s" % name)

func respec_all() -> void:
	profile.respec(tree)
	_finish("", "Every node refunded")

func _finish(reason: String, success: String) -> String:
	_disarm_respec()
	if reason == "":
		profile.save()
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
		respec_button.text = "CONFIRM: REFUND ALL"
		return
	respec_all()

func _disarm_respec() -> void:
	_respec_armed = false
	if respec_button != null:
		respec_button.text = "RESPEC ALL"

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
	header.add_child(AshStatWidgets.label("S K I L L   T R E E", 30, INK, true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)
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
	var hint := AshStatWidgets.label("Up / Down  choose     Left / Right  column and panel     Accept  open actions     Esc / B  back", 12, MUTED)
	root.add_child(hint)

func _build_column(style: SkillNode.Style) -> Control:
	var box := VBoxContainer.new()
	box.name = "Column_%s" % SkillNode.STYLE_NAMES[style]
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(250, 0)
	box.add_theme_constant_override("separation", 5)
	var enabled := SkillRuntime.ENABLED_STYLES.has(style)
	var title := AshStatWidgets.label(AshUiTheme.spaced(String(SkillNode.STYLE_NAMES[style])), 22, EMBER if enabled else DIM, true)
	box.add_child(title)
	box.add_child(AshStatWidgets.label(String(STYLE_BLURB[style]) + ("" if enabled else "   (soon)"), 12, MUTED if enabled else DIM))
	box.add_child(_build_mastery_panel(style))
	var list := VBoxContainer.new()
	list.name = "Nodes"
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 3)
	box.add_child(list)
	return box

func _build_mastery_panel(style: SkillNode.Style) -> Control:
	var panel := PanelContainer.new()
	panel.name = "Mastery"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var ranks := AshStatWidgets.label("", 11, MUTED)
	box.add_child(ranks)
	var hint := AshStatWidgets.label(String(MASTERY_HINT[style]), 11, MUTED)
	hint.clip_text = true
	box.add_child(hint)
	mastery_ui[style] = {"rank": rank, "bar": bar, "xp": xp, "ranks": ranks, "hint": hint}
	return panel

func _build_detail() -> Control:
	var panel := PanelContainer.new()
	panel.name = "Detail"
	panel.custom_minimum_size = Vector2(340, 0)
	panel.add_theme_stylebox_override("panel", AshUiTheme.panel_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_detail_name = AshStatWidgets.label("", 26, INK, true)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_name)
	_detail_meta = AshStatWidgets.label("", 13, MUTED)
	box.add_child(_detail_meta)
	_detail_status = AshStatWidgets.label("", 14, GOLD)
	_detail_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_status)
	_detail_text = AshStatWidgets.label("", 14, INK)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_text)
	_detail_effects = AshStatWidgets.label("", 12, MUTED)
	_detail_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_effects)
	_detail_needs = AshStatWidgets.label("", 12, MUTED)
	_detail_needs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_needs)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fill)
	buy_a_button = _action_button(box, "BUY", func() -> void: buy(&"a" if selected != null and selected.has_fork() else &""))
	buy_b_button = _action_button(box, "BUY B", func() -> void: buy(&"b"))
	refund_button = _action_button(box, "REFUND", refund_selected)
	respec_button = _action_button(box, "RESPEC ALL", _on_respec_pressed)
	return panel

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
	gate_labels.clear()
	columns.clear()
	for i in STYLE_ORDER.size():
		var list: VBoxContainer = _body.get_child(i).get_node("Nodes")
		for child in list.get_children():
			list.remove_child(child)
			child.free()
		var nodes := tree.nodes_of_style(STYLE_ORDER[i])
		nodes.sort_custom(func(a: SkillNode, b: SkillNode) -> bool: return _row_key(a) < _row_key(b))
		var col: Array[Button] = []
		for node in nodes:
			var b := Button.new()
			b.name = "Node_%s" % node.id
			b.custom_minimum_size = Vector2(0, NODE_ROW_HEIGHT)
			b.focus_mode = Control.FOCUS_ALL
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.pressed.connect(_on_node_pressed.bind(node.id))
			b.focus_entered.connect(select.bind(node.id))
			var gate := AshStatWidgets.label("", 12, MUTED)
			gate.name = "Gate"
			gate.clip_text = true
			gate.visible = false
			gate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			gate.offset_left = 16.0
			gate.offset_right = -3.0
			gate.offset_top = -23.0
			gate.offset_bottom = -5.0
			b.add_child(gate)
			gate_labels[node.id] = gate
			list.add_child(b)
			node_buttons[node.id] = b
			col.append(b)
		columns.append(col)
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
	(ui["ranks"] as Label).text = "Ranks at %s xp" % " / ".join(thresholds)

func _style_node_button(b: Button, node: SkillNode) -> void:
	var st := status_of(node)
	var tail := "OWNED" if st == SkillRuntime.Status.OWNED else ("SOON" if st == SkillRuntime.Status.COMING or st == SkillRuntime.Status.PENDING else str(node.cost))
	b.text = "T%d   %s   %s" % [node.tier, node.display_name.to_upper(), tail]
	var color := INK
	var fill := Color(0.08, 0.06, 0.07, 0.3)
	var edge := Color(0.45, 0.32, 0.29, 0.35)
	var width := 1
	match st:
		SkillRuntime.Status.OWNED:
			color = EMBER
			fill = Color(0.3, 0.14, 0.11, 0.7)
			edge = EMBER
			width = 4
		SkillRuntime.Status.AVAILABLE:
			edge = GOLD
			width = 3
		SkillRuntime.Status.UNAFFORDABLE:
			color = MUTED
		_:
			color = DIM
	if node == selected:
		fill = fill.lerp(Color(0.5, 0.25, 0.2, 0.55), 0.6)
		edge = INK
		width = maxi(width, 3)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_font_size_override("font_size", 14)
	var gate_text := gate_line(node)
	var is_new := gate_text.begins_with("NEW")
	var gate := gate_labels[node.id] as Label
	gate.text = gate_text
	gate.visible = gate_text != ""
	gate.add_theme_color_override("font_color", GOLD if is_new else EMBER if st != SkillRuntime.Status.PENDING else MUTED)
	b.custom_minimum_size = Vector2(0, NODE_ROW_HEIGHT_GATED if gate_text != "" else NODE_ROW_HEIGHT)
	if is_new and node != selected:
		edge = GOLD
		width = 3
	var boxes: Array[StyleBoxFlat] = [
		AshUiTheme.style(fill, edge, width),
		AshUiTheme.style(Color(0.26, 0.13, 0.12, 0.75), EMBER, 3),
		AshUiTheme.style(Color(0.25, 0.12, 0.11, 0.6), EMBER, 3),
		AshUiTheme.style(Color(0.36, 0.16, 0.12, 0.9), EMBER, 4),
	]
	for box in boxes:
		if gate_text != "":
			box.content_margin_bottom = 24.0
			box.content_margin_top = 4.0
	b.add_theme_stylebox_override("normal", boxes[0])
	b.add_theme_stylebox_override("hover", boxes[1])
	b.add_theme_stylebox_override("focus", boxes[2])
	b.add_theme_stylebox_override("pressed", boxes[3])

func _refresh_detail() -> void:
	respec_button.disabled = profile.unlocked.is_empty()
	if selected == null:
		_detail_name.text = ""
		return
	var node := selected
	var st := status_of(node)
	_detail_name.text = node.display_name
	_detail_meta.text = "%s   TIER %d   %d CINDERS%s" % [String(node.style_name()).to_upper(), node.tier, node.cost, "" if node.weapon == &"" else "   %s only" % String(node.weapon).replace("_", " ")]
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
	_detail_effects.text = effects_text(node)
	_detail_needs.text = needs_text(node)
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
		buy_a_button.text = "BUY FORK A  -  %d" % node.cost if forked else "BUY  -  %d" % node.cost
		buy_b_button.text = "BUY FORK B  -  %d" % node.cost
		var can := buyable and not owned and st == SkillRuntime.Status.AVAILABLE
		buy_a_button.disabled = not can
		buy_b_button.disabled = not can
	if owned and not forked:
		buy_a_button.text = "OWNED"
		buy_a_button.disabled = true
	refund_button.text = "REFUND  +%d" % node.cost
	refund_button.disabled = not owned or profile.why_not_refund(node.id, tree) != ""
	if owned and refund_button.disabled:
		refund_button.text = "REFUND  (other nodes need it)"
	_wire_action_focus()

func _wire_action_focus() -> void:
	var live: Array[Button] = []
	for b in _action_buttons:
		if b.visible:
			live.append(b)
	var node_button: Button = node_buttons.get(selected.id) if selected != null else null
	for i in live.size():
		var b := live[i]
		b.focus_neighbor_top = b.get_path_to(live[maxi(i - 1, 0)])
		b.focus_neighbor_bottom = b.get_path_to(live[mini(i + 1, live.size() - 1)])
		b.focus_neighbor_right = b.get_path_to(b)
		b.focus_neighbor_left = b.get_path_to(node_button) if node_button != null else b.get_path_to(b)
	# Right from the last column reaches the panel.
	if not columns.is_empty() and not live.is_empty():
		for b: Button in columns[columns.size() - 1]:
			b.focus_neighbor_right = b.get_path_to(live[0])

# ------------------------------------------------------------------ text

static func effect_line(effect: SkillEffect) -> String:
	var field := String(effect.field).replace("_", " ")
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

## The second line of a node button: the Mastery reason with the missing xp, a NEW tag for a rank-gated node that the
## current rank opened and the player has not bought, or "". Owned nodes and Styles that are not enabled show nothing.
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
