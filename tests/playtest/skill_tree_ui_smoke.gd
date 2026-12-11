extends SceneTree

# Skill tree S2: Pyre screen opens from the main menu (flag on), shows three Style columns, buys / forks / refunds /
# respecs Pyre nodes through SkillProfile, refuses Edge / Vigil / pending nodes, navigates by focus, persists, and
# SkillRuntime applies only Pyre effects (and nothing while the flag is off or in Training).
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

func _run() -> void:
	IsolatedUserConfig.begin("skill_tree_ui_smoke")
	SkillProfile.config_path = PROFILE_PATH
	_wipe()
	PlaytestSession.intro_seen = true

	# --- flag off: the menu is unchanged and applying is a no-op
	_check(not SkillTreeFlags.enabled, "flag off by default")
	var plain_menu: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(plain_menu)
	await _frames(2)
	_check(plain_menu.buttons.size() == 6 and plain_menu.skill_tree == null, "flag off: no SKILL TREE button")
	plain_menu.queue_free()
	await _frames(2)
	var base_style := StyleConfig.new()
	_check(SkillRuntime.style_config(base_style) == base_style, "flag off: style config returned untouched")

	# --- flag on: menu hook
	SkillTreeFlags.enabled = true
	var menu: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(3)
	var button: Button = null
	for b: Button in menu.buttons:
		if b.text == "SKILL TREE":
			button = b
	_check(button != null and menu.buttons.size() == 7, "flag on: SKILL TREE button added (7 buttons)")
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
	_check(screen.cinder_label.text == "CINDERS  500", "Cinder balance shown")
	_check(screen.selected != null and screen.selected.style == SkillNode.Style.PYRE, "opens on a Pyre node")

	# --- Edge / Vigil are shown but not buyable
	for style in [SkillNode.Style.EDGE, SkillNode.Style.VIGIL]:
		var root_node: SkillNode = tree.nodes_of_style(style)[0]
		for node in tree.nodes_of_style(style):
			if node.tier == 1:
				root_node = node
		_check(screen.status_of(root_node) == SkillRuntime.Status.COMING, "%s root is COMING" % root_node.id)
		screen.select(root_node.id)
		_check(screen.buy_a_button.disabled, "%s: buy disabled" % root_node.id)
		_check(screen.buy(&"") != "" and not profile.is_unlocked(root_node.id) and profile.cinders == 500, "%s: buy refused, nothing spent" % root_node.id)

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
	_check(screen.refund_selected() == "" and not profile.is_unlocked(&"pyre_quicker_rite") and profile.cinders == 490, "refund returns the full cost")

	# --- Mastery gate and affordability
	var hold := tree.find(&"pyre_greater_hold")
	profile.unlocked = {"pyre_open_hand": "", "pyre_quicker_rite": "a", "pyre_grave_harvest": "a", "pyre_richer_souls": "a", "pyre_slow_embers": "a"}
	screen.refresh()
	_check(screen.status_of(hold) == SkillRuntime.Status.LOCKED, "Greater Hold locked behind Pyre mastery rank 1")
	profile.mastery_xp["pyre"] = 200
	profile.cinders = 10
	screen.refresh()
	_check(screen.status_of(hold) == SkillRuntime.Status.UNAFFORDABLE, "Greater Hold unaffordable at 10 Cinders")
	profile.cinders = 50
	screen.refresh()
	_check(screen.status_of(hold) == SkillRuntime.Status.AVAILABLE, "Greater Hold available with rank 1 and 50 Cinders")

	# --- pending nodes stay excluded (real tree)
	var real := SkillTree.shared()
	var checked_pending := 0
	for node in real.nodes_of_style(SkillNode.Style.PYRE):
		if node.pending_field or node.any_pending():
			checked_pending += 1
			_check(not SkillRuntime.is_buyable_kind(node), "%s pending: not buyable" % node.id)
	print("PENDING_PYRE_NODES ", checked_pending)

	# --- respec needs a second press
	profile.cinders = 0
	profile.unlocked = {"pyre_open_hand": "", "pyre_quicker_rite": "a"}
	screen.refresh()
	screen.respec_button.pressed.emit()
	_check(profile.unlocked.size() == 2 and screen.respec_button.text.begins_with("CONFIRM"), "first respec press only arms")
	screen.respec_button.pressed.emit()
	_check(profile.unlocked.is_empty() and profile.cinders == 30, "second press refunds everything (+30)")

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

	# --- runtime application: Pyre only, flag and mode aware
	var rt := SkillProfile.new()
	rt.unlocked = {"pyre_pressure_reward": "", "edge_honed_edge": ""}
	SkillRuntime.profile = rt
	var style_in := StyleConfig.new()
	var style_out := SkillRuntime.style_config(style_in)
	_check(style_out != style_in and absf(style_out.pressure_cap - (style_in.pressure_cap + 0.05)) < 0.0001, "flag on: Pressure Reward applied to a duplicate")
	_check(absf(style_in.pressure_cap - 0.40) < 0.0001, "input resource not mutated")
	var char_def := load("res://game/characters/data/warden.tres") as CharacterDef
	var applied := SkillApplier.apply(SkillRuntime.enabled_only(rt), [], {&"character": char_def})
	_check(is_equal_approx((applied[&"character"] as CharacterDef).damage_mult, char_def.damage_mult), "Edge node filtered out of the runtime profile")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(SkillRuntime.style_config(style_in) == style_in, "Training ignores the tree")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	SkillTreeFlags.enabled = false
	_check(SkillRuntime.style_config(style_in) == style_in, "flag off again: untouched")

	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	_wipe()
	menu.queue_free()
	await _frames(2)
	IsolatedUserConfig.end()
	print("SKILL_TREE_UI_SMOKE %s checks=%d fails=%d" % ["FAILED" if _fails > 0 else "OK", _checks, _fails])
	quit(1 if _fails > 0 else 0)
