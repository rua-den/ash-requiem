extends SceneTree

# Skill tree S2/S3: the screen opens from the main menu (flag on), shows three Style columns, buys / forks / refunds /
# respecs Pyre, Vigil and Edge nodes through SkillProfile, refuses pending nodes, navigates by focus, persists, and
# SkillRuntime applies only enabled Styles (and nothing while the flag is off or in Training).
#   godot --headless --path . --script res://tests/playtest/skill_tree_ui_smoke.gd

const PROFILE_PATH := "user://skill_tree_ui_smoke_profile.cfg"

var _fails := 0
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_fails += 1
		print("SKILL_TREE_UI_SMOKE FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _action_event(action_name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = true
	return event

func _wipe() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH))

## The shipped tree, with every Pyre pending marker cleared so the whole branch is buyable in the test.
func _open_tree() -> SkillTree:
	var copy := SkillTree.shared().duplicate(true) as SkillTree
	for node in copy.nodes_of_style(SkillNode.Style.PYRE):
		node.pending_field = false
		for variant in node.all_variants():
			for effect: SkillEffect in variant:
				effect.pending_field = false
	return copy

## Every skill shows its own region of a painted sheet, on its node and in the detail panel.
func _check_paintings(screen: AshSkillTreeScreen, tree: SkillTree) -> void:
	var seen: Dictionary = {}
	for node in tree.nodes:
		var art := (screen.node_buttons[node.id] as Button).get_node("Illustration") as AshSkillIllustration
		var painting := art.painting
		_check(painting != null and painting.atlas != null, "%s shows a painting" % node.id)
		if painting == null or painting.atlas == null:
			continue
		var region := painting.region
		_check(region.has_area() and Rect2(Vector2.ZERO, painting.atlas.get_size()).encloses(region), "%s region lies inside its sheet" % node.id)
		var key := "%s %s" % [painting.atlas.get_instance_id(), region]
		for other: String in seen:
			var at: Array = seen[other]
			_check(at[0] != painting.atlas or not (at[1] as Rect2).intersects(region), "%s region does not overlap %s" % [node.id, other])
		_check(not seen.values().has([painting.atlas, region]), "%s region is its own (%s)" % [node.id, key])
		seen[String(node.id)] = [painting.atlas, region]
		screen.select(node.id)
		var detail := screen._detail_art.painting
		_check(detail != null and detail.atlas == painting.atlas and detail.region == region, "%s: detail shows the node's painting" % node.id)
	_check(seen.size() == 27, "27 distinct paintings")

## With the sheets absent the nodes and the detail panel draw the vector art instead.
func _check_fallback(screen: AshSkillTreeScreen, profile: SkillProfile, tree: SkillTree) -> void:
	var shipped := AshSkillIllustration.sheet_paths.duplicate()
	for style in AshSkillIllustration.sheet_paths:
		AshSkillIllustration.sheet_paths[style] = "res://game/ui/skill_tree/art/no_such_sheet.png"
	screen.open(profile, tree)
	await _frames(3)
	for node in tree.nodes:
		var art := (screen.node_buttons[node.id] as Button).get_node("Illustration") as AshSkillIllustration
		_check(art.painting == null and AshSkillIllustration.has_picture(art.skill_id), "%s falls back to vector art" % node.id)
	_check(screen._detail_art.painting == null and AshSkillIllustration.has_picture(screen._detail_art.skill_id), "detail falls back to vector art")
	AshSkillIllustration.sheet_paths = shipped
	screen.open(profile, tree)
	await _frames(3)

## Every skill in the shipped data has a picture of its own, made of drawable shapes; an unknown id has none.
func _check_pictures(tree: SkillTree) -> void:
	var seen: Dictionary = {}
	for node in tree.nodes:
		var shapes := AshSkillIllustration.shapes_for(node.id)
		_check(AshSkillIllustration.has_picture(node.id) and shapes.size() >= 4, "%s has a picture" % node.id)
		var key := str(shapes)
		_check(not seen.has(key), "%s picture differs from %s" % [node.id, seen.get(key, "")])
		seen[key] = node.id
		var broken := 0
		for shape in shapes:
			var points: PackedVector2Array = shape["points"]
			if float(shape["width"]) <= 0.0 and Geometry2D.triangulate_polygon(points).is_empty():
				broken += 1
		_check(broken == 0, "%s: every filled shape triangulates (%d broken)" % [node.id, broken])
	_check(seen.size() == 27, "27 distinct pictures")
	_check(not AshSkillIllustration.has_picture(&"no_such_skill") and AshSkillIllustration.shapes_for(&"no_such_skill").is_empty(), "unknown id has no picture (glyph fallback)")

func _run() -> void:
	IsolatedUserConfig.begin("skill_tree_ui_smoke")
	SkillProfile.config_path = PROFILE_PATH
	_wipe()
	PlaytestSession.intro_seen = true

	var menu: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(3)
	var button: Button = null
	for b: Button in menu.buttons:
		if b.text == "SKILL TREE":
			button = b
	_check(button != null and menu.buttons.size() == 9, "SKILL TREE and Campaign coexist in the nine-button menu")
	_check(menu.buttons.filter(func(b: Button) -> bool: return b.text == "TRAINING").is_empty(), "no separate Training button")
	_check(menu.buttons.find(button) == menu.buttons.find(menu._armory_button) + 1, "SKILL TREE sits right after ARMORY")

	var tree := _open_tree()
	var screen: AshSkillTreeScreen = menu.skill_tree
	button.pressed.emit()
	await _frames(2)
	_check(screen.visible and not menu._box.visible, "screen opens, menu column hidden")
	# Re-open with an injected profile and tree.
	var profile := SkillProfile.new()
	profile.cinders = 500
	screen.open(profile, tree)
	await _frames(3)
	_check(screen.columns.size() == 3, "three Style columns")
	for c in 3:
		_check(screen.columns[c].size() == 9, "column %d has 9 nodes" % c)
		var graph_style: SkillNode.Style = [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE][c]
		var graph: Control = screen.graph_canvases[graph_style]
		_check(graph.name == "PrerequisiteGraph" and graph.graph_positions.size() == 9, "column %d has a graph canvas and tier positions" % c)
		var graph_node: SkillNode = tree.nodes_of_style(graph_style)[0]
		_check(graph.graph_positions.has(graph_node.id), "column %d exposes root sigil position" % c)
		var row_nodes: Array[SkillNode] = []
		for candidate: SkillNode in tree.nodes_of_style(graph_style):
			if candidate.tier == 2:
				row_nodes.append(candidate)
		var first_button: Button = screen.node_buttons[row_nodes[0].id]
		var second_button: Button = screen.node_buttons[row_nodes[1].id]
		_check(not first_button.get_global_rect().intersects(second_button.get_global_rect()), "column %d fork tiles do not overlap (%s / %s)" % [c, first_button.position, second_button.position])
		_check(first_button.size == Vector2(AshSkillTreeScreen.NODE_WIDTH, AshSkillTreeScreen.NODE_HEIGHT), "column %d uses the readable tile size" % c)
		for linked: SkillNode in tree.nodes_of_style(graph_style):
			for req: StringName in linked.requires:
				_check(graph.graph_positions.has(req), "graph line endpoint exists for %s -> %s" % [req, linked.id])
				var start: Vector2 = graph.graph_positions[req] + Vector2(AshSkillTreeScreen.NODE_WIDTH * 0.5, AshSkillTreeScreen.NODE_HEIGHT)
				var end: Vector2 = graph.graph_positions[linked.id] + Vector2(AshSkillTreeScreen.NODE_WIDTH * 0.5, 0.0)
				_check(end.y - start.y >= 14.0 and start.y < end.y, "graph link %s -> %s has a visible corridor" % [req, linked.id])
				_check(start.x >= 0.0 and start.x <= graph.size.x and end.x >= 0.0 and end.x <= graph.size.x, "graph link %s -> %s stays in branch bounds" % [req, linked.id])
	_check(screen.cinder_label.text == "CINDERS  500", "Cinder balance shown")
	_check(screen.selected != null and screen.selected.style == SkillNode.Style.PYRE, "opens on a Pyre node")
	_check_pictures(tree)
	await _check_fallback(screen, profile, tree)
	_check_paintings(screen, tree)
	screen.select(&"pyre_open_hand")
	for node in tree.nodes:
		var button_: Button = screen.node_buttons[node.id]
		var glyph := button_.get_node_or_null("Illustration") as AshSkillIllustration
		_check(glyph != null and glyph.skill_id == node.id and glyph.branch == node.style, "%s shows its own picture" % node.id)
		_check(glyph != null and glyph.kind == AshSkillTreeScreen.STYLE_ICONS[node.style], "%s falls back to the style glyph" % node.id)
		_check(button_.text.is_empty() and button_.get_child_count() == 1, "%s remains icon-only" % node.id)
		_check(button_.accessibility_name == node.display_name and button_.tooltip_text.begins_with(node.display_name + "\n"),
			"%s remains named for assistive tools and hover" % node.id)
		_check(glyph != null and button_.focus_mode == Control.FOCUS_ALL and glyph.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"%s keeps keyboard focus and the full mouse hit target" % node.id)
		_check(glyph != null and (glyph.position + glyph.size * .5).is_equal_approx(button_.size * .5), "%s glyph centered" % node.id)
	screen.select(&"edge_ruinous_chain")
	_check(screen._detail_art.skill_id == &"edge_ruinous_chain" and screen._detail_art.kind == &"sword", "detail picture follows Edge selection")
	_check(screen._detail_art.custom_minimum_size.x > AshSkillTreeScreen.NODE_ICON_SIZE and not screen._detail_art.dimmed, "detail picture is larger and never dimmed")
	_check((screen.node_buttons[&"edge_ruinous_chain"].get_node("Illustration") as AshSkillIllustration).dimmed == false, "selected locked node keeps full colour")
	_check((screen.node_buttons[&"edge_air_appetite"].get_node("Illustration") as AshSkillIllustration).dimmed, "locked node picture is dimmed")
	screen.select(&"vigil_thin_margin")
	_check(screen._detail_art.skill_id == &"vigil_thin_margin" and screen._detail_art.kind == &"shield", "detail picture follows Vigil selection")
	_check(screen._detail_scroll.scroll_vertical == 0, "selected detail scroll starts at portrait")
	var viewport_size := screen.get_viewport_rect().size
	for action: Button in [screen.buy_a_button, screen.buy_b_button, screen.refund_button, screen.respec_button]:
		if action.visible:
			_check(action.get_global_rect().end.y <= viewport_size.y and action.get_global_rect().position.y >= 0.0, "%s stays inside default viewport" % action.name)

	# --- Edge is enabled since S4: its root is buyable, a pending Edge node is not
	var edge_root: SkillNode = tree.nodes_of_style(SkillNode.Style.EDGE)[0]
	for node in tree.nodes_of_style(SkillNode.Style.EDGE):
		if node.tier == 1:
			edge_root = node
	_check(screen.status_of(edge_root) == SkillRuntime.Status.AVAILABLE, "%s root is AVAILABLE" % edge_root.id)
	screen.select(edge_root.id)
	_check(not screen.buy_a_button.disabled, "%s: buy enabled" % edge_root.id)
	_check((screen.node_buttons[edge_root.id] as Button).accessibility_description.begins_with("READY TO BUY"), "available Edge icon exposes its state")
	for style in [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]:
		_check(SkillRuntime.ENABLED_STYLES.has(style), "style %d enabled" % style)
	var edge_pending := tree.find(&"edge_air_appetite")
	edge_pending.pending_field = true
	var pending_profile_cinders := profile.cinders
	_check(screen.status_of(edge_pending) == SkillRuntime.Status.PENDING and not SkillRuntime.is_buyable_kind(edge_pending), "pending Edge node stays PENDING")
	_check(screen.buy_a_button.disabled == false, "buy button follows the selected (root) node")
	screen.select(edge_pending.id)
	_check(screen.buy_a_button.disabled and screen.buy() != "" and not profile.is_unlocked(edge_pending.id) and profile.cinders == pending_profile_cinders, "pending Edge node refuses a buy")
	edge_pending.pending_field = false

	# --- effects on a per-level array name the level (Steady Draw: A = level 3, B = level 2)
	var draw := tree.find(&"edge_steady_draw")
	var draw_a := AshSkillTreeScreen.variant_text(draw.fork_a)
	var draw_b := AshSkillTreeScreen.variant_text(draw.fork_b)
	_check(draw_a != draw_b and draw_a.contains("level 3") and draw_b.contains("level 2"), "Steady Draw forks read differently: %s / %s" % [draw_a, draw_b])
	for node: SkillNode in tree.nodes:
		for effect: SkillEffect in node.effects + node.fork_a + node.fork_b:
			if effect.index >= 0:
				_check(AshSkillTreeScreen.effect_line(effect).contains("level %d " % (effect.index + 1)), "%s names the level it changes: %s" % [node.id, AshSkillTreeScreen.effect_line(effect)])

	# --- Pyre buy / fork / refund
	screen.select(&"pyre_quicker_rite")
	_check(screen.status_of(tree.find(&"pyre_quicker_rite")) == SkillRuntime.Status.LOCKED, "Quicker Rite locked without Open Hand")
	_check(screen.buy(&"a") != "" and profile.cinders == 500, "locked node refuses")
	screen.select(&"pyre_open_hand")
	_check(screen.status_of(tree.find(&"pyre_open_hand")) == SkillRuntime.Status.AVAILABLE, "Open Hand available")
	_check(not screen.buy_a_button.disabled, "buy enabled")
	_check(screen.buy() == "" and profile.is_unlocked(&"pyre_open_hand") and profile.cinders == 490, "Open Hand bought for 10")
	_check(screen.cinder_label.text == "CINDERS  490", "balance updates")
	_check(SkillProfile.load_profile(PROFILE_PATH, tree).is_unlocked(&"pyre_open_hand"), "purchase persisted to disk")
	_check(screen.refund_button.disabled == false, "refund enabled for a leaf")
	screen.select(&"pyre_quicker_rite")
	_check(screen.buy(&"") != "" and not profile.is_unlocked(&"pyre_quicker_rite"), "forked node needs a fork choice")
	_check(screen.buy(&"b") == "" and profile.fork_of(&"pyre_quicker_rite") == &"b" and profile.cinders == 470, "Quicker Rite fork B")
	_check(screen.buy(&"a") == "" and profile.fork_of(&"pyre_quicker_rite") == &"a" and profile.cinders == 470, "switching fork is free")
	screen.select(&"pyre_open_hand")
	_check(screen.refund_button.disabled and screen.refund_selected() != "" and profile.is_unlocked(&"pyre_open_hand"), "Open Hand cannot be refunded while Quicker Rite needs it")
	screen.select(&"pyre_quicker_rite")
	_check(screen.refund_button.text == "REFUND  +14  (70%)", "the button names what a refund returns: %s" % screen.refund_button.text)
	_check(screen.refund_selected() == "" and not profile.is_unlocked(&"pyre_quicker_rite") and profile.cinders == 484, "refund returns 70% of the cost")

	# --- Mastery gate and affordability
	var hold := tree.find(&"pyre_greater_hold")
	profile.unlocked = {"pyre_open_hand": "", "pyre_quicker_rite": "a", "pyre_grave_harvest": "a", "pyre_richer_souls": "a", "pyre_slow_embers": "a"}
	screen.refresh()
	_check(screen.status_of(hold) == SkillRuntime.Status.LOCKED, "Greater Hold locked behind Pyre mastery rank 1")
	profile.mastery_xp["pyre"] = 100
	profile.cinders = 10
	screen.refresh()
	_check(screen.status_of(hold) == SkillRuntime.Status.UNAFFORDABLE, "Greater Hold unaffordable at 10 Cinders")
	profile.cinders = 50
	screen.refresh()
	_check(screen.status_of(hold) == SkillRuntime.Status.AVAILABLE, "Greater Hold available with rank 1 and 50 Cinders")

	# --- Mastery panel: values match the profile at ranks 0-3, reason lines and NEW tags follow, nothing is written
	profile.unlocked = {}
	profile.cinders = 500
	var disk_before := FileAccess.get_md5(PROFILE_PATH)
	var cases: Array = [[0, 0.0, 0.0], [99, 0.0, 99.0 / 100.0], [100, 1.0, 0.0], [200, 1.0, 100.0 / 200.0], [300, 2.0, 0.0], [749, 2.0, 449.0 / 450.0], [750, 3.0, 1.0], [99999, 3.0, 1.0]]
	for style in [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]:
		var key := String(SkillNode.STYLE_NAMES[style])
		var upper := key.to_upper()
		var ui: Dictionary = screen.mastery_ui[style]
		for c: Array in cases:
			var xp: int = c[0]
			var rank := int(c[1])
			profile.mastery_xp = {key: xp}
			var before_xp := profile.mastery_xp.duplicate()
			screen.refresh()
			var tag := "%s xp %d" % [key, xp]
			_check(profile.mastery_rank(style, tree) == rank, "%s: profile rank %d" % [tag, rank])
			_check((ui["rank"] as Label).text == "RANK %d / 3" % rank, "%s: panel reads RANK %d / 3" % [tag, rank])
			_check(absf((ui["bar"] as ProgressBar).value - float(c[2])) < 0.001, "%s: bar fill %.3f" % [tag, float(c[2])])
			var xp_text := (ui["xp"] as Label).text
			if rank >= 3:
				_check(xp_text.contains("MAX RANK") and xp_text.begins_with("%d xp" % xp), "%s: max rank text" % tag)
			else:
				_check(xp_text.begins_with("%d / %d xp" % [xp, tree.mastery_xp_thresholds[rank]]) and xp_text.ends_with("to rank %d" % (rank + 1)), "%s: xp toward next rank" % tag)
			_check((ui["panel"] as PanelContainer).tooltip_text.contains("Ranks at 100 / 300 / 750 xp"), "%s: thresholds listed in the tooltip" % tag)
			_check(profile.mastery_xp == before_xp, "%s: refresh leaves xp alone" % tag)
			# Skill art is always text-free. Rank reasons move to hover/accessibility; a new rank has a shape.
			var graph: AshSkillTreeScreen.SkillGraph = screen.graph_canvases[style]
			for node in tree.nodes_of_style(style):
				var tile: Button = screen.node_buttons[node.id]
				var gate := screen.gate_line(node)
				if node.mastery_rank_required <= 0:
					_check(gate.is_empty() and not graph.graph_new.has(node.id), "%s %s: ungated icon has no new marker" % [tag, node.id])
					continue
				if rank < node.mastery_rank_required:
					var missing: int = tree.mastery_xp_thresholds[node.mastery_rank_required - 1] - xp
					var reason := "Needs %s Mastery rank %d, %d xp more" % [upper, node.mastery_rank_required, missing]
					_check(tile.tooltip_text.ends_with(reason) and tile.accessibility_description.ends_with(reason),
						"%s %s: full gate reason on hover and accessibility" % [tag, node.id])
					_check(screen.status_of(node) == SkillRuntime.Status.LOCKED and not graph.graph_new.has(node.id), "%s %s: locked, no new marker" % [tag, node.id])
				else:
					_check(graph.graph_new.has(node.id) and gate.begins_with("NEW") and tile.tooltip_text.ends_with(gate),
						"%s %s: new rank gets a non-text marker and hover detail" % [tag, node.id])
					_check(AshSkillTreeScreen.mastery_gate_reason(node, profile, tree) == "", "%s %s: no Mastery reason once the rank is reached" % [tag, node.id])
	# Detail panel states the reason and the missing xp for the selected locked node.
	profile.mastery_xp = {"edge": 250}
	screen.select(&"edge_air_appetite")
	screen.refresh()
	_check(screen._detail_status.text == "NEEDS EDGE MASTERY RANK 2", "detail status names the Mastery rank")
	_check(screen._detail_needs.text.contains("EDGE Mastery is rank 1 now, 50 more xp for rank 2"), "detail needs line shows the missing xp")
	# Owned and bought nodes lose the tag; a rank seen before suppresses NEW; the rest of the tree stays untagged.
	profile.mastery_xp = {"edge": 650}
	var variety := tree.find(&"edge_variety_edge")
	screen.refresh()
	_check(screen.gate_line(variety).begins_with("NEW"), "Variety Edge tagged NEW at rank 2")
	screen.seen_ranks = {SkillNode.Style.EDGE: 1}
	screen.refresh()
	_check(screen.gate_line(variety) == "" and screen.gate_line(tree.find(&"edge_air_appetite")).begins_with("NEW"), "seen rank 1: only rank 2 nodes stay NEW")
	screen.seen_ranks = {}
	profile.unlocked = {"edge_honed_edge": "", "edge_opener_haste": "a", "edge_twin_cadence": "a", "edge_variety_edge": "a"}
	screen.refresh()
	_check(screen.gate_line(variety) == "", "owned node carries no tag")
	# Disabled Styles show no reason lines.
	var rank_one_view := AshSkillTreeScreen.mastery_view(SkillNode.Style.PYRE, profile, tree)
	_check(int(rank_one_view["rank"]) == 0 and int(rank_one_view["next"]) == 100 and int(rank_one_view["max_rank"]) == 3, "mastery_view reads the profile")
	# Nothing above wrote to the profile file or its Cinders / nodes / xp.
	_check(FileAccess.get_md5(PROFILE_PATH) == disk_before, "Mastery UI never writes the profile file")
	_check(profile.cinders == 500 and profile.presets.is_empty(), "Mastery UI leaves Cinders and presets alone")
	profile.mastery_xp = {"pyre": 100}
	profile.unlocked = {"pyre_open_hand": "", "pyre_quicker_rite": "a", "pyre_grave_harvest": "a", "pyre_richer_souls": "a", "pyre_slow_embers": "a"}
	profile.cinders = 50
	screen.refresh()

	# --- pending nodes stay excluded (real tree)
	var real := SkillTree.shared()
	var checked_pending := 0
	for node in real.nodes_of_style(SkillNode.Style.PYRE):
		if node.pending_field or node.any_pending():
			checked_pending += 1
			_check(not SkillRuntime.is_buyable_kind(node), "%s pending: not buyable" % node.id)
	print("PENDING_PYRE_NODES ", checked_pending)

	# --- Vigil: cost, prerequisites, fork numbers, buy chain, refund, respec
	var vigil_root := tree.find(&"vigil_steady_guard")
	var vigil_fork := tree.find(&"vigil_thin_margin")
	profile.cinders = 1000
	profile.unlocked = {}
	profile.mastery_xp = {}
	screen.refresh()
	screen.select(vigil_root.id)
	_check(screen.status_of(vigil_root) == SkillRuntime.Status.AVAILABLE and not screen.buy_a_button.disabled, "Steady Guard available")
	_check(screen._detail_meta.text.contains("VIGIL") and screen._detail_meta.text.contains("10 CINDERS"), "Vigil detail shows style and cost")
	_check((screen.node_buttons[vigil_root.id] as Button).text.is_empty() and screen._detail_meta.text.contains("10 CINDERS"),
		"Vigil cost is readable in the detail pane without repeating it on the icon")
	screen.select(vigil_fork.id)
	_check(screen.status_of(vigil_fork) == SkillRuntime.Status.LOCKED and screen.buy_a_button.disabled and screen.buy_b_button.disabled, "Thin Margin locked without Steady Guard")
	_check(screen._detail_needs.text.contains("Requires Steady Guard"), "prerequisite listed")
	_check(screen._detail_effects.text.contains("Fork A:  perfect guard ticks +1") and screen._detail_effects.text.contains("Fork B:  dodge invuln ticks +1"), "fork A / B numbers listed")
	_check(screen.buy(&"a") != "" and profile.cinders == 1000, "locked Vigil node refuses")
	screen.select(vigil_root.id)
	_check(screen.buy() == "" and profile.is_unlocked(vigil_root.id) and profile.cinders == 990, "Steady Guard bought for 10")
	screen.select(vigil_fork.id)
	_check(screen.buy(&"") != "" and not profile.is_unlocked(vigil_fork.id), "Vigil fork node needs a fork choice")
	_check(screen.buy(&"b") == "" and profile.fork_of(vigil_fork.id) == &"b" and profile.cinders == 970, "Thin Margin fork B for 20")
	_check(screen.buy(&"a") == "" and profile.fork_of(vigil_fork.id) == &"a" and profile.cinders == 970, "Vigil fork switch is free")
	_check(screen.buy_a_button.disabled and not screen.buy_b_button.disabled, "active fork button disabled")
	screen.select(vigil_root.id)
	_check(screen.refund_button.disabled and screen.refund_selected() != "" and profile.is_unlocked(vigil_root.id), "Steady Guard held by Thin Margin")
	screen.select(vigil_fork.id)
	_check(screen.refund_selected() == "" and not profile.is_unlocked(vigil_fork.id) and profile.cinders == 984, "Vigil refund returns 70%")
	_check(SkillProfile.load_profile(PROFILE_PATH, tree).is_unlocked(vigil_root.id), "Vigil purchase persisted")
	# Full chain to the capstone (Mastery gates need rank 3).
	profile.mastery_xp["vigil"] = 100000
	profile.cinders = 1000
	for id: StringName in [&"vigil_thin_margin", &"vigil_ember_skin", &"vigil_reach_of_resolve", &"vigil_chip_ward", &"vigil_longer_breath", &"vigil_deflect_echo", &"vigil_last_stand", &"vigil_unbroken_vow"]:
		var node := tree.find(id)
		screen.select(id)
		_check(screen.status_of(node) == SkillRuntime.Status.AVAILABLE, "%s available in chain" % id)
		_check(screen.buy(&"a" if node.has_fork() else &"") == "" and profile.is_unlocked(id), "%s bought in chain" % id)
	_check(profile.cinders == 1000 - (20 + 20 + 35 + 35 + 50 + 70 + 70 + 120), "chain cost summed")
	_check(screen.status_of(tree.find(&"vigil_unbroken_vow")) == SkillRuntime.Status.OWNED, "capstone owned")
	profile.cinders = 0
	screen.refresh()
	_check(not screen.respec_button.disabled, "respec enabled with Vigil nodes")
	screen.respec_button.pressed.emit()
	_check(profile.unlocked.size() == 9 and screen.respec_button.text == "CONFIRM: REFUND ALL  +300", "Vigil respec first press only arms: %s" % screen.respec_button.text)
	screen.respec_button.pressed.emit()
	_check(profile.unlocked.is_empty() and profile.cinders == 7 + 14 + 14 + 24 + 24 + 35 + 49 + 49 + 84, "Vigil respec refunds 70% node by node")
	# Pending nodes stay "soon" and are not buyable (marked on a copy so the check does not depend on shipped data).
	var pending_node := tree.find(&"vigil_last_stand")
	pending_node.pending_field = true
	profile.cinders = 1000
	profile.unlocked = {"vigil_steady_guard": "", "vigil_thin_margin": "a", "vigil_ember_skin": "a", "vigil_reach_of_resolve": "a", "vigil_chip_ward": "a", "vigil_longer_breath": "a"}
	profile.mastery_xp["vigil"] = 100000
	screen.select(pending_node.id)
	_check(screen.status_of(pending_node) == SkillRuntime.Status.PENDING and not SkillRuntime.is_buyable_kind(pending_node), "pending Vigil node is PENDING")
	_check(screen.buy_a_button.disabled and screen.buy() != "" and not profile.is_unlocked(pending_node.id) and profile.cinders == 1000, "pending Vigil node refuses a buy")
	_check((screen.node_buttons[pending_node.id] as Button).tooltip_text.contains("NOT YET")
		and screen._detail_status.text.contains("NOT YET"), "pending Vigil icon exposes its state through hover and details")
	pending_node.pending_field = false
	for node in tree.nodes_of_style(SkillNode.Style.VIGIL):
		node.pending_field = true
	screen.refresh()
	var any_buyable := false
	for node in tree.nodes_of_style(SkillNode.Style.VIGIL):
		any_buyable = any_buyable or SkillRuntime.is_buyable_kind(node)
	_check(not any_buyable, "all-pending Vigil branch has nothing buyable")
	for node in tree.nodes_of_style(SkillNode.Style.VIGIL):
		node.pending_field = false
	var real_vigil_pending := 0
	for node in SkillTree.shared().nodes_of_style(SkillNode.Style.VIGIL):
		if node.pending_field or node.any_pending():
			real_vigil_pending += 1
			_check(not SkillRuntime.is_buyable_kind(node), "%s pending: not buyable" % node.id)
	print("PENDING_VIGIL_NODES ", real_vigil_pending)

	# --- respec needs a second press
	profile.cinders = 0
	profile.unlocked = {"pyre_open_hand": "", "pyre_quicker_rite": "a"}
	screen.refresh()
	screen.respec_button.pressed.emit()
	_check(profile.unlocked.size() == 2 and screen.respec_button.text.begins_with("CONFIRM"), "first respec press only arms")
	screen.respec_button.pressed.emit()
	_check(profile.unlocked.is_empty() and profile.cinders == 21, "second press refunds 70% (+7 +14)")

	# A click outside the centered art still reaches the full-width icon tile and shows its details.
	var locked_tile: Button = screen.node_buttons[&"edge_ruinous_chain"]
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = locked_tile.get_global_rect().position + Vector2(7, 26)
		click.global_position = click.position
		click.pressed = down
		root.push_input(click, true)
		await _frames(1)
	_check(screen.selected.id == &"edge_ruinous_chain" and screen._detail_name.text == screen.selected.display_name,
		"click in the tile's side margin selects that icon and shows its name at right")

	# --- keyboard / gamepad focus
	screen.select(&"pyre_open_hand")
	await _frames(1)
	var open_hand_button: Button = screen.node_buttons[&"pyre_open_hand"]
	open_hand_button.grab_focus()
	await _frames(1)
	_check(root.gui_get_focus_owner() == open_hand_button, "node button holds focus")
	var left: Button = open_hand_button.get_node(open_hand_button.focus_neighbor_left)
	_check(left == screen.columns[1][0], "Left reaches the Vigil column, same row")
	_check(screen.columns[0][0].get_node(screen.columns[0][0].focus_neighbor_right) == screen.columns[1][0], "Right from Edge reaches Vigil")
	var down: Button = open_hand_button.get_node(open_hand_button.focus_neighbor_bottom)
	_check(down == screen.columns[2][1], "Down moves to the next row")
	var up: Button = open_hand_button.get_node(open_hand_button.focus_neighbor_top)
	_check(up == screen.columns[2][8], "Up from the first row wraps to the last")
	var panel_target: Button = open_hand_button.get_node(open_hand_button.focus_neighbor_right)
	_check(panel_target == screen.buy_a_button, "Right from Pyre reaches the action panel")
	var vigil_button: Button = screen.columns[1][0]
	_check(vigil_button.get_node(vigil_button.focus_neighbor_right) == screen.columns[2][0] and vigil_button.get_node(vigil_button.focus_neighbor_left) == screen.columns[0][0], "Vigil row 0 reaches Edge (Left) and Pyre (Right)")
	var key := InputEventKey.new()
	key.keycode = KEY_LEFT
	key.physical_keycode = KEY_LEFT
	key.pressed = true
	root.push_input(key, true)
	await _frames(1)
	_check(root.gui_get_focus_owner() == vigil_button and screen.selected.style == SkillNode.Style.VIGIL,
		"keyboard Left selects the matching icon in Vigil")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_RIGHT
	pad.pressed = true
	root.push_input(pad, true)
	await _frames(1)
	_check(root.gui_get_focus_owner() == open_hand_button and screen._detail_name.text == "Open Hand",
		"gamepad Right returns focus to the Pyre icon and updates the detail pane")
	open_hand_button.pressed.emit()
	await _frames(1)
	_check(root.gui_get_focus_owner() == screen.buy_a_button, "Accept moves focus to the buy action")
	screen.buy_a_button.pressed.emit()
	_check(profile.is_unlocked(&"pyre_open_hand"), "pressing the focused buy button buys")
	screen._input(_action_event("ui_cancel"))
	await _frames(1)
	_check(screen.visible and root.gui_get_focus_owner() == open_hand_button, "Cancel returns focus to the node first")

	# --- closing returns to the menu
	screen._input(_action_event("ui_cancel"))
	await _frames(2)
	_check(not screen.visible and menu._box.visible, "Cancel closes the screen, menu returns")
	_check(root.gui_get_focus_owner() == button, "focus returns to SKILL TREE")

	# --- runtime application: every enabled Style, flag and mode aware
	var rt := SkillProfile.new()
	rt.unlocked = {"pyre_pressure_reward": "", "edge_honed_edge": "", "vigil_steady_guard": ""}
	SkillRuntime.profile = rt
	var style_in := StyleConfig.new()
	var style_out := SkillRuntime.style_config(style_in)
	_check(style_out != style_in and absf(style_out.pressure_cap - (style_in.pressure_cap + 0.05)) < 0.0001, "flag on: Pressure Reward applied to a duplicate")
	_check(absf(style_in.pressure_cap - 0.40) < 0.0001, "input resource not mutated")
	var char_def := load("res://game/characters/data/warden.tres") as CharacterDef
	var applied := SkillApplier.apply(SkillRuntime.enabled_only(rt), [], {&"character": char_def})
	_check(is_equal_approx((applied[&"character"] as CharacterDef).damage_mult, char_def.damage_mult + 0.07), "Honed Edge and Pressure Reward reach the runtime profile (damage +4% and +3%)")
	var filtered := SkillRuntime.enabled_only(rt)
	_check(filtered.is_unlocked(&"vigil_steady_guard") and filtered.is_unlocked(&"pyre_pressure_reward") and filtered.is_unlocked(&"edge_honed_edge"), "runtime profile keeps Edge, Vigil and Pyre")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(SkillRuntime.style_config(style_in) == style_in, "Training ignores the tree")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	SkillRuntime.profile = SkillProfile.new()
	_check(SkillRuntime.style_config(style_in) == style_in, "an empty earned profile keeps base tuning")

	SkillRuntime.profile = null
	_wipe()
	menu.queue_free()
	await _frames(2)
	IsolatedUserConfig.end()
	print("SKILL_TREE_UI_SMOKE %s checks=%d fails=%d" % ["FAILED" if _fails > 0 else "OK", _checks, _fails])
	quit(1 if _fails > 0 else 0)
