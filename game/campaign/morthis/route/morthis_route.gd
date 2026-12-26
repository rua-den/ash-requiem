extends "res://game/campaign/campaign_route.gd"
## Morthis (campaign_stage 5): terrain, checkpoints, Kagari's button, the finds, the two at the well, what is said
## and the way from the far gate to the ending. The fights are morthis_field.gd's. MorthisChapter holds the run
## across scene changes; only that run is saved.
## The place, the companion and the foes are other folders' scenes, reached through paths so a smoke can stand in.

const Run := preload("res://game/campaign/morthis/logic/run.gd")
const Field := preload("res://game/campaign/morthis/route/morthis_field.gd")
const Lines := preload("res://game/campaign/morthis/route/morthis_lines.gd")
const Passage := preload("res://game/campaign/veyr/passage.gd")
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
const CommandBadge := preload("res://game/campaign/morthis/route/command_badge.gd")

static var layout_path := "res://game/campaign/morthis/terrain/layout.gd"
static var art_path := "res://game/campaign/morthis/art/morthis_art.gd"
static var companion_path := "res://game/campaign/morthis/companion/companion.tscn"

const REACH_M := 2.45
const LABEL_HEIGHT_M := 2.6
const ENDING_LAYER := 90
## The interaction of the two at the well, and the finds. Nothing here is saved.
const TWO := "two_at_well"
const NAMES := {
	"two_at_well": "Cut their string", "plate_688": "A plate on the stones", "plate_702": "A plate on the stones",
	"small_bell": "A small bell",
}
const OBJECTIVES := {
	"10a": "One soldier   /   which hit ends him?",
	"10b": "Who deserves the heavy blow?",
	"10c": "One is holding the others",
	"W": "The two at the well",
	"10d": "Hold them, then strike",
	"10e": "Whom should she pull?",
	"10f": "Everything you have learned",
	"10z": "Morthis",
}
const CHECKPOINT_COURT := "M5_COURT"
const UNCUT_FALLS := 3
const FREED_SOULS := 3
const FREED_SOUL_BONUS_TICKS := 240
const EDGE_WINDOW_TICKS := AshSoulDirector.EDGE_WINDOW_TICKS
const COMMAND := &"character_ability"

enum Knot { NONE, ASKED, MARKED, AIMING, SHOT, DONE }

var run: Run
var layout: Node3D
var field: Field
var companion: Node3D
var subtitles: AshCampaignSubtitles

var _arena: Node3D
var _stage: int
var _labels: Dictionary[String, Label3D] = {}
var _hint: Label
var _badge: CommandBadge
var _command_key: String
var _pad_mode: bool
var _two: Array[Node3D] = []
var _pending: Array[Node] = []
var _retry_left := 0.0
## Ticks until the finished chapter leaves the map; negative while it is not finished.
var _end_left := -1.0
var _checkpoint := ""
var _last_group := ""
var _last_attempt := 0
var _story: AshGardenArrow
var _said: Dictionary[String, bool] = {}
var _commanded := false
var _knot := Knot.NONE
var _knot_at := Vector3.ZERO
var _knot_left := 0.0
## A variable, so the knot's waits are read from the resource when used (a const's members are fixed at compile time).
var _tuning: Field.Tuning = Field.TUNING
var _input_revision := -1
var _key := KEY_G
var _pad := JOY_BUTTON_DPAD_DOWN
var _prompt := ""
var _falls := 0
var _pressed := false

func _init(arena: Node3D, stage: int) -> void:
	_arena = arena
	_stage = stage
	run = MorthisChapter.for_map(stage)
	layout = (load(layout_path) as GDScript).new()

# ---- what the arena asks -----------------------------------------------------

func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	var encounter := AshEncounterDef.new()
	encounter.id = MorthisChapter.ID
	return encounter

func build_art() -> void:
	layout.name = "MorthisMap"
	_arena.add_child(layout)
	layout.call(&"build", _stage)
	if ResourceLoader.exists(art_path):
		(load(art_path) as GDScript).call(&"dress", layout, _stage)
	for id: String in NAMES:
		if _has(id):
			_labels[id] = Passage.label_at(layout, NAMES[id], _point(id) + Vector3.UP * LABEL_HEIGHT_M)
			_labels[id].hide()

func place_player(motor: CharacterBody3D) -> Vector3:
	var id := run.retry_checkpoint()
	if MorthisChapter.arrival != "":
		id = MorthisChapter.arrival
		MorthisChapter.arrival = ""
	if not _has(id):
		id = "map_entry"
	motor.global_position = _point(id) + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.reset_physics_interpolation()
	return motor.global_position

func fence_mask() -> int:
	var script: Script = layout.get_script()
	while script != null:
		var constants := script.get_script_constant_map()
		if constants.has("PLAYER_FENCE_LAYER"):
			return constants["PLAYER_FENCE_LAYER"]
		script = script.get_base_script()
	return 0

func start() -> void:
	_refresh_inputs()
	subtitles = AshCampaignSubtitles.new()
	_arena.add_child(subtitles)
	subtitles.hold = _boss_telling
	subtitles.avoid(_arena.player.motor)
	_build_hint()
	_spawn_companion(_point("kagari_start") if _has("kagari_start") else _arena.player.motor.global_position)
	field = Field.new(_arena, layout, run)
	field.still_query = _still_holds
	field.boss_down.connect(_on_boss_down)
	field.boss_woken.connect(_on_boss_woken)
	field.boss_dropped.connect(_end_knot)
	field.puppet_slack.connect(_on_puppet_slack)
	field.puppet_cut.connect(_on_puppet_cut)
	field.summoned.connect(_on_summoned)
	_build_two()
	_checkpoint = run.local_checkpoint()
	if run.chapter_complete:
		_end_left = 1.0
		return
	var fresh: bool = _checkpoint == "M5_ENTRY"
	_arena.hud.flash("MORTHIS  /  THE CITY OF THE DEAD" if fresh else _checkpoint_line(), 2.5)
	if fresh and run.cleared_groups.is_empty():
		_loose_the_arrow()

func advance(delta: float) -> void:
	if _input_revision != InputSettings.revision or _pad_mode != AshTutorialKeys.pad_mode():
		_refresh_inputs()
	var pressed := _interact_pressed()
	if not field.error.is_empty():
		_hint.text = field.error
		return
	if _end_left >= 0.0:
		if _end_left > 0.0:
			if is_instance_valid(companion):
				companion.call(&"step", delta)
			_end_left -= AshGardenClock.ticks(delta)
			if _end_left <= 0.0:
				_finish_chapter()
		return
	var foot: Vector3 = _arena.player.motor.global_position
	_step_companion(delta)
	_step_knot(delta)
	field.tick(foot, delta)
	_observe_group()
	_show_badge()
	_watch_story(foot)
	var nearest := _nearby(foot)
	if not _pending.is_empty() or field.save_failed:
		_hint.text = "SAVE FAILED   /   trying again   (%s to retry now)" % _prompt
		_retry_left -= AshGardenClock.ticks(delta)
		if not _pending.is_empty() and (pressed or _retry_left <= 0.0):
			_retry_deaths()
		return
	if _knot == Knot.ASKED:
		_hint.text = "%s    ·    Mark the last knot" % _command_key
	elif not nearest.is_empty() and run.active_group.is_empty():
		_hint.text = _prompt + "    ·    " + NAMES[nearest]
		if pressed:
			interact(nearest)
	else:
		_hint.text = _objective()

func note_death(enemy: Node) -> Dictionary:
	var result := field.note_death(enemy)
	if result.error != OK:
		enemy.set_physics_process(false)  # hold the body: it stays on the roster until the run takes it
		if not _pending.has(enemy):
			_pending.append(enemy)
			_retry_left = Field.TUNING.save_retry_ticks
	elif result.accepted:
		_pending.erase(enemy)
		if result.group_cleared:
			# Observe here: a same-tick next entry would hide this from advance().
			_observe_group()
			_refresh()
		if result.boss_subdued:
			_end_left = Field.TUNING.end_delay_ticks
			_hint.text = ""
			if _badge != null:
				_badge.hide()
	return result

func recover_fall(enemy: Node3D) -> void:
	var at: Vector3 = enemy.get_meta(&"morthis_spawn", _point("map_entry"))
	enemy.set_meta(&"veyr_ground", at.y)
	enemy.global_position = at
	enemy.reset_physics_interpolation()

func cleared() -> bool:
	return run.chapter_complete

## Count authored foes Kane defeated across retries. Released puppets have no soul credit.
func unique_kills() -> int:
	var total: int = 0
	for id: String in Run.DATA.groups:
		if Run.DATA.is_boss(id):  # Morthis is subdued, never a kill
			continue
		for actor: Dictionary in run.actors(id):
			if run.has_soul_credit(actor["id"]):
				total += 1
	return total

func local_checkpoint() -> String:
	return run.local_checkpoint()

## The last word on the summary of a lost run: the tip that fits what was not tried.
func include_earlier_maps(summary: Dictionary) -> void:
	if String(summary.get("outcome", "")) == "DEFEAT":
		summary["defeat_tip"] = "Cut the string, not the soldier." if _commanded \
			else "Hold them with Kagari, then use the heavy."

# ---- Kagari --------------------------------------------------------------------

func _spawn_companion(at: Vector3) -> void:
	var packed := load(companion_path) as PackedScene if ResourceLoader.exists(companion_path) else null
	var script: Script = null
	if packed != null:
		var state := packed.get_state()
		for i in state.get_node_property_count(0):
			if state.get_node_property_name(0, i) == &"script":
				script = state.get_node_property_value(0, i)
	if script == null:
		push_error("Missing companion " + companion_path)
		return
	companion = script.call(&"spawn", _arena, at)
	_wire_offer()
	_build_badge()

## Offering souls: the soul director switches the hold on and asks her how long and whether she can take.
func _wire_offer() -> void:
	if _arena.souls.has_method(&"offer_to"):
		_arena.souls.call(&"offer_to", companion)

func _still_holds(at: Vector3) -> bool:
	return is_instance_valid(companion) and bool(companion.call(&"holds", at))

func _step_companion(delta: float) -> void:
	var collector: Node = _arena.player.collector
	var now := int(collector.get("collector_tick"))
	var command := false
	while not collector.consume_edge(COMMAND, "pressed", now - EDGE_WINDOW_TICKS, now).is_empty():
		command = true
	if not is_instance_valid(companion):
		return
	if command and not _arena.player.is_dead():
		if _knot == Knot.ASKED:
			_mark_knot()
		elif not bool(companion.get(&"hushed")):
			var outcome := String(companion.call(&"command"))
			if outcome in ["still", "pull"]:
				_commanded = true
			elif outcome == "not_ready":
				_arena.hud.flash("KAGARI IS NOT READY", 0.8)
			elif outcome == "refused":
				var state: Dictionary = companion.call(&"command_state")
				var reason: String = state.get("reason", "")
				_arena.hud.flash(reason if not reason.is_empty() else "SHE CANNOT PULL THAT", 0.8)
	companion.call(&"step", delta)

func _build_badge() -> void:
	var overlay := CanvasLayer.new()
	overlay.name = "CompanionBadge"
	_arena.add_child(overlay)
	_badge = CommandBadge.new()
	overlay.add_child(_badge)
	# Where the HUD shows a fighter's ability; Kane has none.
	_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_badge.offset_left = 370
	_badge.offset_right = 590
	_badge.offset_top = -74
	_badge.offset_bottom = -12

## The last knot owns the command button even if Still was already recharging.
func _show_badge() -> void:
	if _badge == null or not is_instance_valid(companion) or _end_left >= 0.0:
		return
	var state: Dictionary
	match _knot:
		Knot.ASKED:
			state = {"phase": "knot", "seconds_left": _knot_left / AshGardenClock.PER_SECOND,
				"ratio": _knot_left / maxf(1.0, _tuning.knot_auto_mark_ticks), "reason": ""}
		Knot.MARKED, Knot.AIMING, Knot.SHOT:
			state = {"phase": "arrow", "seconds_left": 0.0, "ratio": 0.0, "reason": ""}
		_:
			state = companion.call(&"command_state")
	_badge.set_command(state, _command_key)

# ---- the boss and the last knot ------------------------------------------------

func _on_boss_woken(boss: Node) -> void:
	subtitles.avoid(boss, -1.0, 3.6)
	boss.connect(&"phase_changed", func(phase: int) -> void:
		if phase == 2:
			_free_souls(boss)
			_say("phase_two"))
	boss.connect(&"last_knot", _on_last_knot)
	_say("bell_court")
	_say("phase_one")
	if not run.cleared_groups.has("W"):
		_say("those_two")

## The gate shakes loose souls he was keeping, once a fight: nothing he raises leaves any, so this is the one breath in
## it, to heal with or to give to Kagari.
func _free_souls(boss: Node3D) -> void:
	var souls: AshSoulDirector = _arena.souls
	for i in FREED_SOULS:
		var at := boss.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / FREED_SOULS) * 1.6
		var id := souls.rules.spawn(at, souls.rules.tuning.grunt_value, souls.tick, FREED_SOUL_BONUS_TICKS)
		souls.soul_dropped.emit(id, souls.rules.tuning.grunt_value, int(boss.get("stable_id")), souls.rules.souls.size())

## No line starts while his warning is up, wherever Kane stands (his threat only speaks for a Kane inside the mark).
func _boss_telling() -> bool:
	var boss: Node = field.boss if field != null else null
	if not is_instance_valid(boss) or not boss.has_method(&"get_threat"):
		return false
	return String(boss.call(&"get_state_label")).begins_with("tell") or bool(boss.call(&"get_threat").get("threatening", false))

func _on_last_knot(at: Vector3) -> void:
	_knot = Knot.ASKED
	_knot_at = at
	_knot_left = _tuning.knot_auto_mark_ticks
	if is_instance_valid(companion):
		companion.set(&"hushed", true)
	_say("knot_asked")

func _mark_knot() -> void:
	_knot = Knot.MARKED
	_knot_left = _tuning.knot_hesitate_ticks
	_say("knot_marked")

## Each step runs out by itself, so the hesitation always ends.
func _step_knot(delta: float) -> void:
	if _knot == Knot.NONE or _knot == Knot.DONE:
		return
	_knot_left -= AshGardenClock.ticks(delta)
	if _knot_left > 0.0:
		return
	match _knot:
		Knot.ASKED:
			_mark_knot()
		Knot.MARKED:
			_knot = Knot.AIMING
			_knot_left = _tuning.knot_shot_ticks
			_say("knot_let_go")
		Knot.AIMING:
			_knot = Knot.SHOT
			_knot_left = _tuning.knot_arrow_ticks
			if not is_instance_valid(companion):
				_cut_knot()
				return
			companion.connect(&"arrow_landed", _on_arrow_landed, CONNECT_ONE_SHOT)
			companion.call(&"shoot_at", _knot_at)
		Knot.SHOT:
			_cut_knot()

func _on_arrow_landed(_at: Vector3) -> void:
	if _knot == Knot.SHOT:
		_cut_knot()

func _cut_knot() -> void:
	_knot = Knot.DONE
	_quiet_companion()
	if is_instance_valid(field.boss):
		field.boss.call(&"knot_cut")

## The fight that held the knot is gone.
func _end_knot() -> void:
	_knot = Knot.NONE
	_quiet_companion()

func _quiet_companion() -> void:
	if not is_instance_valid(companion):
		return
	companion.set(&"hushed", false)
	if companion.is_connected(&"arrow_landed", _on_arrow_landed):
		companion.disconnect(&"arrow_landed", _on_arrow_landed)

## Morthis yields: his strings are let go first, then the run takes it as his group's end. Nothing counts, drops or
## shows a kill.
func _on_boss_down(body: Node) -> void:
	_end_knot()
	field.release_summons()
	if not note_death(body).accepted:
		return
	_arena.selector.note_target_defeated(int(body.get("stable_id")))
	_arena.grunts.erase(body)
	_arena._refresh_candidates()

# ---- what is said ----------------------------------------------------------------

## Each moment once per visit to the map.
func _say(moment: String) -> void:
	if _said.has(moment):
		return
	_said[moment] = true
	for entry: Array in Lines.LINES[moment]:
		subtitles.say(entry[0], entry[1])

## Falls in a row with no string cut: a Kane who only strikes light would fight the same body for ever. Under a living
## holder a heavy blow drops a body too, so those falls say nothing.
func _on_puppet_slack(body: Node) -> void:
	var strings: Variant = body.get("_strings")
	if strings == null or not strings._holder_stands():
		_falls += 1
	_say("first_fall")

func _on_puppet_cut(_body: Node) -> void:
	_falls = 0
	if run.active_group != "10a":
		_say("first_cut")

## The one with his comrade's plate: the first time Kane hits him.
func _on_summoned(body: Node, tag: String) -> void:
	if not tag.contains("0730") or not body.has_signal(&"hit_taken"):
		return
	var heard := func(_enemy: Node, _event: Dictionary) -> void: _say("not_him")
	body.connect(&"hit_taken", heard, CONNECT_ONE_SHOT)

func _on_group_started(id: String) -> void:
	_falls = 0
	match id:
		"10b":
			_say("tombs")
		"10c":
			_say("holder")
		"10d":
			_say("zone")
			if _said.has("two_near") and not run.cleared_groups.has("W"):
				_say("two_passed")

func _on_group_cleared(id: String) -> void:
	match id:
		"10a":
			_say("stair")
			if is_instance_valid(_story):
				_story.clear()
		"W":
			_say("two_cut")
		"10e":
			_say("hearts")

## An arrow flies at Kane and is held at her rim. It is given no player, so it can never hit anyone.
func _loose_the_arrow() -> void:
	if not _has("arrow_from"):
		_say("opening")
		return
	var from: Vector3 = _point("arrow_from") + Vector3.UP * ARROW.height_m
	var foot: Vector3 = _arena.player.motor.global_position
	var to := Vector3(foot.x, from.y, foot.z)
	var flight := ARROW.duplicate() as AshGardenArrowDef
	flight.range_m = maxf(from.distance_to(to) - Field.TUNING.arrow_stop_m, 0.5) + 1.0
	_story = AshGardenArrow.spawn(_arena, flight, from, to - from, null)
	(_story.get_node("Lane") as Node3D).hide()  # a red lane means harm; this one is stopped
	field.kept.append(_story)

func _watch_story(foot: Vector3) -> void:
	if is_instance_valid(_story) and not _story.is_held() and _story.remaining_m() <= 1.0:
		_story.hold()
		_say("opening")
	if _has(TWO) and run.group_state("W") == "ready" \
			and Vector2(foot.x - _point(TWO).x, foot.z - _point(TWO).z).length() <= Field.TUNING.well_near_m:
		_say("two_near")

# ---- interactions ------------------------------------------------------------

## The two at the well and the finds. False when it is not offered or out of reach.
func interact(id: String) -> bool:
	if not run.active_group.is_empty() or not _labels.has(id) or not _offered(id) \
			or _arena.player.motor.global_position.distance_to(_point(id)) > REACH_M:
		_log_interaction(id, "refused")
		return false
	if id == TWO:
		if not field.start_group("W"):
			_log_interaction(id, "refused")
			return false
		_drop_two()
	else:
		_said.erase(id)
		_say(id)
		_said["read_" + id] = true
	_log_interaction(id, "ok")
	return true

func _offered(id: String) -> bool:
	if id == TWO:
		return run.group_state("W") == "ready"
	return not _said.has("read_" + id)

func _nearby(foot: Vector3) -> String:
	var nearest := ""
	var best := REACH_M * REACH_M
	for id: String in _labels:
		var distance := foot.distance_squared_to(_point(id))
		_labels[id].visible = distance < 64.0 and run.active_group.is_empty() and _offered(id)
		if _labels[id].visible and distance <= best:
			best = distance
			nearest = id
	return nearest

func _log_interaction(id: String, outcome: String) -> void:
	if _arena.logger != null:
		_arena.logger.log_interaction(id, outcome, _arena.player.motor.global_position)

# Campaign-only interaction. Preserve existing Lab bindings, including legacy custom controls. Pick a free input and
# display its actual name after rebinding.
func _refresh_inputs() -> void:
	_input_revision = InputSettings.revision
	_pad_mode = AshTutorialKeys.pad_mode()
	var bindings: Array[String] = AshTutorialKeys.shown(COMMAND)
	_command_key = bindings[0] + bindings[1]
	if _command_key.is_empty():
		_command_key = "?"
	for key: int in [KEY_G, KEY_E, KEY_F, KEY_Y, KEY_U, KEY_O, KEY_P, KEY_BRACKETRIGHT]:
		if InputSettings.key_conflict("", key).is_empty():
			_key = key as Key
			break
	_pad = JOY_BUTTON_INVALID
	_prompt = OS.get_keycode_string(_key)
	for button: int in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_MISC1]:
		var id := "b%d" % button
		if InputSettings.pad_conflict("", id).is_empty():
			_pad = button as JoyButton
			_prompt += " / " + InputSettings.pad_text(id)
			break

func _interact_pressed() -> bool:
	var down := Input.is_physical_key_pressed(_key)
	if _pad != JOY_BUTTON_INVALID:
		for device in Input.get_connected_joypads():
			down = down or Input.is_joy_button_pressed(device, _pad)
	var pressed := down and not _pressed
	_pressed = down
	return pressed

# ---- state on screen ---------------------------------------------------------

func _refresh() -> void:
	var checkpoint := run.local_checkpoint()
	if checkpoint == _checkpoint:
		return
	_checkpoint = checkpoint
	_arena.hud.flash(_checkpoint_line(), 1.5)
	if _arena.logger != null:
		_arena.logger.log_checkpoint(_checkpoint)
	if checkpoint == CHECKPOINT_COURT and not _said.has("read_plate_688") and not _said.has("read_plate_702"):
		_say("no_plate")

func _checkpoint_line() -> String:
	return "CHECKPOINT  /  " + Run.DATA.checkpoint_name(_checkpoint).to_upper()

## Attempt numbers tell a re-entry of the same group apart from a group that never ended.
func _observe_group() -> void:
	var group := run.active_group
	if group == _last_group and (group.is_empty() or run.active_attempt == _last_attempt):
		return
	_pending.clear()  # a failed death belongs to its attempt; its body has gone home
	var logger: PlaytestLogger = _arena.logger
	if not _last_group.is_empty():
		var won := run.cleared_groups.has(_last_group)
		if logger != null:
			logger.log_group("group_clear" if won else "group_retreat", _last_group, false)
		if won:
			_on_group_cleared(_last_group)
			_refresh()
		else:
			if is_instance_valid(companion):
				companion.call(&"clear")
			if _last_group == "W":
				_restore_two()
	_last_group = group
	_last_attempt = run.active_attempt
	if not group.is_empty():
		if logger != null:
			logger.log_group("group_start", group, false)
		_on_group_started(group)

func _objective() -> String:
	if not run.active_group.is_empty():
		if _falls >= UNCUT_FALLS:
			var key: String = InputSettings.get_binding_text("heavy_attack")
			var pad: String = InputSettings.get_pad_text("heavy_attack")
			return "Light hits leave the string intact   ·   Use Heavy [%s / %s] to cut it" % [key, pad]
		if run.active_group == "10e" and _badge != null:
			match _badge.phase:
				"still":
					return "[%s]   Still time around your target" % _command_key
				"pull":
					if _badge.pull_available():
						return "[%s]   Pull one enemy into the circle" % _command_key
					return "Aim at a nearby enemy to pull them in"
				"recharge":
					return "Tap [%s] to heal   ·   Hold to recharge Kagari" % AshTutorialKeys.both("absorb_souls")
		return OBJECTIVES.get(run.active_group, "Clear the watch")
	var clear := run.cleared_groups
	if not clear.has("10b"):
		return "Go down through the far gate"
	if not clear.has("10c"):
		return "Follow the street of tombs"
	if not clear.has("10e"):
		return "Cross the well bridge"
	if not clear.has("10f"):
		return "Follow the lower street"
	return "The bell court is ahead"

func _build_hint() -> void:
	var overlay := CanvasLayer.new()
	overlay.name = "ChapterObjective"
	_arena.add_child(overlay)
	_hint = Label.new()
	overlay.add_child(_hint)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 17)
	_hint.add_theme_color_override("font_color", Color("#ffe5b5"))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_top = 27
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH

# ---- the two at the well -------------------------------------------------------

## They lean on each other and never attack: two puppet bodies that are only looked at.
func _build_two() -> void:
	if not _has(TWO) or run.cleared_groups.has("W"):
		return
	var scene := load(Field.scene_paths["g"]) as PackedScene
	for side: float in [-0.45, 0.45]:
		var body := scene.instantiate() as Node3D
		body.name = "TwoAtWell%d" % _two.size()
		body.position = _point(TWO) + Vector3(side, 0.0, 0.0)
		layout.add_child(body)
		body.process_mode = Node.PROCESS_MODE_DISABLED
		body.rotation = Vector3(0.0, -signf(side) * PI * 0.5, signf(side) * 0.22)  # facing and leaning in
		var hurtbox := body.get_node_or_null("Hurtbox") as Area3D
		if hurtbox != null:
			hurtbox.collision_layer = 0
			hurtbox.monitorable = false
		for mark: String in ["HealthBar", "Telegraph"]:
			var node := body.get_node_or_null(mark) as Node3D
			if node != null:
				node.hide()
		_two.append(body)

func _drop_two() -> void:
	for body: Node3D in _two:
		body.queue_free()
	_two.clear()

## A retreat from their fight puts them back.
func _restore_two() -> void:
	if _two.is_empty() and run.active_group != "W":
		_build_two()

# ---- leaving -----------------------------------------------------------------

## Morthis is down and the run holds it: the ending plays over the stopped arena, then Results shows this run.
## Leaving from the scene loses nothing: a Campaign run banks no record, Cinders or Mastery.
func _finish_chapter() -> void:
	_hint.hide()
	subtitles.clear()
	if not run.ending_pending or MorthisChapter.ending_scene.is_empty():
		_arena._on_encounter_completed()
		return
	var layer := CanvasLayer.new()
	layer.name = "Ending"
	layer.layer = ENDING_LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var scene: Node = (load(MorthisChapter.ending_scene) as PackedScene).instantiate()
	var tree := _arena.get_tree()
	Engine.time_scale = 1.0
	tree.paused = true
	_arena.add_child(layer)
	layer.add_child(scene)
	scene.connect(&"finished", func() -> void:
		layer.queue_free()
		tree.paused = false
		_arena._on_encounter_completed())

func _retry_deaths() -> void:
	_retry_left = Field.TUNING.save_retry_ticks
	for body: Node in _pending.duplicate():
		if not is_instance_valid(body) or not _arena.grunts.has(body):
			_pending.erase(body)
			continue
		body.set_physics_process(true)
		if body == field.boss:
			_on_boss_down(body)
		else:
			_arena._on_grunt_died(body)

# ---- layout ----------------------------------------------------------------------

func _point(id: String) -> Vector3:
	return layout.call(&"point", id)

func _has(id: String) -> bool:
	return (layout.get(&"points") as Dictionary).has(id)
