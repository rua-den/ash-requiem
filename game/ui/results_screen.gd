class_name AshResultsScreen
extends CanvasLayer
## End-of-run overlay. Campaign shows the story outcome and attempt context; scored modes retain
## their rank seal, stat tiles, records and skill income.

signal restart_requested
signal menu_requested
signal retry_requested
signal garden_requested
signal morthis_requested
signal bragor_requested
signal next_region_requested(id: StringName)

const ICON := preload("res://game/ui/icons/ash_icon.gd")

var restart_button: Button
var menu_button: Button
## Semantic alias for the secondary defeat action; the same button is reused for victory.
var retry_button: Button
## Veyr victory with the Garden available; hidden otherwise.
var garden_button: Button
## Garden victory with chapter III available; hidden otherwise.
var morthis_button: Button
var bragor_button: Button
var _next_region: AshLateChapters.Entry
var title_label: Label
## Stat key -> the Label that holds its value (rank, combo, true, deflect, chain, damage, time, wave, kills).
var rows: Dictionary = {}
## Skill tree income block (Cinders, Mastery per Style), present only for a settled progression run.
var economy_box: VBoxContainer
## Weapon Mastery ranks reached since the last Results screen, one line each under the figure (the stat panel has no
## height to spare); hidden when there are none.
var weapon_rank_box: VBoxContainer
## Local records line: BEST value (Lab: rank + clear time, Endless: wave + kills) and the NEW BEST tag.
## Hidden when the run carries no `record` (Training, old summaries) or the board holds nothing yet.
var best_row: HBoxContainer
var best_label: Label
var new_best_label: Label
## Live figure of the selected fighter on the left, never dimmed (the panel sits on the right edge).
var hero: AshHeroPreview
## Accept/click on the results screen is ignored this long after it appears (no accidental restart).
const INPUT_GRACE_SECONDS := 0.6
var _shown_msec := 0
var _panel: PanelContainer
var _stats_grid: GridContainer
var _seal: PanelContainer
var _seal_col: VBoxContainer
var _chapter_name: Label
var _chapter_receipt: Label
var _chapter_time_note: Label
var _chapter_combat_note: Label
## The won chapter's Style Rank, the best one kept and the reward paid (`stats["chapter_style"]`); hidden otherwise.
var _chapter_style_row: HBoxContainer
var _chapter_rank_label: Label
var _chapter_best_label: Label
var _chapter_new_best: Label
var _chapter_reward: Label
var _chapter := false
var _wait_for_release := false
var _defeat := false
var _rank_tween: Tween
var _rank_embers: CPUParticles2D
var _defeat_reason_row: HBoxContainer
var _defeat_reason_label: Label
var _defeat_tip_row: HBoxContainer
var _defeat_tip_label: Label
## Read-only explanation of the existing Campaign card buttons; never shown in the Lab.
var _chapter_action_hint: Label
## Stat key -> the tile (icon + number + caption) that holds `rows[key]`.
var _tiles: Dictionary = {}
var _restart_icon: Control
var _menu_icon: Control
## Caption of the run time: a lost run was survived, not cleared.
var _time_name_label: Label
const HERO_PANEL_GAP := 16.0
const HERO_WIDTH_FRACTION := 0.5
const HERO_MIN_WIDTH := 180.0
const HERO_MAX_WIDTH := 820.0
const PANEL_WIDTH := 620.0
## Gap between the panel and the right screen edge.
const PANEL_EDGE_MARGIN := 32.0
const RANK_BOX_MARGIN := 24.0
const RANK_BOX_MIN_WIDTH := 240.0
## Right-hand shade behind the panel only (fraction of the width it spans); the figure side stays clear.
const SHADE_START := 0.42
const SEAL_SIZE := 160.0
const SEAL_FONT := 112
const SEAL_FONT_WIDE := 80
const RANK_OUTLINE := 10
const RANK_POP_FROM := 2.4
const RANK_POP_TIME := 0.32
## Rank letter -> [fill colour, glow/border colour]. Cheap theme-based gradient from dull (D) to white-hot gold (SS).
const RANK_LOOK := {
	"D": [AshUiTheme.MUTED, Color("6d625f")],
	"C": [AshUiTheme.INK, Color("8a7f78")],
	"B": [Color("f0a37f"), AshUiTheme.EMBER],
	"A": [AshUiTheme.GOLD, Color("b9822f")],
	"S": [Color("ffe29a"), Color("f0a020")],
	"SS": [Color("fff6d6"), Color("ff7a2a")],
}
const RANK_EMBER_AMOUNT := {"S": 14, "SS": 28}
const TILE_ICON_SIZE := 30.0
const TILE_VALUE_FONT := 32
const TILE_CAPTION_FONT := 12
const WIDE_GRID_COLUMNS := 4
const GRID_COLUMNS := 3
const TILE_FILL := Color(0.07, 0.05, 0.06, 0.88)
const CHIP_FILL := Color(0.1, 0.07, 0.08, 0.92)
## key, icon, caption, icon colour. Order is the grid order on victory.
# These are consequences, not scores. The owning route awards and acknowledges the seal before
# reporting VICTORY; the copy neither checks a count nor creates any entitlement.
const CHAPTER_NAMES := {
	VeyrChapter.ID: "I  ·  VEYR", GardenChapter.ID: "II  ·  THE GARDEN",
	MorthisChapter.ID: "III  ·  THE DEAD CITY",
}
const CHAPTER_RECEIPTS := {
	VeyrChapter.ID: "Seal I  ·  Varkhan lowered his standard.",
	GardenChapter.ID: "Seal II  ·  Kagari has a human life again.",
	MorthisChapter.ID: "Seal III  ·  The dead are free of their strings.",
	BragorChapter.ID: "Seal IV  ·  The clasp’s maker laid down his hammer.",
	NerissaChapter.ID: "Seal V  ·  Kane left the old line behind.",
	GharothChapter.ID: "Seal VI  ·  The household and its food are safe.",
	NoctharChapter.ID: "Seal VII  ·  The courier’s peace petitions were found.",
	AzrakarChapter.ID: "Seal VIII  ·  The surrendered soldier was sheltered.",
	ThroneChapter.ID: "Part I  ·  The armies withdrew. The Cradle is open.",
}
const STATS: Array = [
	["combo", &"combo", "COMBO", AshUiTheme.EMBER],
	["true", &"slash", "TRUE ISSEN", AshUiTheme.GOLD],
	["deflect", &"slash", "DEFLECT ISSEN", AshUiTheme.EMBER],
	["chain", &"slash", "CHAIN ISSEN", AshUiTheme.INK],
	["damage", &"drop", "DAMAGE TAKEN", AshUiTheme.CRIMSON],
	["time", &"clock", "CLEAR TIME", AshUiTheme.MUTED],
	["wave", &"waves", "WAVE", AshUiTheme.EMBER],
	["kills", &"skull", "KILLS", AshUiTheme.INK],
]

func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

## The tile (icon, number, caption) of one stat key; `rows[key]` is its value Label.
func tile_of(key: String) -> Control:
	return _tiles.get(key) as Control

## Number of stat tiles currently shown in the grid.
func visible_tile_count() -> int:
	var count := 0
	for tile in _stats_grid.get_children():
		if (tile as Control).visible:
			count += 1
	return count

func show_results(stats: Dictionary) -> void:
	_build_once()
	var defeat := String(stats.get("outcome", "")) == "DEFEAT"
	var accent := AshUiTheme.CRIMSON if defeat else AshUiTheme.GOLD
	var heading := String(stats.get("outcome", "RESULTS"))
	var chapter_id := StringName(stats.get("chapter", &""))
	var current_region := AshLateChapters.by_id(chapter_id)
	var chapter := chapter_id in [VeyrChapter.ID, GardenChapter.ID, MorthisChapter.ID] or current_region != null
	_chapter = chapter
	var offer_garden := not defeat and chapter_id == VeyrChapter.ID and CampaignBook.garden_available()
	# A finished Garden has nothing to continue: resume() would start it over, so no one-press button for that.
	var garden_done := offer_garden and _garden_finished()
	offer_garden = offer_garden and not garden_done
	# Offered once, like the Garden after Veyr: a finished Morthis is replayed from the chooser.
	var offer_morthis := not defeat and chapter_id == GardenChapter.ID and CampaignBook.morthis_available()
	var morthis_done := offer_morthis and _morthis_finished()
	offer_morthis = offer_morthis and not morthis_done
	_next_region = AshLateChapters.after(chapter_id) if not defeat else null
	var offer_bragor := _next_region != null and _next_region.available()
	var bragor_done := false
	if offer_bragor:
		var next_save: Variant = _next_region.peek()
		bragor_done = next_save.save_error == OK and next_save.chapter_complete and not next_save.ending_pending
		offer_bragor = not bragor_done
		bragor_button.text = "CONTINUE TO " + _next_region.place.to_upper()
	if chapter and not defeat:
		heading = "CHAPTER COMPLETE"
	title_label.text = AshUiTheme.spaced(heading)
	title_label.add_theme_font_size_override("font_size", 35 if chapter and not defeat else 48)
	title_label.add_theme_color_override("font_color", accent)
	var t := float(stats.get("time", 0.0))
	var rank := String(stats.get("rank", "D"))
	_put("rank", rank)
	_seal_col.visible = not chapter
	if not chapter:
		_style_rank(rank)
	else:
		if _rank_tween != null and _rank_tween.is_valid():
			_rank_tween.kill()
		_rank_embers.emitting = false
	_chapter_name.visible = chapter
	_chapter_name.text = String(CHAPTER_NAMES.get(chapter_id, current_region.heading if current_region != null else ""))
	_chapter_receipt.visible = chapter and not defeat
	_chapter_receipt.text = String(CHAPTER_RECEIPTS.get(chapter_id, ""))
	_put("combo", str(int(stats.get("max_combo", 0))))
	_put("true", str(int(stats.get("issen_true", 0))))
	_put("deflect", str(int(stats.get("issen_deflect", 0))))
	_put("chain", str(int(stats.get("issen_chain", 0))))
	var damage := float(stats.get("damage_taken", 0.0))
	var last_attempt := float(stats.get("attempt_time", t))
	var attempt_damage := float(stats.get("attempt_damage", damage))
	var has_attempt := chapter and stats.has("attempt_time")
	_put("damage", str(int(round(attempt_damage if has_attempt else damage))))
	_put("time", _format_time(last_attempt if has_attempt else t))
	_time_name_label.text = ("LAST ATTEMPT" if has_attempt else "COUNTED TIME") if chapter else ("SURVIVED" if defeat else "CLEAR TIME")
	_chapter_time_note.visible = chapter
	_chapter_time_note.text = "Earlier retried attempts are not included." if not has_attempt 		else ("Counted map time: %s (earlier cleared maps + this attempt)." % _format_time(t) if t > last_attempt + 0.5 			else "Time and damage for this attempt only; earlier retries are not included.")
	_put("kills", str(int(stats.get("kills", 0))))
	_put("wave", str(int(stats.get("wave", 0))))
	# Stylish-action feedback still matters. An actual Style/Combo observation is a quiet
	# secondary note, not a reward or a score gate. The count can include an earlier cleared map.
	var combo := int(stats.get("max_combo", 0))
	var graded := _show_chapter_style(stats.get("chapter_style", {}) as Dictionary if chapter and not defeat else {})
	# A graded chapter shows one Style rank, so the note keeps to the combo.
	_chapter_combat_note.visible = chapter and (combo > 0 or (rank != "D" and not graded))
	_chapter_combat_note.text = "Counted combat:  Best combo %d" % combo if graded \
		else "Counted combat:  Style %s   ·   Best combo %d" % [rank, combo]
	_defeat_reason_row.visible = defeat
	_defeat_tip_row.visible = defeat
	_defeat_reason_label.visible = defeat
	_defeat_tip_label.visible = defeat
	_defeat_reason_label.text = String(stats.get("defeat_reason", "DEFEATED"))
	var tip := String(stats.get("defeat_tip", "Watch the enemy swing, then dodge or guard."))
	_defeat_tip_label.text = tip
	_defeat_tip_label.tooltip_text = tip
	_defeat_tip_label.clip_text = not chapter
	_defeat_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if chapter else TextServer.AUTOWRAP_OFF
	_defeat_tip_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if chapter else TextServer.OVERRUN_TRIM_ELLIPSIS
	_defeat_tip_label.add_theme_font_size_override("font_size", 18 if chapter else 15)
	for entry: Array in STATS:
		var key: String = entry[0]
		var style_tile := key in ["true", "deflect", "chain"]
		tile_of(key).visible = key in ["time", "damage"] if chapter else 			(not style_tile or not defeat or int(stats.get("issen_%s" % key, 0)) > 0)
	_show_best(stats.get("record", {}) as Dictionary)
	_show_economy(stats.get("economy", {}) as Dictionary, stats.get("vows", []) as Array, bool(stats.get("progression_save_failed", false)))
	_show_weapon_ranks()
	hero.set_dimmed(false)
	_shown_msec = Time.get_ticks_msec()
	_wait_for_release = chapter and _confirm_down()
	visible = true
	# Story defeat prioritizes the real recovery point; scored modes keep Main Menu first.
	# Both retain the existing grace; Campaign also rejects a held confirmation until release.
	_defeat = defeat
	# Defeat prioritizes the run context (wave reached) first; victory keeps the established tile order.
	_stats_grid.move_child(tile_of("wave"), 0 if defeat else _stats_grid.get_child_count() - 1)
	# 5 or 6 tiles sit best in three columns; 4, 7 and 8 fill four columns without a lonely tile.
	_stats_grid.columns = 2 if chapter else (GRID_COLUMNS if visible_tile_count() in [5, 6] else WIDE_GRID_COLUMNS)
	restart_button.text = "MAIN MENU" if defeat else ("REPLAY CHAPTER" if chapter else "RESTART")
	menu_button.text = "RETRY" if defeat else "MAIN MENU"
	_chapter_action_hint.visible = chapter
	_chapter_action_hint.text = ""
	if chapter:
		if defeat:
			var map_name := "this map"
			match int(stats.get("campaign_stage", 0)):
				1: map_name = "Map I: Veyr Causeway"
				2: map_name = "Map II: Bellfoundry"
				3: map_name = "Map III: Ash Road"
				4: map_name = "Map IV: Fountain Stairs"
				5: map_name = "Map V: Morthis"
				_:
					if current_region != null:
						map_name = current_region.place
			_chapter_action_hint.text = "Retry at %s in %s with full health." % [_checkpoint_name(String(stats.get("checkpoint", ""))), map_name]
		elif current_region != null:
			_chapter_action_hint.text = "Replay starts at %s." % current_region.start_point
		elif chapter_id == MorthisChapter.ID:
			_chapter_action_hint.text = "Replay starts Morthis again from the Far Gate."
		elif chapter_id == GardenChapter.ID:
			_chapter_action_hint.text = "Replay starts the Garden again from the Ash Road."
		else:
			_chapter_action_hint.text = "Replay restarts both films. Skip each, then try the other Causeway route."
	_restart_icon.set("kind", &"exit" if defeat else &"play")
	_menu_icon.set("kind", &"play" if defeat else &"exit")
	var actions := restart_button.get_parent()
	actions.move_child(menu_button, restart_button.get_index() if chapter and defeat else actions.get_child_count() - 1)
	_offer_next(offer_garden, offer_morthis, offer_bragor)
	var first := garden_button if offer_garden else (morthis_button if offer_morthis 		else (bragor_button if offer_bragor else (menu_button if garden_done or morthis_done or bragor_done or (chapter and defeat) else restart_button)))
	first.grab_focus.call_deferred()

static func _format_time(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

## The place a Retry starts at, by name: the summary carries the checkpoint's id.
func _checkpoint_name(id: String) -> String:
	var name_of: String = VeyrChapter.Run.CHECKPOINT_NAMES.get(id, GardenChapter.Run.DATA.checkpoint_name(id))
	if name_of.is_empty():
		name_of = MorthisChapter.Run.DATA.checkpoint_name(id)
	for region: AshLateChapters.Entry in AshLateChapters.entries:
		if name_of.is_empty():
			name_of = region.checkpoint(id)
	return "entry" if name_of.is_empty() else name_of

## Complete with no rebirth waiting. A missing or unreadable save is not finished: Continue handles both.
func _garden_finished() -> bool:
	var garden := GardenChapter.peek()
	return garden.save_error == OK and garden.chapter_complete and not garden.rebirth_pending

func _morthis_finished() -> bool:
	var morthis := MorthisChapter.peek()
	return morthis.save_error == OK and morthis.chapter_complete and not morthis.ending_pending

func _continue_region() -> void:
	if _next_region == null or not _next_region.available():
		return
	if _next_region.id == BragorChapter.ID:
		bragor_requested.emit()
	else:
		next_region_requested.emit(_next_region.id)

## Shows or hides the next chapter's button and closes the vertical focus ring around the visible buttons.
func _offer_next(garden: bool, morthis: bool, bragor: bool = false) -> void:
	garden_button.visible = garden
	morthis_button.visible = morthis
	bragor_button.visible = bragor
	var ring: Array[Button] = [restart_button, menu_button]
	if garden:
		ring.push_front(garden_button)
	if morthis:
		ring.push_front(morthis_button)
	if bragor:
		ring.push_front(bragor_button)
	for i in ring.size():
		ring[i].focus_neighbor_top = ring[i].get_path_to(ring[i - 1])
		ring[i].focus_neighbor_bottom = ring[i].get_path_to(ring[(i + 1) % ring.size()])

## One line above the buttons, for a chapter action that could not be done.
func show_notice(text: String) -> void:
	_chapter_action_hint.text = text
	_chapter_action_hint.visible = true

## BEST line from `stats["record"]` (see RunRecords.settle): the standing best after this run, plus NEW BEST on a record.
func _show_best(record: Dictionary) -> void:
	var text := RunRecords.describe(String(record.get("board", "")), record.get("best", {}) as Dictionary)
	best_row.visible = text != ""
	best_label.text = text
	new_best_label.visible = best_row.visible and bool(record.get("is_new_best", false))

## `result` = {rank, best, is_new_best, cinders, reward_unsaved} of a won chapter, or empty. True when the row shows.
func _show_chapter_style(result: Dictionary) -> bool:
	_chapter_style_row.visible = not result.is_empty()
	if result.is_empty():
		return false
	var rank := String(result.get("rank", "D"))
	_chapter_rank_label.text = rank
	_chapter_rank_label.add_theme_color_override("font_color", (RANK_LOOK.get(rank, RANK_LOOK["D"]) as Array)[0])
	_chapter_best_label.text = "BEST %s" % String(result.get("best", rank))
	_chapter_new_best.visible = bool(result.get("is_new_best", false))
	var paid := int(result.get("cinders", 0))
	var unsaved := bool(result.get("reward_unsaved", false))
	_chapter_reward.visible = unsaved or paid > 0
	_chapter_reward.text = "REWARD NOT SAVED" if unsaved else "+%d CINDERS" % paid
	_chapter_reward.add_theme_color_override("font_color", AshUiTheme.EMBER if unsaved else AshUiTheme.GOLD)
	return true

## Writes this run's weapon Mastery (a won run is not otherwise saved until the arena is left) and names new ranks.
func _show_weapon_ranks() -> void:
	var observer := get_parent().get_node_or_null(^"WeaponMastery") as AshMasteryObserver
	if observer != null:
		observer.flush()
	for child in weapon_rank_box.get_children():
		weapon_rank_box.remove_child(child)
		child.queue_free()
	var ups := AshMasteryObserver.take_rank_ups()
	weapon_rank_box.visible = not ups.is_empty()
	for id: StringName in ups:
		var def := WeaponRegistry.get_def(id)
		var ladder := AshStoryArsenal.RULES.ladder_of(id)
		var rank: int = ups[id]
		var text := "%s  ·  MASTERY RANK %d" % [def.display_name.to_upper() if def != null else String(id), rank]
		if rank >= 1 and rank <= ladder.size():
			text += "  ·  %s" % AshArmoryProgress.reward_text(ladder[rank - 1], AshSkillSet.for_weapon(def))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(ICON.make(&"star", 18.0, AshUiTheme.GOLD))
		var line := _label(text, 16, AshUiTheme.GOLD)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		weapon_rank_box.add_child(row)

## Cinders and Mastery from a settled run (`stats["economy"]`).
## `vows` = the ids of the Vows taken this run (empty without any): shown as chips with the multiplier they paid.
func _show_economy(economy: Dictionary, vows: Array, save_failed: bool) -> void:
	for child in economy_box.get_children():
		economy_box.remove_child(child)
		child.queue_free()
	economy_box.visible = save_failed or not economy.is_empty()
	if save_failed:
		var warning := _label("Cinders and Mastery could not be saved.", 18, AshUiTheme.EMBER)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		economy_box.add_child(warning)
		return
	if not economy_box.visible:
		return
	var bank: Dictionary = economy.get("cinders", {})
	var vow_permille := int(bank.get("vow_permille", 1000))
	var cinders_row := HBoxContainer.new()
	cinders_row.add_theme_constant_override("separation", 10)
	cinders_row.tooltip_text = "%d souls value x%d" % [int(bank.get("base", 0)), int(bank.get("per_value", 1))]
	var encounter_permille := int(bank.get("encounter_permille", 1000))
	if encounter_permille != 1000:
		cinders_row.tooltip_text += ", Lab payout x%.3f" % (float(encounter_permille) / 1000.0)
	economy_box.add_child(cinders_row)
	cinders_row.add_child(ICON.make(&"ember", 30.0, AshUiTheme.GOLD))
	cinders_row.add_child(_label("CINDERS", 14, AshUiTheme.MUTED, false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cinders_row.add_child(spacer)
	cinders_row.add_child(_label("+%d" % int(bank.get("total", 0)), 34, AshUiTheme.GOLD, true))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	economy_box.add_child(chips)
	chips.add_child(_chip(&"star", "STYLE x%.2f" % (float(bank.get("rank_permille", 1000)) / 1000.0), AshUiTheme.GOLD))
	if not vows.is_empty():
		chips.add_child(_chip(&"flame", "VOWS x%.2f" % (float(vow_permille) / 1000.0), AshUiTheme.EMBER))
		for id: Variant in vows:
			var vow := VowSet.shared().find(StringName(id))
			chips.add_child(_chip(VowPicker.icon_for(StringName(id)), vow.display_name if vow != null else String(id), AshUiTheme.MUTED))
	if int(bank.get("loss_permille", 1000)) < 1000:
		chips.add_child(_chip(&"skull", "LOSS PAYS HALF", AshUiTheme.CRIMSON))
	var mastery: Dictionary = economy.get("mastery", {})
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	economy_box.add_child(grid)
	for style: StringName in SkillNode.STYLE_NAMES:
		var entry: Dictionary = mastery.get(String(style), {})
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 0)
		var cell_style := AshUiTheme.style(TILE_FILL, AshUiTheme.EMBER, 2)
		cell_style.content_margin_left = 10.0
		var cell_panel := PanelContainer.new()
		cell_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell_panel.add_theme_stylebox_override("panel", cell_style)
		cell_panel.add_child(cell)
		grid.add_child(cell_panel)
		cell.add_child(_label("%s MASTERY" % String(style).to_upper(), 11, AshUiTheme.MUTED, false))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		cell.add_child(line)
		line.add_child(_label("+%d xp" % int(entry.get("xp", 0)), 20, AshUiTheme.INK))
		if int(entry.get("rank", 0)) > int(entry.get("rank_before", 0)):
			var up := _label("RANK %d" % int(entry.get("rank", 0)), 12, AshUiTheme.GOLD)
			up.add_theme_stylebox_override("normal", _pill_style(AshUiTheme.GOLD))
			line.add_child(up)

func accepting_input() -> bool:
	return visible and not _wait_for_release and Time.get_ticks_msec() - _shown_msec >= int(INPUT_GRACE_SECONDS * 1000.0)

func _confirm_down() -> bool:
	return Input.is_action_pressed("ui_accept") or Input.is_action_pressed("attack") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func _process(_delta: float) -> void:
	if visible and _wait_for_release and not _confirm_down():
		_wait_for_release = false

func _input(event: InputEvent) -> void:
	if visible and _chapter and not accepting_input() and (event.is_action("ui_accept") or event.is_action("attack") or event is InputEventMouseButton):
		if _confirm_down():
			_wait_for_release = true
		get_viewport().set_input_as_handled()
		return
	if visible and not accepting_input() and (event.is_action_pressed("ui_accept") or event.is_action_pressed("attack") or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()
	# Pad B is also Dodge, so it never leaves this screen: it only selects MAIN MENU, and A confirms.
	elif visible and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		var back := restart_button if _defeat else menu_button  # the button that reads MAIN MENU
		if accepting_input() and back.is_visible_in_tree() and not back.disabled:
			back.grab_focus()

## Let Godot handle native UI keys first, then add the mapped movement and attack keys.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	var viewport := get_viewport()
	var focused := viewport.gui_get_focus_owner() as Button
	if focused == null or focused not in [garden_button, morthis_button, bragor_button, restart_button, menu_button]:
		return
	# Navigation, like the native arrows, is available during grace. Only confirming is blocked.
	var direction := InputSettings.nav_direction(event)
	if direction != 0:
		if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
			return
		var neighbor := focused.find_valid_focus_neighbor(SIDE_TOP if direction < 0 else SIDE_BOTTOM)
		if neighbor in [garden_button, morthis_button, bragor_button, restart_button, menu_button]:
			neighbor.grab_focus()
			viewport.set_input_as_handled()
		return
	if not accepting_input() or event.is_action_pressed("ui_accept") or not InputSettings.is_accept(event):
		return
	if focused.disabled or not focused.is_visible_in_tree():
		return
	viewport.set_input_as_handled()
	focused.pressed.emit()

func _put(key: String, value: String) -> void:
	(rows[key] as Label).text = value

# ------------------------------------------------------------------ building blocks

func _label(text: String, font_size: int, color: Color, serif: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if serif:
		l.add_theme_font_override("font", AshUiTheme.serif())
	return l

func _pill_style(color: Color) -> StyleBoxFlat:
	var s := AshUiTheme.style(Color(color.r, color.g, color.b, 0.16), color, 1, 1)
	s.set_corner_radius_all(10)
	s.content_margin_left = 9.0
	s.content_margin_right = 9.0
	s.content_margin_top = 1.0
	s.content_margin_bottom = 1.0
	return s

## Small rounded tag: icon + short text (a multiplier, a Vow name).
func _chip(kind: StringName, text: String, color: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := AshUiTheme.style(CHIP_FILL, Color(color.r, color.g, color.b, 0.6), 1, 1)
	look.set_corner_radius_all(12)
	look.content_margin_left = 8.0
	look.content_margin_right = 10.0
	look.content_margin_top = 3.0
	look.content_margin_bottom = 3.0
	chip.add_theme_stylebox_override("panel", look)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	chip.add_child(row)
	row.add_child(ICON.make(kind, 16.0, color))
	row.add_child(_label(text, 13, AshUiTheme.INK))
	return chip

## One stat: icon, big number, tiny caption. Returns the tile; `value_out[0]` is the number Label.
func _tile(icon_kind: StringName, caption: String, color: Color, value_out: Array, caption_out: Array) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var look := AshUiTheme.style(TILE_FILL, color, 3)
	look.content_margin_left = 12.0
	look.content_margin_top = 8.0
	look.content_margin_bottom = 8.0
	tile.add_theme_stylebox_override("panel", look)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	tile.add_child(row)
	var icon: Control = ICON.make(icon_kind, TILE_ICON_SIZE, color)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -4)
	row.add_child(col)
	var value := _label("0", TILE_VALUE_FONT, AshUiTheme.INK, true)
	col.add_child(value)
	var cap := _label(caption, TILE_CAPTION_FONT, AshUiTheme.MUTED)
	col.add_child(cap)
	value_out.append(value)
	caption_out.append(cap)
	return tile

## Per-rank look: fill colour, thick dark outline, glowing seal border, and a one-shot scale-slam. S and SS add embers.
func _style_rank(rank: String) -> void:
	var look_pair: Array = RANK_LOOK.get(rank, RANK_LOOK["D"])
	var fill: Color = look_pair[0]
	var glow: Color = look_pair[1]
	var label := rows["rank"] as Label
	label.add_theme_font_size_override("font_size", SEAL_FONT if rank.length() <= 1 else SEAL_FONT_WIDE)
	label.add_theme_color_override("font_color", fill)
	label.add_theme_color_override("font_outline_color", Color(glow.r * 0.35, glow.g * 0.35, glow.b * 0.35, 1.0))
	label.add_theme_constant_override("outline_size", RANK_OUTLINE)
	label.add_theme_color_override("font_shadow_color", Color(glow.r, glow.g, glow.b, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)
	label.add_theme_constant_override("shadow_outline_size", RANK_OUTLINE + 8)
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.07, 0.05, 0.06, 0.96)
	look.border_color = glow
	look.set_border_width_all(6 if rank.length() > 1 or rank == "S" else 4)
	look.set_corner_radius_all(int(SEAL_SIZE * 0.5))
	look.shadow_color = Color(glow.r, glow.g, glow.b, 0.55)
	look.shadow_size = 34
	_seal.add_theme_stylebox_override("panel", look)
	var embers := int(RANK_EMBER_AMOUNT.get(rank, 0))
	_rank_embers.amount = maxi(embers, 1)
	_rank_embers.color = fill
	_rank_embers.emitting = false
	_seal.pivot_offset = Vector2(SEAL_SIZE, SEAL_SIZE) * 0.5
	if _rank_tween != null and _rank_tween.is_valid():
		_rank_tween.kill()
	_seal.scale = Vector2.ONE * RANK_POP_FROM
	_seal.modulate.a = 0.0
	_rank_tween = create_tween()
	_rank_tween.set_parallel(true)
	_rank_tween.tween_property(_seal, "scale", Vector2.ONE, RANK_POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rank_tween.tween_property(_seal, "modulate:a", 1.0, RANK_POP_TIME * 0.5)
	if embers > 0:
		_rank_tween.chain().tween_callback(func() -> void: _rank_embers.emitting = true)

func _build_once() -> void:
	if restart_button != null:
		return
	# Light backdrop everywhere, a darker gradient only under the right-hand panel: the figure stays readable.
	var wash := ColorRect.new()
	wash.color = Color(0.02, 0.015, 0.03, 0.28)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.02, 0.015, 0.03, 0.0))
	ramp.set_color(1, Color(0.02, 0.015, 0.03, 0.88))
	var ramp_tex := GradientTexture2D.new()
	ramp_tex.gradient = ramp
	ramp_tex.fill_from = Vector2(0.0, 0.0)
	ramp_tex.fill_to = Vector2(0.45, 0.0)
	shade.texture = ramp_tex
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_left = SHADE_START
	shade.offset_left = 0.0
	hero = AshHeroPreview.new()
	if PlaytestSession.is_campaign():
		hero.fighter_override = CharacterRegistry.campaign_fighter()
		if hero.fighter_override == VeyrChapter.FIGHTER_ID:
			hero.skin_override = VeyrChapter.skin()
	hero.yaw_degrees = 28.0
	add_child(hero)
	hero.anchor_left = 0.0
	hero.anchor_right = 0.0
	hero.anchor_top = 0.08
	hero.anchor_bottom = 1.0
	hero.offset_top = 0.0
	hero.offset_bottom = 0.0
	var edge := HBoxContainer.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var left_space := Control.new()
	left_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edge.add_child(left_space)
	_panel = PanelContainer.new()
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel.add_theme_stylebox_override("panel", AshUiTheme.panel_style())
	edge.add_child(_panel)
	var right_margin := Control.new()
	right_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_margin.custom_minimum_size = Vector2(PANEL_EDGE_MARGIN, 0)
	edge.add_child(right_margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)

	# Header: the rank seal beside the title, the cause of defeat and the records line.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 22)
	box.add_child(header)
	_seal_col = VBoxContainer.new()
	_seal_col.add_theme_constant_override("separation", 4)
	header.add_child(_seal_col)
	_seal = PanelContainer.new()
	_seal.custom_minimum_size = Vector2(SEAL_SIZE, SEAL_SIZE)
	_seal_col.add_child(_seal)
	var rank_label := _label("D", SEAL_FONT, AshUiTheme.GOLD, true)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seal.add_child(rank_label)
	_rank_embers = _make_embers()
	_seal.add_child(_rank_embers)
	_rank_embers.position = Vector2(SEAL_SIZE, SEAL_SIZE) * 0.5
	rows["rank"] = rank_label
	var seal_caption := _label("STYLE", 11, AshUiTheme.MUTED)
	seal_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_col.add_child(seal_caption)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_theme_constant_override("separation", 8)
	header.add_child(titles)
	_chapter_name = _label("", 18, AshUiTheme.EMBER)
	_chapter_name.visible = false
	titles.add_child(_chapter_name)
	title_label = _label("", 48, AshUiTheme.GOLD, true)
	titles.add_child(title_label)
	_chapter_receipt = _label("", 22, AshUiTheme.INK)
	_chapter_receipt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chapter_receipt.visible = false
	titles.add_child(_chapter_receipt)
	_chapter_style_row = HBoxContainer.new()
	_chapter_style_row.name = "ChapterStyleRow"
	_chapter_style_row.add_theme_constant_override("separation", 10)
	_chapter_style_row.visible = false
	titles.add_child(_chapter_style_row)
	_chapter_style_row.add_child(ICON.make(&"star", 22.0, AshUiTheme.GOLD))
	_chapter_style_row.add_child(_label("CHAPTER STYLE", 14, AshUiTheme.MUTED))
	_chapter_rank_label = _label("", 44, AshUiTheme.GOLD, true)
	_chapter_style_row.add_child(_chapter_rank_label)
	_chapter_best_label = _label("", 18, AshUiTheme.INK)
	_chapter_style_row.add_child(_chapter_best_label)
	_chapter_new_best = _label("NEW BEST", 13, AshUiTheme.GOLD)
	_chapter_new_best.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chapter_new_best.add_theme_stylebox_override("normal", _pill_style(AshUiTheme.GOLD))
	_chapter_style_row.add_child(_chapter_new_best)
	_chapter_reward = _label("", 18, AshUiTheme.GOLD, true)
	_chapter_reward.name = "ChapterReward"
	_chapter_style_row.add_child(_chapter_reward)
	_defeat_reason_row = HBoxContainer.new()
	_defeat_reason_row.add_theme_constant_override("separation", 8)
	_defeat_reason_row.visible = false
	titles.add_child(_defeat_reason_row)
	_defeat_reason_row.add_child(ICON.make(&"skull", 22.0, AshUiTheme.CRIMSON))
	_defeat_reason_label = _label("", 18, AshUiTheme.CRIMSON)
	_defeat_reason_label.clip_text = true
	_defeat_reason_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defeat_reason_row.add_child(_defeat_reason_label)
	best_row = HBoxContainer.new()
	best_row.visible = false
	best_row.add_theme_constant_override("separation", 8)
	titles.add_child(best_row)
	best_row.add_child(ICON.make(&"star", 20.0, AshUiTheme.GOLD))
	best_row.add_child(_label("BEST", 14, AshUiTheme.MUTED))
	best_label = _label("", 22, AshUiTheme.INK, true)
	best_row.add_child(best_label)
	new_best_label = _label("NEW BEST", 13, AshUiTheme.GOLD)
	new_best_label.add_theme_stylebox_override("normal", _pill_style(AshUiTheme.GOLD))
	new_best_label.visible = false
	best_row.add_child(new_best_label)

	# Stat tiles: icon, number, caption.
	_stats_grid = GridContainer.new()
	_stats_grid.columns = GRID_COLUMNS
	_stats_grid.add_theme_constant_override("h_separation", 8)
	_stats_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_stats_grid)
	for entry: Array in STATS:
		var value_out: Array = []
		var caption_out: Array = []
		var tile := _tile(entry[1], entry[2], entry[3], value_out, caption_out)
		_stats_grid.add_child(tile)
		rows[entry[0]] = value_out[0]
		_tiles[entry[0]] = tile
		if entry[0] == "time":
			_time_name_label = caption_out[0]

	_chapter_time_note = _label("", 16, AshUiTheme.MUTED)
	_chapter_time_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chapter_time_note.visible = false
	box.add_child(_chapter_time_note)
	_chapter_combat_note = _label("", 18, AshUiTheme.GOLD)
	_chapter_combat_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chapter_combat_note.visible = false
	box.add_child(_chapter_combat_note)
	# Defeat tip: one short line behind an icon, the full text on hover.
	_defeat_tip_row = HBoxContainer.new()
	_defeat_tip_row.visible = false
	_defeat_tip_row.add_theme_constant_override("separation", 8)
	box.add_child(_defeat_tip_row)
	_defeat_tip_row.add_child(ICON.make(&"book", 18.0, AshUiTheme.MUTED))
	_defeat_tip_label = _label("", 15, AshUiTheme.MUTED)
	_defeat_tip_label.clip_text = true
	_defeat_tip_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_defeat_tip_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_defeat_tip_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defeat_tip_label.visible = false
	_defeat_tip_row.add_child(_defeat_tip_label)

	economy_box = VBoxContainer.new()
	economy_box.add_theme_constant_override("separation", 8)
	economy_box.visible = false
	box.add_child(economy_box)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	box.add_child(gap)
	_chapter_action_hint = _label("", 16, AshUiTheme.INK)
	_chapter_action_hint.name = "ChapterActionHint"
	_chapter_action_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chapter_action_hint.visible = false
	box.add_child(_chapter_action_hint)
	garden_button = _button(box, "CONTINUE TO THE GARDEN", func() -> void: garden_requested.emit())
	garden_button.visible = false
	_button_icon(garden_button, &"chevron_right")
	morthis_button = _button(box, "CONTINUE TO THE DEAD CITY", func() -> void: morthis_requested.emit())
	morthis_button.visible = false
	_button_icon(morthis_button, &"chevron_right")
	bragor_button = _button(box, "CONTINUE TO THE FOUNDRY", _continue_region)
	bragor_button.visible = false
	_button_icon(bragor_button, &"chevron_right")
	restart_button = _button(box, "RESTART", _on_primary_pressed)
	menu_button = _button(box, "MAIN MENU", _on_secondary_pressed)
	retry_button = menu_button
	_restart_icon = _button_icon(restart_button, &"play")
	_menu_icon = _button_icon(menu_button, &"exit")
	weapon_rank_box = VBoxContainer.new()
	weapon_rank_box.name = "WeaponRanks"
	weapon_rank_box.add_theme_constant_override("separation", 2)
	weapon_rank_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon_rank_box.visible = false
	add_child(weapon_rank_box)
	weapon_rank_box.anchor_top = 1.0
	weapon_rank_box.anchor_bottom = 1.0
	weapon_rank_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	weapon_rank_box.offset_top = -RANK_BOX_MARGIN
	weapon_rank_box.offset_bottom = -RANK_BOX_MARGIN
	get_viewport().size_changed.connect(layout_hero)
	layout_hero()

## Few embers rising off the S / SS seal. One emitter, fixed small pool, reused: no per-frame allocation.
func _make_embers() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = 1
	p.lifetime = 1.4
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = SEAL_SIZE * 0.45
	p.direction = Vector2.UP
	p.spread = 35.0
	p.gravity = Vector2(0, -40)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	return p

## Seats the figure on the left, right-aligned against the stat panel (fixed gap), never under it. The panel itself
## is pinned to the right edge, so the figure gets the whole left side, clamped to HERO_MAX_WIDTH.
func layout_hero() -> void:
	if hero == null or _panel == null:
		return
	var width := get_viewport().get_visible_rect().size.x
	var panel_left := width - PANEL_EDGE_MARGIN - _panel.get_combined_minimum_size().x
	var right := maxf(panel_left - HERO_PANEL_GAP, 0.0)
	var hero_width := clampf(width * HERO_WIDTH_FRACTION, HERO_MIN_WIDTH, HERO_MAX_WIDTH)
	hero.offset_right = right
	hero.offset_left = maxf(right - hero_width, 0.0)
	weapon_rank_box.offset_left = RANK_BOX_MARGIN
	weapon_rank_box.offset_right = maxf(panel_left - RANK_BOX_MARGIN, RANK_BOX_MIN_WIDTH)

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

## A glyph pinned to the right edge of a button.
func _button_icon(button: Button, kind: StringName) -> Control:
	var icon: Control = ICON.make(kind, 24.0, AshUiTheme.EMBER)
	button.add_child(icon)
	icon.anchor_left = 1.0
	icon.anchor_right = 1.0
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = -42.0
	icon.offset_right = -18.0
	icon.offset_top = -12.0
	icon.offset_bottom = 12.0
	return icon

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
