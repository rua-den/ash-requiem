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
var _mastery_labels: Dictionary = {}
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
	var mastery := AshStatWidgets.label("", 12, MUTED)
	_mastery_labels[style] = mastery
	box.add_child(mastery)
	var list := VBoxContainer.new()
	list.name = "Nodes"
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 4)
	box.add_child(list)
	return box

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
			b.custom_minimum_size = Vector2(0, 38)
			b.focus_mode = Control.FOCUS_ALL
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.pressed.connect(_on_node_pressed.bind(node.id))
			b.focus_entered.connect(select.bind(node.id))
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
		var rank := profile.mastery_rank(style, tree)
		var xp := int(profile.mastery_xp.get(String(SkillNode.STYLE_NAMES[style]), 0))
		var next := "max" if rank >= tree.max_rank() else "%d / %d xp" % [xp, tree.mastery_xp_thresholds[rank]]
		(_mastery_labels[style] as Label).text = "Mastery rank %d / %d   %s" % [rank, tree.max_rank(), next]
	for id: StringName in node_buttons:
		_style_node_button(node_buttons[id], tree.find(id))
	_refresh_detail()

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
	b.add_theme_stylebox_override("normal", AshUiTheme.style(fill, edge, width))
	b.add_theme_stylebox_override("hover", AshUiTheme.style(Color(0.26, 0.13, 0.12, 0.75), EMBER, 3))
	b.add_theme_stylebox_override("focus", AshUiTheme.style(Color(0.25, 0.12, 0.11, 0.6), EMBER, 3))
	b.add_theme_stylebox_override("pressed", AshUiTheme.style(Color(0.36, 0.16, 0.12, 0.9), EMBER, 4))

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
	_detail_status.text = status_text
	_detail_status.add_theme_color_override("font_color", GOLD if st == SkillRuntime.Status.OWNED or st == SkillRuntime.Status.AVAILABLE else EMBER if st == SkillRuntime.Status.UNAFFORDABLE else MUTED)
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

func needs_text(node: SkillNode) -> String:
	var lines: PackedStringArray = []
	for req in node.requires:
		var other := tree.find(req)
		lines.append("Requires %s%s" % [other.display_name if other != null else String(req), "" if not profile.is_unlocked(req) else "   (owned)"])
	if node.mastery_rank_required > 0:
		var have := profile.mastery_rank(node.style, tree)
		lines.append("Needs %s mastery rank %d%s" % [node.style_name(), node.mastery_rank_required, "   (reached)" if have >= node.mastery_rank_required else "   (rank %d now)" % have])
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
