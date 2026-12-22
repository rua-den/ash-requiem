class_name AshWeaponSheet
extends RefCounted
## The weapon card in player language: what it is for, strengths, 1..5 ratings and plain numbers, each compared
## with the weapon equipped in that slot (arrow, sign and colour), and the move list with the live key bindings.
## Every number comes from AshWeaponStats / the CombatAction resources; nothing is authored here.

const BETTER := Color("8fd48a")
const WORSE := Color("ff8f7a")
const SECTION_GAP := 5
const STRENGTHS: Dictionary[String, String] = {
	"power": "Hits hard", "speed": "Very fast", "reach": "Long reach", "control": "Control",
}
const STRENGTH_ICONS: Dictionary[String, StringName] = {
	"power": &"sword", "speed": &"bolt", "reach": &"reach", "control": &"target",
}
const RATING_LABELS := {"power": "Power", "speed": "Speed", "reach": "Melee reach", "control": "Control", "difficulty": "Difficulty"}
const RATING_ICONS := {"power": &"sword", "speed": &"bolt", "reach": &"reach", "control": &"target", "difficulty": &"skull"}

## Rating pips with the equipped weapon's value as a notch and the difference spelled "▲ +2" / "▼ -1".
class CompareBar extends AshStatWidgets.RatingBar:
	const DELTA_WIDTH := 46.0
	var other := -1
	var lower_is_better := false

	func _init(p_value: int, p_other: int, p_lower_is_better: bool, p_seg_w: float) -> void:
		super(p_value, p_seg_w, 8.0)
		other = p_other
		lower_is_better = p_lower_is_better
		custom_minimum_size = Vector2(custom_minimum_size.x + DELTA_WIDTH, 14.0)

	func _draw() -> void:
		super()
		if other < 0:
			return
		var right := float(SEGMENTS) * (seg_w + gap) - gap
		if other > 0:
			var x := float(other) * (seg_w + gap) - gap * 0.5
			draw_rect(Rect2(x - 1.0, -2.0, 2.0, seg_h + 6.0), AshUiTheme.INK)
		var diff := value - other
		if diff != 0:
			var good := (diff < 0) == lower_is_better
			draw_string(ThemeDB.fallback_font, Vector2(right + 8.0, seg_h + 2.0), AshWeaponSheet.delta_text(float(diff), "%d"),
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, AshWeaponSheet.BETTER if good else AshWeaponSheet.WORSE)

static var _stats: Dictionary[StringName, Dictionary] = {}

static func stats_of(def: WeaponDef) -> Dictionary:
	if def == null:
		return AshWeaponStats.for_weapon(null)
	if not _stats.has(def.id):
		_stats[def.id] = AshWeaponStats.for_weapon(def)
	return _stats[def.id]

## "▲ +3" / "▼ -0.05": the arrow follows the sign, so the difference reads without colour.
static func delta_text(diff: float, format: String) -> String:
	var number := format % absf(diff)
	return ("▲ +" if diff > 0.0 else "▼ -") + number

## What the weapon is for, in one line (wording only, no numbers). Chosen from what the weapon data says it can do,
## never from its id, so a new weapon needs nothing here.
static func role_line(def: WeaponDef) -> String:
	if def == null:
		return ""
	var stats := stats_of(def)
	var ratings: Dictionary = stats.get("ratings", {})
	var charges := int(stats.get("charge_levels", 0)) > 0
	if def.is_ranged():
		return "Fights from range: quick shots, or hold Heavy for a stronger one." if charges else "Fights from range."
	if not def.grapple_action_ids.is_empty():
		return "Holds enemies at length, then drags them in."
	var kinds: Array[String] = []
	for status: Dictionary in stats.get("statuses", []):
		kinds.append(String(status.get("kind", "")))
	if kinds.has("burn") or kinds.has("chill"):
		return "Wide attacks that leave enemies burning and chilled." if kinds.has("burn") and kinds.has("chill") \
			else ("Attacks that set enemies burning." if kinds.has("burn") else "Attacks that chill and slow enemies.")
	for special: String in stats.get("special", []):
		if special.begins_with("Counter"):
			return "Very fast attacks that crack guards and counter."
	var best := "power"
	for key: String in STRENGTHS:
		if int(ratings.get(key, 0)) > int(ratings.get(best, 0)):
			best = key
	var line: String = {"power": "Big, honest cuts that hit hard.", "speed": "Quick strikes that keep the pressure on.",
		"reach": "Strikes from further away than most.", "control": "Keeps several enemies in check."}[best]
	return line + (" Easy to learn." if int(ratings.get("difficulty", 3)) <= 2 else "")

## Largest damage of any charge release (0 without a charge).
static func charged_damage(def: WeaponDef) -> float:
	var best := 0.0
	for id in def.charge_release_ids:
		var action := def.find_action(id)
		if action != null:
			best = maxf(best, float(action.payload.get(&"damage", 0.0)))
	return best

## Fills `box` for `def`. `equipped` (null = no comparison) is the weapon now in the slot, `status` the badge
## shown when `def` itself is already equipped. Returns the name label.
static func fill(box: VBoxContainer, def: WeaponDef, equipped: WeaponDef, status: String, width: float) -> Label:
	box.add_theme_constant_override("separation", SECTION_GAP)
	var stats := stats_of(def)
	var other: Dictionary = stats_of(equipped) if equipped != null and def != null and equipped.id != def.id else {}
	var name_label := AshStatWidgets.label(String(stats.get("display_name", "")), 30, AshUiTheme.INK, true)
	name_label.name = "NameLabel"
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_label)
	var sub := AshStatWidgets.label("", 11, AshUiTheme.EMBER)
	sub.name = "Tags"
	sub.text = String(stats.get("epithet", "")).to_upper()
	var element := String(stats.get("element", "none"))
	if element != "none" and element != "":
		sub.text += "  ·  " + element.replace("_", " / ").to_upper()
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(sub)
	var role := AshStatWidgets.label(role_line(def), 13, AshUiTheme.INK, true)
	role.name = "Flavour"
	role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role.custom_minimum_size = Vector2(width, 0.0)
	role.mouse_filter = Control.MOUSE_FILTER_PASS
	role.tooltip_text = String(stats.get("lore", ""))
	box.add_child(role)
	_strengths(box, def, stats)
	var compare := AshStatWidgets.label("", 11, AshUiTheme.MUTED)
	compare.name = "CompareLine"
	if not other.is_empty():
		compare.text = "COMPARED WITH %s  (│ = its rating)" % String(other.get("display_name", "")).to_upper()
	else:
		compare.text = status.to_upper()
		compare.add_theme_color_override("font_color", AshUiTheme.GOLD)
	compare.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(compare)
	_ratings(box, def, stats, other, width, not other.is_empty() and equipped.is_ranged())
	_numbers(box, def, stats, equipped if not other.is_empty() else null, other)
	_moves(box, def)
	return name_label

## Small pill for a strength: smaller than the sheet tags so four of them stay on one line.
static func _tag(kind: StringName, text: String, tooltip := "", tint: Color = AshUiTheme.EMBER) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.tooltip_text = tooltip if tooltip != "" else text
	var style := AshStatWidgets.chip_style()
	style.set_corner_radius_all(11)
	style.content_margin_top = 1.0
	style.content_margin_bottom = 2.0
	style.content_margin_left = 6.0
	style.content_margin_right = 8.0
	style.border_color = Color(tint, 0.55)
	panel.add_theme_stylebox_override("panel", style)
	var row := AshStatWidgets.icon_text(kind, text, 11, AshUiTheme.INK, 12.0, tint)
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	return panel

static func _strengths(box: VBoxContainer, def: WeaponDef, stats: Dictionary) -> void:
	var tags := HFlowContainer.new()
	tags.name = "Specials"
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_theme_constant_override("h_separation", 5)
	tags.add_theme_constant_override("v_separation", 5)
	var seen: Array[String] = []
	var ratings: Dictionary = stats.get("ratings", {})
	for key: String in STRENGTHS:
		if int(ratings.get(key, 0)) >= 4 and not (key == "reach" and def != null and def.is_ranged()):
			tags.add_child(_tag(STRENGTH_ICONS[key], STRENGTHS[key]))
	for status: Dictionary in stats.get("statuses", []):
		var kind := String(status.get("kind", ""))
		seen.append(kind.capitalize())
		var chill := kind == "chill"
		tags.add_child(_tag(&"flame" if kind == "burn" else (&"drop" if chill else &"lock"),
			{"burn": "Burns", "chill": "Chills", "grapple": "Grapples"}.get(kind, kind.capitalize()), String(status.get("text", "")),
			Color("7fb7d6") if chill else AshUiTheme.EMBER))
	for special: String in stats.get("special", []):
		if seen.has(special):
			continue
		if special.begins_with("Projectile"):
			tags.add_child(_tag(&"reach", "Ranged", special))
		elif special.begins_with("Charge"):
			tags.add_child(_tag(&"bolt", "Charge", special))
		elif special.begins_with("Counter"):
			tags.add_child(_tag(&"shield", "Counters", special))
		elif special.begins_with("Guard chip"):
			tags.add_child(_tag(&"shield", "Weak guard", "Guarded hits still take %d%% damage" % int(round(def.guard_chip * 100.0)), WORSE))
		else:
			tags.add_child(_tag(&"sparkle", special, special))
	if tags.get_child_count() > 0:
		box.add_child(tags)
	else:
		tags.free()

static func _ratings(box: VBoxContainer, def: WeaponDef, stats: Dictionary, other: Dictionary, width: float, other_ranged: bool) -> void:
	var grid := GridContainer.new()
	grid.name = "Ratings"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 1)
	var seg := floorf((width - 112.0 - 10.0 - CompareBar.DELTA_WIDTH) / 5.0) - 3.0
	var ratings: Dictionary = stats.get("ratings", {})
	var theirs: Dictionary = other.get("ratings", {})
	for key in AshWeaponStats.RATING_KEYS:
		# Projectile flight is not represented by the melee hit-volume rating.
		if key == "reach" and def != null and def.is_ranged():
			continue
		var head := AshStatWidgets.icon_text(RATING_ICONS[key], String(RATING_LABELS[key]).to_upper(), 11, AshUiTheme.MUTED, 14.0)
		head.name = "Name_%s" % key
		head.custom_minimum_size = Vector2(112.0, 0.0)
		grid.add_child(head)
		# A bow has no melee reach to beat: like the numbers below, the bar makes no comparison with one.
		var against := -1 if key == "reach" and other_ranged else int(theirs.get(key, -1))
		var bar := CompareBar.new(int(ratings.get(key, 0)), against, key == "difficulty", clampf(seg, 12.0, 46.0))
		bar.name = "Bar_%s" % key
		bar.tooltip_text = "%s %d of 5" % [RATING_LABELS[key], int(ratings.get(key, 0))]
		bar.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(bar)
	box.add_child(grid)

## Plain numbers, two to a row. `values` rows: [caption, value text, number, theirs, format, lower_is_better, tooltip];
## a negative number or theirs means "not comparable".
static func _numbers(box: VBoxContainer, def: WeaponDef, stats: Dictionary, equipped: WeaponDef, other: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.name = "Chips"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	var mine := _values(def, stats)
	var theirs := _values(equipped, other) if not other.is_empty() else {}
	var ranged := def != null and def.is_ranged()
	var other_ranged := equipped != null and equipped.is_ranged()
	var chain: Dictionary = stats.get("light_chain", {})
	var hits := int(chain.get("hits", 0))
	var rows: Array = [
		["light", "Arrow damage" if ranged else "Light hit", "%.0f" % mine["light"], "%.0f", false, "Damage of the first light attack"],
		["total", "Full combo", "%d %s · %.0f" % [hits, "hit" if hits == 1 else "hits", mine["total"]], "%.0f", false, "Hits in one light combo and their total damage"],
		["first", "First strike", "%.2f s" % mine["first"], "%.2f", true, "Time from the press until the first light attack lands or fires (lower is better)"],
		["reach", "Ranged attack" if ranged else "Melee reach", "Projectile" if ranged else "%.1f m" % mine["reach"], "%.1f", false,
			"Projectile flight depends on the shot and trajectory; not a melee reach limit." if ranged else "Longest melee reach of any attack"],
		["heavy", "Heavy hit" if int(stats.get("charge_levels", 0)) == 0 else "Charged hit", "%.0f" % mine["heavy"], "%.0f", false, "Damage of the heavy attack"],
		["dps", "Damage per sec", "%.0f" % mine["dps"], "%.0f", false, "Damage per second while repeating the light combo"],
		["stagger", "Stagger / combo", "%.0f" % mine["stagger"], "%.0f", false, "How much one light combo wears down an enemy's posture"],
		["arc", "Swing width", _swing_word(mine["arc"]) if not ranged else "Aimed", "%.0f°", false,
			"Widest swing: %.0f degrees" % mine["arc"] if not ranged else "Shots travel where you aim"],
	]
	for row: Array in rows:
		var key: String = row[0]
		var diff := 0.0
		var comparable := not theirs.is_empty() and not ((key == "reach" or key == "arc") and (ranged or other_ranged))
		if comparable:
			diff = mine[key] - theirs[key]
			if absf(diff) < (0.005 if key == "first" else 0.05):
				diff = 0.0
		var tooltip: String = row[5]
		var delta := ""
		var good: bool = (diff < 0.0) == bool(row[4])
		if diff != 0.0:
			delta = delta_text(diff, row[3])
			tooltip += "\n%s than %s" % ["Better" if good else "Worse", String(other.get("display_name", ""))]
		grid.add_child(_chip(String(row[1]), String(row[2]), delta, BETTER if good else WORSE, tooltip))
	box.add_child(grid)

static func _values(def: WeaponDef, stats: Dictionary) -> Dictionary:
	var damage: Dictionary = stats.get("damage", {})
	var chain: Dictionary = stats.get("light_chain", {})
	var reach: Dictionary = stats.get("reach", {})
	var heavy := float(damage.get("heavy", 0.0))
	if def != null and int(stats.get("charge_levels", 0)) > 0:
		heavy = charged_damage(def)
	return {
		"light": float(damage.get("light", 0.0)), "total": float(chain.get("damage_total", 0.0)),
		"first": float(stats.get("attack_speed_ticks", 0)) / AshWeaponStats.TICKS_PER_SECOND,
		"reach": float(reach.get("max_m", 0.0)), "heavy": heavy, "dps": float(chain.get("dps", 0.0)),
		"stagger": float((stats.get("posture", {}) as Dictionary).get("per_chain", 0.0)),
		"arc": float(reach.get("arc_half_angle_deg", 0.0)) * 2.0,
	}

static func _swing_word(degrees: float) -> String:
	if degrees >= 300.0:
		return "All around"
	if degrees >= 180.0:
		return "Wide"
	return "Narrow" if degrees < 100.0 else "Medium"

static func _chip(caption: String, value: String, delta: String, delta_color: Color, tooltip: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.tooltip_text = tooltip
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := AshStatWidgets.chip_style()
	style.content_margin_top = 2.0
	style.content_margin_bottom = 3.0
	style.content_margin_left = 9.0
	style.content_margin_right = 7.0
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", -4)
	panel.add_child(column)
	var caption_label := AshStatWidgets.label(caption.to_upper(), 10, AshUiTheme.MUTED)
	caption_label.name = "Caption"
	caption_label.clip_text = true
	column.add_child(caption_label)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var value_label := AshStatWidgets.label(value, 15, AshUiTheme.INK)
	value_label.name = "Value"
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value_label.clip_text = true
	row.add_child(value_label)
	if delta != "":
		var delta_label := AshStatWidgets.label(delta, 12, delta_color)
		delta_label.name = "Delta"
		delta_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(delta_label)
	return panel

## Key cap of an action's keyboard binding and, when it has one, its gamepad input.
static func bindings(actions: Array, font_size := 11) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	for i in actions.size():
		if i > 0:
			row.add_child(AshStatWidgets.label("then", 10, AshUiTheme.MUTED))
		var action := String(actions[i])
		row.add_child(AshStatWidgets.keycap(InputSettings.get_binding_text(action), font_size))
		if InputSettings.current_pad(action) != "":
			var pad := AshStatWidgets.keycap(InputSettings.get_pad_text(action).trim_prefix("Pad "), font_size)
			var style := AshStatWidgets.keycap_style()
			style.set_corner_radius_all(10)
			style.border_width_bottom = 1
			style.border_color = Color(AshUiTheme.GOLD, 0.7)
			style.content_margin_left = 7.0
			style.content_margin_right = 7.0
			pad.add_theme_stylebox_override("panel", style)
			pad.tooltip_text = "Gamepad"
			row.add_child(pad)
	return row

static func _moves(box: VBoxContainer, def: WeaponDef) -> void:
	box.add_child(AshStatWidgets.label("MOVES", 11, AshUiTheme.EMBER))
	var list := VBoxContainer.new()
	list.name = "Moves"
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 2)
	for move in AshWeaponDemo.moves_for(def):
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title := String(move["title"])
		if String(move["note"]) != "":
			title += "  (%s)" % move["note"]
		var label := AshStatWidgets.label(title, 13, AshUiTheme.INK)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		row.add_child(label)
		row.add_child(bindings(move["inputs"], 10))
		list.add_child(row)
	box.add_child(list)
