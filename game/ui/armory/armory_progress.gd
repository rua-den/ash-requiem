class_name AshArmoryProgress
extends VBoxContainer
## One weapon's Mastery, its two Active Skills and its upgrade, beside the preview in the Armory. Reads the
## progression rules; the only thing it changes is a bought upgrade, saved at once.

const CARD_TEXT_WIDTH := 340.0
const ROMAN: Array[String] = ["I", "II", "III", "IV"]

## Finds a weapon's skills (a test may inject its own). null = the weapon has none in this build.
var skills_for: Callable = func(def: WeaponDef) -> AshSkillSet: return AshSkillSet.for_weapon(def)
var profile: SkillProfile
var weapon: WeaponDef
var upgrade_button: Button
var name_label: Label
var rank_label: Label
var xp_label: Label
var xp_bar: ProgressBar
var next_label: Label
## Slot "a" / "b" -> {title: Label, cooldown: Label, body: Label, note: Label}.
var skill_cards: Dictionary[String, Dictionary] = {}
var level_labels: Array[Label] = []
var cinder_label: Label
var message_label: Label
var _armed := false

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 5)

func _ready() -> void:
	_build()

func _build() -> void:
	if upgrade_button != null:
		return
	name_label = _text("", 30, AshUiTheme.INK, true)
	name_label.name = "ProgressName"
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	rank_label = AshStatWidgets.label("", 14, AshUiTheme.GOLD)
	rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(rank_label)
	xp_label = AshStatWidgets.label("", 13, AshUiTheme.INK)
	head.add_child(xp_label)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_bar.custom_minimum_size.y = 7.0
	xp_bar.add_theme_stylebox_override("background", AshUiTheme.style(Color(0.16, 0.12, 0.12), AshUiTheme.PANEL_EDGE, 0))
	xp_bar.add_theme_stylebox_override("fill", AshUiTheme.style(AshUiTheme.EMBER, AshUiTheme.EMBER, 0))
	add_child(xp_bar)
	next_label = _text("", 13, AshUiTheme.INK)
	_text("Mastery XP: hits that take health, at most %d per weapon each run." % AshStoryArsenal.RULES.run_xp_cap, 11, AshUiTheme.MUTED)
	for slot: String in ["a", "b"]:
		_add_skill_card(slot)
	_text("WEAPON UPGRADE", 11, AshUiTheme.EMBER)
	for i in AshStoryArsenal.RULES.upgrade_costs.size():
		level_labels.append(_text("", 13, AshUiTheme.INK))
	upgrade_button = Button.new()
	upgrade_button.name = "Upgrade"
	upgrade_button.custom_minimum_size = Vector2(0, 38)
	upgrade_button.focus_mode = Control.FOCUS_ALL
	upgrade_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	AshStatWidgets.style_action_button(upgrade_button, 14)
	upgrade_button.pressed.connect(press_upgrade)
	upgrade_button.focus_exited.connect(disarm)
	add_child(upgrade_button)
	cinder_label = _text("", 12, AshUiTheme.MUTED)
	message_label = _text("", 12, AshUiTheme.EMBER)
	message_label.visible = false

func _text(text: String, font_size: int, color: Color, serif := false, parent: Node = null) -> Label:
	var l := AshStatWidgets.label(text, font_size, color, serif)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = CARD_TEXT_WIDTH - 40.0
	(parent if parent != null else self).add_child(l)
	return l

func _add_skill_card(slot: String) -> void:
	var panel := PanelContainer.new()
	panel.name = "Skill_%s" % slot
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", AshStatWidgets.chip_style())
	add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 1)
	panel.add_child(column)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	var glyph := AshIcon.make(&"", 24.0, AshUiTheme.GOLD)
	glyph.name = "SkillGlyph"
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(glyph)
	var title := AshStatWidgets.label("", 16, AshUiTheme.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	var cooldown := AshStatWidgets.label("", 12, AshUiTheme.MUTED)
	head.add_child(cooldown)
	var body := _text("", 12, AshUiTheme.MUTED, false, column)
	var note := _text("", 12, AshUiTheme.GOLD, false, column)
	skill_cards[slot] = {"panel": panel, "glyph": glyph, "title": title, "cooldown": cooldown, "body": body, "note": note}

## Fills the panel for `def` from the saved Mastery, boss seals and `profile`.
func show_weapon(def: WeaponDef) -> void:
	_build()
	weapon = def
	message_label.visible = false
	disarm()
	refresh()

func refresh() -> void:
	if weapon == null or profile == null:
		return
	var rules := AshStoryArsenal.RULES
	var xp := AshWeaponPower.xp_of(weapon.id)
	var rank := rules.rank_for(xp)
	var ranks := rules.rank_thresholds.size()
	name_label.text = weapon.display_name
	rank_label.text = "MASTERY  RANK %d / %d" % [rank, ranks]
	var skills: AshSkillSet = skills_for.call(weapon)
	var ladder := rules.ladder_of(weapon.id)
	if rank >= ranks:
		xp_label.text = "%d XP" % xp
		xp_bar.max_value = 1
		xp_bar.value = 1
		next_label.text = "Every Mastery reward earned."
	else:
		xp_label.text = "%d / %d XP" % [xp, rules.rank_thresholds[rank]]
		xp_bar.max_value = rules.rank_thresholds[rank]
		xp_bar.value = xp
		next_label.text = "Next, rank %d: %s" % [rank + 1, reward_text(ladder[rank], skills) if rank < ladder.size() else "no new reward"]
	var gained := rules.techniques(weapon.id, rank)
	for slot: String in ["a", "b"]:
		_fill_skill(slot, skills, gained)
	_fill_upgrade()

## "Phản Kiếm+", "skill cooldowns −20%" ... for one ladder step.
static func reward_text(step: String, skills: AshSkillSet) -> String:
	match step:
		"skill_b":
			return "unlocks %s" % skill_name(skills, "b")
		"a_plus":
			return "%s+" % skill_name(skills, "a")
		"b_plus":
			return "%s+" % skill_name(skills, "b")
		"cooldown":
			return "skill cooldowns −%d%%" % roundi((1.0 - AshStoryArsenal.RULES.technique_cooldown_mult) * 100.0)
	return step

static func skill_of(skills: AshSkillSet, slot: String) -> AshSkillDef:
	if skills == null:
		return null
	return skills.a if slot == "a" else skills.b

static func skill_name(skills: AshSkillSet, slot: String) -> String:
	var skill := skill_of(skills, slot)
	return skill.display_name if skill != null and skill.display_name != "" else "Skill %s" % slot.to_upper()

func _fill_skill(slot: String, skills: AshSkillSet, gained: PackedStringArray) -> void:
	var rules := AshStoryArsenal.RULES
	var card: Dictionary = skill_cards[slot]
	var skill := skill_of(skills, slot)
	var plus := gained.has("%s_plus" % slot)
	(card["glyph"] as AshIcon).set_skill(skill.id if skill != null else &"")
	(card["panel"] as PanelContainer).tooltip_text = skill.description if skill != null else "Skill unavailable"
	(card["title"] as Label).text = "%s  ·  %s%s" % [slot.to_upper(), skill_name(skills, slot), "+" if plus else ""]
	var body := card["body"] as Label
	body.text = skill.description if skill != null else ""
	body.visible = body.text != ""
	var cooldown := card["cooldown"] as Label
	cooldown.text = ""
	if skill != null:
		var seconds := float(skill.cooldown_ticks) / 60.0
		if gained.has("cooldown"):
			seconds *= rules.technique_cooldown_mult
		cooldown.text = "%s s" % _number(seconds)
		var level := profile.weapon_level(weapon.id)
		if level > 0 and rules.upgrade_cooldown_mults[level - 1] < 1.0:
			cooldown.text += "  (upgraded %s s)" % _number(seconds * rules.upgrade_cooldown_mults[level - 1])
	var notes: PackedStringArray = []
	if slot == "b":
		notes.append(story_note(weapon.id))
	if plus and skill != null:
		notes.append("Plus: %s" % plus_text(skill))
	var note := card["note"] as Label
	note.text = "\n".join(notes)
	note.visible = not notes.is_empty()

## Where Skill B stands: taught in the campaign or not, and how.
static func story_note(weapon_id: StringName) -> String:
	var rules := AshStoryArsenal.RULES
	var how := ""
	var step := rules.ladder_of(weapon_id).find("skill_b")
	if step >= 0:
		how = "reach Mastery rank %d" % (step + 1)
	elif rules.technique_seal(weapon_id) != "":
		how = "beat the chapter %s boss" % rules.technique_seal(weapon_id).get_slice(".", 2)
	if AshWeaponPower.story_skill_b(weapon_id):
		return "Campaign: learned."
	return "Campaign: locked, %s.\nOpen in The Lab and Endless." % how

## "+25% damage and posture, +1 arrow".
static func plus_text(skill: AshSkillDef) -> String:
	var parts: PackedStringArray = []
	if skill.plus_damage_mult != 1.0:
		parts.append("%+d%% damage and posture" % roundi((skill.plus_damage_mult - 1.0) * 100.0))
	if skill.plus_range_m > 0.0:
		parts.append("+%s m range" % _number(skill.plus_range_m))
	if skill.plus_projectiles > 0:
		parts.append("+%d arrow%s" % [skill.plus_projectiles, "" if skill.plus_projectiles == 1 else "s"])
	if skill.plus_pierce > 0:
		parts.append("pierces %d more" % skill.plus_pierce)
	return ", ".join(parts)

static func _number(value: float) -> String:
	return "%d" % roundi(value) if is_equal_approx(value, roundf(value)) else "%.1f" % value

## What one upgrade level adds over the one before it.
static func level_text(index: int) -> String:
	var rules := AshStoryArsenal.RULES
	var damage := rules.upgrade_damage_mults[index] / (rules.upgrade_damage_mults[index - 1] if index > 0 else 1.0)
	var cooldown := rules.upgrade_cooldown_mults[index] / (rules.upgrade_cooldown_mults[index - 1] if index > 0 else 1.0)
	var parts: PackedStringArray = []
	if not is_equal_approx(damage, 1.0):
		parts.append("%+d%% weapon damage" % roundi((damage - 1.0) * 100.0))
	if not is_equal_approx(cooldown, 1.0):
		parts.append("skill cooldowns −%d%%" % roundi((1.0 - cooldown) * 100.0))
	return ", ".join(parts)

func _fill_upgrade() -> void:
	var rules := AshStoryArsenal.RULES
	var level := profile.weapon_level(weapon.id)
	for i in level_labels.size():
		var owned := i < level
		level_labels[i].text = "%s   %s   ·   %s" % [ROMAN[i], level_text(i), "owned" if owned else "%d Cinders" % rules.upgrade_costs[i]]
		level_labels[i].add_theme_color_override("font_color", AshUiTheme.GOLD if owned else AshUiTheme.INK)
	var reason := profile.why_not_upgrade(weapon.id)
	upgrade_button.disabled = reason != ""
	if level >= rules.upgrade_costs.size():
		upgrade_button.text = "FULLY UPGRADED"
	elif profile.cinders < rules.upgrade_costs[level]:
		upgrade_button.text = "NEEDS %d MORE CINDERS" % (rules.upgrade_costs[level] - profile.cinders)
	elif _armed:
		upgrade_button.text = "CONFIRM: SPEND %d, NO REFUND" % rules.upgrade_costs[level]
	else:
		upgrade_button.text = "BUY UPGRADE %s  ·  %d" % [ROMAN[level], rules.upgrade_costs[level]]
	cinder_label.text = "You have %d Cinders. Upgrades count in every mode but the tutorial." % profile.cinders

## The first press asks, the second buys: an upgrade is never refunded.
func press_upgrade() -> void:
	if profile == null or weapon == null or profile.why_not_upgrade(weapon.id) != "":
		return
	if not _armed:
		_armed = true
		_fill_upgrade()
		return
	var cinders := profile.cinders
	var levels := profile.weapon_levels.duplicate()
	profile.upgrade(weapon.id)
	_armed = false
	if profile.save() != OK:
		profile.cinders = cinders
		profile.weapon_levels = levels
		message_label.text = "Could not save the upgrade. Nothing was spent."
		message_label.visible = true
	refresh()

func is_armed() -> bool:
	return _armed

func disarm() -> void:
	if not _armed:
		return
	_armed = false
	if weapon != null and profile != null:
		_fill_upgrade()
