extends SmokeBase
## Actual Skill Tree title route, selected-detail hierarchy, focus across gated/owned actions and logical viewport geometry.

func _settle(n: int = 6) -> void:
	for i: int in n:
		await process_frame

func _send(event: InputEvent) -> void:
	for down: bool in [true, false]:
		event.set("pressed", down)
		root.push_input(event, true)
		await process_frame
	await _settle()

func _key_ui(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	await _send(e)

func _pad(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	await _send(e)

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = MOUSE_BUTTON_LEFT
	await _send(e)

func _inside(c: Control) -> bool:
	return is_instance_valid(c) and c.is_visible_in_tree() and root.get_visible_rect().encloses(c.get_global_rect())

func _focus_enabled() -> bool:
	var b: Button = root.gui_get_focus_owner() as Button
	return _inside(b) and not b.disabled

func _eligible_path(source: Button, path: NodePath) -> bool:
	var dest: Button = source.get_node_or_null(path) as Button
	return is_instance_valid(dest) and dest.is_visible_in_tree() and not dest.disabled

func _run() -> void:
	IsolatedUserConfig.begin("skill_tree_readability")
	InputSettings.reset_to_defaults()
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720"})
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var progress := SkillProfile.new()
	progress.cinders = 10
	_check(progress.save() == OK, "isolated profile with exact root price")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(SkillProfile.config_path)
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle()
	var menu: Node = current_scene
	await _click(menu._skill_button)
	var screen: AshSkillTreeScreen = menu.skill_tree
	_check(screen.visible and screen.node_buttons.size() == 27 and _focus_enabled(), "actual Skills title keeps all 27 graph nodes and focused initial selection")
	var detail_scroll: ScrollContainer = screen._detail_scroll
	_check(not detail_scroll.is_ancestor_of(screen._detail_name)
		and not detail_scroll.is_ancestor_of(screen._detail_meta)
		and not detail_scroll.is_ancestor_of(screen._detail_status),
		"selected name, actual price and eligibility are fixed outside detail scrolling")
	_check(screen._detail_art.custom_minimum_size.x > AshSkillTreeScreen.NODE_ICON_SIZE
		and screen._detail_art.custom_minimum_size.x <= 100
		and screen._detail_art.get_global_rect().end.x <= screen._detail_name.get_global_rect().position.x + 2.0,
		"compact detail art beside the selected name leaves room for action information")
	_check(screen._detail_effects.get_theme_font_size("font_size") >= 14
		and screen._detail_needs.get_theme_font_size("font_size") >= 14,
		"requirements and actual effect values use readable secondary text")
	var legend: Control = screen.find_child("NodeStateLegend", true, false) as Control
	_check(_inside(legend), "the graph's status symbols have a visible legend")
	for style: SkillNode.Style in AshSkillTreeScreen.STYLE_ORDER:
		var desc: Label = screen.find_child("Role_%s" % SkillNode.STYLE_NAMES[style], true, false) as Label
		_check(_inside(desc) and not desc.text.is_empty(), "%s branch names its role visibly" % SkillNode.STYLE_NAMES[style])

	# Choose a locked two-prerequisite capstone. Selection is inspection only, not a purchase.
	var locked: Button = screen.node_buttons[&"edge_ruinous_chain"]
	locked.grab_focus()
	await _settle()
	_check(screen.selected.id == &"edge_ruinous_chain" and screen._detail_status.text.contains("RANK 3")
		and screen._detail_needs.text.contains("Air Appetite") and screen._detail_needs.text.contains("Charged Fist"),
		"locked selected node states exact missing rank and dependencies")
	_check(screen.refund_button.disabled and not screen.refund_button.text.contains("+"),
		"a locked unowned capstone advertises no refundable Cinders")
	var requirements: Control = screen.find_child("RequirementsSection", true, false) as Control
	var effects: Control = screen.find_child("EffectsSection", true, false) as Control
	_check(is_instance_valid(requirements) and is_instance_valid(effects) and requirements.get_global_rect().position.y < effects.get_global_rect().position.y,
		"requirements come before effects when inspecting a locked node")
	var header_before: Rect2 = screen._detail_name.get_global_rect()
	detail_scroll.scroll_vertical = 10000
	await _settle()
	_check(screen._detail_name.get_global_rect().is_equal_approx(header_before) and _inside(screen._detail_name)
		and _inside(screen._detail_status) and _inside(screen.buy_a_button), "scrolling detail never obscures the selected identity/state or purchase action")
	# No owned nodes: Pyre locked node cannot navigate into a disabled action or silently move focus away.
	var pyre_locked: Button = screen.columns[2].back()
	pyre_locked.grab_focus()
	await _settle()
	_check(screen.buy_a_button.disabled and screen.refund_button.disabled and screen.respec_button.disabled, "locked node has no eligible action in clean profile")
	_check(_eligible_path(pyre_locked, pyre_locked.focus_neighbor_right), "Right from fully gated node never targets disabled action")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == pyre_locked and _focus_enabled(), "pad Right remains on fully gated node")

	# Verify all actual node detail headers and graph hit targets remain inside all required logical sizes.
	for dims: Vector2i in [Vector2i(1024,576), Vector2i(1920,1080), Vector2i(1280,720)]:
		root.size = dims
		await _settle()
		var all_fit: bool = root.size == dims
		for node: SkillNode in screen.tree.nodes:
			var tile: Button = screen.node_buttons[node.id]
			tile.grab_focus()
			await _settle(2)
			all_fit = all_fit and _inside(tile) and _inside(screen._detail_name) and _inside(screen._detail_meta) and _inside(screen._detail_status) \
				and _inside(screen.buy_a_button) and _inside(screen.refund_button) and _inside(screen.respec_button) \
				and (not screen.buy_b_button.visible or _inside(screen.buy_b_button)) \
				and not screen._detail_status.get_global_rect().intersects(detail_scroll.get_global_rect())
		_check(all_fit, "%s all 27 selected details, tiles and action bounds" % dims)
	_check(FileAccess.get_file_as_bytes(SkillProfile.config_path) == before, "browse, focus, lock inspection and resize did not change saved progression")

	# Existing transaction still uses the exact authored Cinder price, with no duplicate cost on the action.
	var root_button: Button = screen.node_buttons[&"pyre_open_hand"]
	root_button.grab_focus()
	await _settle()
	_check(screen.profile.cinders == 10 and not screen.buy_a_button.disabled and screen._detail_meta.text.contains("10 CINDERS")
		and not screen.buy_a_button.text.contains("10"), "one price in pinned identity, simple available purchase action")
	_check(screen.refund_button.disabled and not screen.refund_button.text.contains("+"),
		"a buyable but not yet owned node advertises no refundable Cinders")
	await _key_ui(KEY_ENTER)
	_check(root.gui_get_focus_owner() == screen.buy_a_button and not screen.profile.is_unlocked(&"pyre_open_hand"), "keyboard Enter from node selects action without spending")
	await _pad(JOY_BUTTON_A)
	_check(screen.profile.is_unlocked(&"pyre_open_hand") and screen.profile.cinders == 0 and _focus_enabled(),
		"pad commits existing purchase exactly once and focus lands on an enabled action")
	_check(not screen.refund_button.disabled and screen.refund_button.text.contains("+7") and screen.refund_button.text.contains("70%"),
		"only the purchased leaf offers its actual seven-Cinder refund")
	_check(root.gui_get_focus_owner() == screen.refund_button or root.gui_get_focus_owner() == screen.respec_button,
		"owned nonfork state moves focus away from disabled Buy")
	await _pad(JOY_BUTTON_B)
	_check(screen.visible and root.gui_get_focus_owner() == root_button, "pad Back from action returns to selected node")
	locked.grab_focus()
	await _settle()
	_check(screen.selected.id == &"edge_ruinous_chain" and screen.refund_button.disabled and not screen.refund_button.text.contains("+"),
		"moving from an owned leaf clears its refund quote on the next unowned selection")
	await _key_ui(KEY_ESCAPE)
	_check(not screen.visible and root.gui_get_focus_owner() == menu._skill_button, "keyboard Back returns to title opener")
	IsolatedUserConfig.end()
	_finish("SKILL_TREE_READABILITY")
