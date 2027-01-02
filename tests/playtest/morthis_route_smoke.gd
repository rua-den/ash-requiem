extends "res://tests/playtest/garden_save_base.gd"
## Chapter III's route in real arenas with stand-in place, foes, boss and companion: the far gate to Seal III,
## a retreat, a retry, a reopen, the holder link, the two at the well both ways, the boss's raised strings, the
## last knot and the ending. Kane is teleported and enemies are damaged directly.

const StandIns := preload("res://tests/playtest/support/morthis_stubs/stand_ins.gd")
const Field := preload("res://game/campaign/morthis/route/morthis_field.gd")
const MRun := preload("res://game/campaign/morthis/logic/run.gd")

var _checked_boss_regroup := false
var _arena: Node
var _route: Variant
var _mrun: MRun
var _morthis_path: String
var _garden_sha: String
var _said: Array[String] = []
var _kills_before_retry: int = 0

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	IsolatedUserConfig.begin("morthis_route")
	PlaytestLogger.log_dir = "user://iso_morthis_route_logs"
	_setup("morthis_route")
	_morthis_path = _save_path.replace("_garden.cfg", "_morthis.cfg")
	_reborn_garden()
	_garden_sha = FileAccess.get_sha256(_save_path)
	StandIns.use()
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	MorthisChapter.save_path = _morthis_path
	_check(MorthisChapter.unlocked(), "a reborn Kagari unlocks Morthis")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = MorthisChapter.ID
	_check(MorthisChapter.resume() == OK, "a fresh Morthis run starts")
	await _load(MorthisChapter.MAP_FIVE_SCENE)
	if _ready_route():
		await _empty_defeat_and_retry()
		await _street()
		await _strings_and_well()
		await _lower_street()
		await _boss()
	_veyr_untouched("the whole of Morthis")
	_check(FileAccess.get_sha256(_save_path) == _garden_sha, "the Garden save is byte-identical after Morthis")
	StandIns.restore()
	CampaignBook.reset()
	MorthisChapter.save_path = MorthisChapter.Run.DEFAULT_SAVE_PATH
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_wipe()
	IsolatedUserConfig.end()
	_finish("MORTHIS_ROUTE_SMOKE")

func _reborn_garden() -> void:
	var run: Run = _open()
	_clear_all(run, ["07a", "07b", "07c", "07d", "07e", "07f", "07g"])
	run.change_map(4)
	_clear_all(run, ["08a", "08b", "U1", "U2", "U3", "08c", "08d", "09"])
	_check(run.finish_rebirth() and run.kagari_reborn, "fixture Garden save holds the rebirth")

# ---- helpers -----------------------------------------------------------------

func _load(path: String) -> void:
	change_scene_to_file(path)
	await _arrive(null)

func _arrive(old: Node) -> void:
	for i in 600:
		await process_frame
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			break
	_arena = current_scene
	_route = _arena.get("_campaign_route")
	_mrun = _route.run
	input_target = _arena.player
	_route.subtitles.line_started.connect(func(speaker: String, text: String) -> void: _said.append(speaker + ": " + text))
	if not _route.subtitles.line().is_empty():
		_said.append(_route.subtitles.speaker() + ": " + _route.subtitles.line())
	await _frames(3)

func _ready_route() -> bool:
	var ok: bool = _route != null and _route.field != null and _route.field.error.is_empty()
	_check(ok, "the route is built")
	return ok

func _wait(count: int, keep_alive := true) -> void:
	for i in count:
		await physics_frame
		if keep_alive:
			_arena.player.health = _arena.player.max_health

func _go(at: Vector3) -> void:
	var motor: CharacterBody3D = _arena.player.motor
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _point(id: String) -> Vector3:
	return _route.layout.point(id)

func _alive() -> Array:
	return _arena.grunts.filter(func(e: Node) -> bool: return is_instance_valid(e) and not e.is_dead())

func _kind(letter: String) -> Array:
	return _alive().filter(func(e: Node) -> bool: return e.get_meta(&"morthis_kind", "") == letter)

func _enter(id: String) -> void:
	_go(_point(id) + Vector3(0.0, 0.0, -1.0))
	if id == "10z":
		_route.companion.global_position = _point(id) + Vector3.BACK * 2.0
		await _wait(5)
		_check(_mrun.active_group.is_empty() and _route.field.doors().is_empty(), "no premature boss/door while she is outside")
		if not _checked_boss_regroup:
			_checked_boss_regroup = true
			_route.companion.global_position = _point(id) + Vector3.FORWARD
		else:
			await _wait(150) # frozen stand-in: the open-gate regroup cannot deadlock a retry
	await _wait(8)
	_check(_mrun.active_group == id, id + " starts on entry (active '%s')" % _mrun.active_group)

func _strike(enemy: Node) -> void:
	enemy.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "heavy"})

func _win(id: String) -> void:
	for i in 40:
		if _mrun.active_group != id:
			break
		for enemy: Node in _alive():
			_strike(enemy)
		await _wait(8)
	_check(_mrun.cleared_groups.has(id), id + " is cleared")

func _fight(id: String) -> void:
	await _enter(id)
	await _win(id)

func _nothing_left(label: String) -> void:
	await _wait(3)
	var bodies := _arena.get_children().filter(func(c: Node) -> bool:
		return c.has_method("get_state_label") and c.has_method("is_dead") and c != _arena.player \
			and (c as Node3D).visible and not c.is_dead() and not c.is_queued_for_deletion())
	_check(_arena.grunts.is_empty() and bodies.is_empty(), label + ": no enemy left (%d, %d)" % [_arena.grunts.size(), bodies.size()])
	_check(_route.field.doors().is_empty() and _mrun.active_group.is_empty() and _arena.director.attacker_count() == 0,
		label + ": doors gone, run and director at rest")

## Until `moment` was spoken, or about 20 s.
func _hear(start_of_line: String) -> bool:
	for i in 1200:
		if _said.any(func(l: String) -> bool: return l.begins_with(start_of_line)):
			return true
		await _wait(1)
	return false

func _flush_lines() -> void:
	_route.subtitles.clear()

func _block(on: bool) -> void:
	var path: String = _mrun._store._staging_path
	_check((DirAccess.make_dir_absolute(path) if on else DirAccess.remove_absolute(path)) == OK, "toggle the save block")

func _saved_as_live(label: String) -> void:
	var loaded := MRun.new(_morthis_path)
	_check(loaded.load_save() == OK and loaded._snapshot() == _mrun._snapshot(), "the game killed at %s keeps it" % label)

# ---- far gate and street of tombs ---------------------------------------------

func _empty_defeat_and_retry() -> void:
	_arena._finish("DEFEAT")
	await _wait(4, false)
	_check(_arena.results.visible and _arena.results.rows["kills"].text == "0", "defeat with no kills shows zero")
	var old: Node = _arena
	_arena.results.retry_requested.emit()
	await _arrive(old)

func _command_bindings() -> void:
	var key_hint: Label = _route._badge.get_node("KeyHint")
	var original: int = InputSettings.current_key("character_ability")
	_check(InputSettings.set_binding("character_ability", KEY_F10).is_empty(), "rebind the command")
	await _wait(2)
	_check(key_hint.text == "F10", "the command badge reads a changed binding")
	var pad_event: InputEventJoypadButton = InputEventJoypadButton.new()
	pad_event.pressed = true
	pad_event.button_index = JOY_BUTTON_A
	_route._badge._input(pad_event)
	await _wait(2)
	_check(key_hint.text == AshTutorialKeys.pad_text("character_ability"), "the route switches to the pad prompt")
	InputSettings.set_binding("character_ability", original)
	var keyboard_event: InputEventKey = InputEventKey.new()
	keyboard_event.pressed = true
	keyboard_event.physical_keycode = KEY_U
	_route._badge._input(keyboard_event)
	await _wait(2)
	_check(key_hint.text == "U", "the keyboard command returns")

func _street() -> void:
	var arrow: AshGardenArrow = _route.field.kept[0] if not _route.field.kept.is_empty() else null
	_check(arrow != null and _arena.grunts.is_empty(), "an arrow flies at Kane before anything stands up")
	var health: float = _arena.player.health
	var states := {}
	var legacy_look := true
	for i in 90:
		if is_instance_valid(arrow):
			states[arrow.state] = true
			legacy_look = legacy_look and _story_arrow_legacy_look(arrow)
		await physics_frame
	_check(states.has(AshGardenArrow.State.FLYING) and states.has(AshGardenArrow.State.HELD) and legacy_look,
		"Morthis narrative flight then held rim keep original projectile art: %s" % str(states))
	_check(arrow.is_held() and _arena.player.health >= health \
		and arrow.global_position.distance_to(_arena.player.motor.global_position) > 1.0, "it is held short of him")
	_check(await _hear("KAGARI: You can still move"), "she speaks of it")
	_check(is_instance_valid(_route.companion) and _route.companion.steps > 0, "she is stepped")

	await _command_bindings()
	await _enter("10a")
	_check(_route.field.doors().size() == 1 and _arena.director.max_attackers == 1, "a door shuts, one may attack")
	var puppet: Node = _kind("g")[0]
	_route.companion.zone = AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
	_check(puppet.still_query.call(Vector3.ZERO) and not puppet.still_query.call(Vector3(9, 0, 0)),
		"still_query asks her zone")
	_key(KEY_U, true)
	await _wait(2)
	_key(KEY_U, false)
	_check(_route.companion.commands == 1, "one press is one command")
	_flush_lines()
	puppet.went_slack.emit(puppet)
	_check(await _hear("KAGARI: Someone is holding him up."), "the first fall is spoken of")
	_flush_lines()
	_check(not _route._objective().contains("Use Heavy"), "one fall says nothing yet")
	puppet.went_slack.emit(puppet)
	puppet.went_slack.emit(puppet)
	await _wait(1)
	var keyboard: String = InputSettings.get_binding_text("heavy_attack")
	var pad: String = InputSettings.get_pad_text("heavy_attack")
	_check(_route._hint.text.contains("Light hits leave the string intact")
		and _route._hint.text.contains("Use Heavy [%s / %s] to cut it" % [keyboard, pad]),
		"three falls uncut explain the light hits and show the bound Heavy controls")
	var original: String = InputSettings.current_pad("heavy_attack")
	_check(InputSettings.set_pad_binding("heavy_attack", JOY_BUTTON_PADDLE1) == "", "bind Heavy to an extra button")
	await _wait(2)
	_check(_route._hint.text.contains(InputSettings.get_pad_text("heavy_attack")), "Heavy matches the Controls label after a rebind")
	InputSettings.set_pad_binding("heavy_attack", int(original.substr(1)))
	puppet.cut.emit(puppet)
	_check(not _route._objective().contains("Use Heavy"), "a cut takes the hint away")
	await _win("10a")
	_check(not is_instance_valid(arrow) or arrow.is_queued_for_deletion(), "the arrow is gone after the gate")
	_check(await _hear("KAGARI: When the water fell"), "the stair")
	_flush_lines()

	await _enter("10b")
	var original_actor: Node = _alive()[0]
	var token: int = _mrun.active_attempt
	var clears: int = _route.companion.cleared
	_go(_point("10b") + Vector3(0, 0, 6))
	await _wait(3)
	_check(_mrun.active_group == "10b" and _mrun.active_attempt == token and _alive().has(original_actor)
		and _route.companion.cleared == clears, "10b keeps its actor, attempt and companion zone on walk-away")
	_route.field.retreat()
	await _nothing_left("10b explicit reset")
	_check(_route.companion.cleared == clears + 1, "only an explicit cancellation clears her zone")
	_flush_lines()
	await _enter("10b")
	for enemy: Node in _alive():
		_strike(enemy)
	await _wait(75)
	_check(_mrun.active_wave() == 2 and _alive().size() == 2, "10b's second wave")
	_strike(_alive()[0])
	await _wait(75)
	_block(true)
	_strike(_alive()[0])
	await _wait(75)
	_check(_mrun.active_group == "10b" and _mrun.save_error != OK and _arena.grunts.size() == 1 \
		and _route._hint.text.begins_with("SAVE FAILED"), "a failed write keeps the fight and says so")
	_block(false)
	await _wait(75)
	_check(_mrun.cleared_groups.has("10b") and _route.field.doors().is_empty(), "the held death is written")
	_saved_as_live("10b")
	_go(_point("plate_688"))
	await _wait(2)
	_check(_route.interact("plate_688") and not _route.interact("plate_688"), "a plate is read once")
	_check(await _hear("PLATE: K-ANE-0688"), "and said")

# ---- the holder, the well --------------------------------------------------------

func _strings_and_well() -> void:
	_flush_lines()
	await _enter("10c")
	var holder: Node = _kind("H")[0]
	var puppets := _kind("g")
	_check(puppets.size() == 2 and puppets.all(func(p: Node) -> bool: return p.holder == holder), "the holder has both strings")
	_check(await _hear("KAGARI: That one is holding"), "she points at it")
	var kills: int = _arena.kills
	_arena.souls.rules.souls.clear()  # older ones would fade while this waits
	var souls: int = _arena.souls.rules.souls.size()
	_mrun._soul_credits["Morthis.10c.01"] = true  # his own death then writes nothing; the last puppet's does
	souls -= 1
	_block(true)
	_strike(holder)
	await _wait(75)
	_check(_mrun.save_error != OK and _mrun.active_group == "10c" and _route.field.save_failed,
		"a failed write leaves the last puppet standing and says so")
	_go(_point("10c") + Vector3.BACK * 6.0)
	_block(false)
	await _wait(75)
	_check(_mrun.cleared_groups.has("10c") and puppets.all(func(p: Node) -> bool: return p.released == 1),
		"its fall lays the puppets down")
	_check(_arena.kills == kills + 1 and _arena.souls.rules.souls.size() == souls + 1
		and not _mrun.has_soul_credit("Morthis.10c.02"), "they give no kill and no soul")
	_check(_route.unique_kills() == kills + 1, "the chapter total counts the holder alone")
	_saved_as_live("10c")
	_check(_mrun.local_checkpoint() == "M5_WELL", "checkpoint at the well bridge")

	_flush_lines()
	_go(_point("two_at_well") + Vector3(0, 0, 1.5))
	await _wait(3)
	_check(_route.layout.find_children("TwoAtWell*", "", false, false).size() == 2 and _arena.grunts.is_empty(),
		"two lean at the well and do not fight")
	_check(await _hear("KAGARI: They are holding each other up."), "she sees them")

func _lower_street() -> void:
	await _enter("10d")
	_go(_point("10d") + Vector3(0, 0, 6))
	await _wait(3)
	_check(_mrun.active_group == "10d" and not _alive().is_empty(), "10d remains active after walking away")
	_check(await _hear("KAGARI: You looked, at least."), "walking past the two is noticed")
	_flush_lines()
	await _fight("10d")
	await _fight("10e")
	_check(await _hear("KAGARI: There are two heartbeats"), "the heartbeats")
	_flush_lines()
	await _enter("10f")
	var holder: Node = _kind("H")[0]
	_strike(holder)
	await _wait(60)
	_check(_mrun.active_group == "10f" and _mrun.active_wave() == 2, "holder first brings the second wave")
	await _win("10f")
	_check(_mrun.local_checkpoint() == "M5_COURT", "checkpoint at the bell court")
	_saved_as_live("10f")

	# Close the game and come back, then Retry.
	_kills_before_retry = _arena.kills
	_check(_route.unique_kills() == _kills_before_retry, "the chapter total matches direct kills before Retry")
	var state: Dictionary = _mrun._snapshot()
	MorthisChapter.reset()
	CampaignBook.chapter = MorthisChapter.ID
	_check(MorthisChapter.resume() == OK and MorthisChapter.run._snapshot() == state, "the run reopens as it was")
	await _load(MorthisChapter.destination())
	_check(_arena.player.motor.global_position.distance_to(_point("M5_COURT")) < 1.5, "it continues at the bell court")
	var old := _arena
	_arena.restart()
	await _arrive(old)
	_check(_arena.player.motor.global_position.distance_to(_point("M5_COURT")) < 1.5, "Retry starts at the bell court")
	_check(_arena.kills == 0 and _route.unique_kills() == _kills_before_retry, "Retry preserves the chapter total from the save")
	await _nothing_left("retry")

# ---- Morthis ---------------------------------------------------------------------

func _boss() -> void:
	_flush_lines()
	await _enter("10z")
	var boss: Node = _route.field.boss
	_check(boss != null and boss.extra_strings == 2 and boss.string_spots.size() == 4 and boss.begun == 1,
		"the two left at the well join his strings")
	_check(boss.raised.size() == 4 and _arena.grunts.size() == 5
		and boss.raised.all(func(b: Node) -> bool: return b.has_meta(&"morthis_summon") and b.still_query.is_valid()),
		"the field raises what he asks for")
	_check(boss.raised[0].uncuttable and boss.raised.slice(1).all(func(b: Node) -> bool: return not b.uncuttable),
		"only 0730's string cannot be cut")
	_check(await _hear("MORTHIS: Softly") and await _hear("KAGARI: Those two again."), "the bell court and phase one")
	var bytes := FileAccess.get_sha256(_morthis_path)
	var souls: int = _arena.souls.rules.souls.size()
	var chapter_kills: int = _route.unique_kills()
	_strike(boss.raised[1])
	await _wait(8)
	_check(_arena.grunts.size() == 4 and FileAccess.get_sha256(_morthis_path) == bytes
		and _arena.souls.rules.souls.size() == souls, "a cut string: no save, no soul")
	_check(_arena.kills == 1 and _route.unique_kills() == chapter_kills, "a cut summon stays outside the chapter total")
	_go(_point("10f"))
	_route.field.retreat()
	await _nothing_left("boss retreat")
	_check(_mrun.group_state("10z") == "ready", "10z can be tried again")

	# Now cut the two at the well, then come back.
	_go(_point("two_at_well"))
	await _wait(3)
	_check(_route.interact("two_at_well") and _mrun.active_group == "W", "cutting their string starts the fight")
	_flush_lines()
	await _win("W")
	_check(await _hear("KAGARI: They fell the same way."), "and its end")
	_check(_route.layout.find_children("TwoAtWell*", "", false, false).is_empty(), "they are gone")
	_flush_lines()
	await _enter("10z")
	boss = _route.field.boss
	_check(boss.extra_strings == 0 and boss.raised.size() == 2, "without them he has two strings")
	_flush_lines()
	boss.threatening = true
	var loose: int = _arena.souls.rules.souls.size()
	boss.phase_changed.emit(2)
	_check(_arena.souls.rules.souls.size() == loose + 3, "the gate frees three souls")
	await _wait(20)
	_check(_route.subtitles.line().is_empty() and _route.subtitles.pending() >= 2, "no line starts on a boss tell")
	boss.threatening = false
	_check(await _hear("MORTHIS: Girl from the garden."), "phase two")
	boss.raised[0].hit_taken.emit(boss.raised[0], {})
	_check(await _hear("KANE: Not him."), "the first hit on 0730")
	_flush_lines()
	await _knot(boss)
	await _yield(boss)

## Both ways the hesitation ends: marked and seen through, and left alone with an arrow that never reports.
func _knot(boss: Node) -> void:
	var t: Resource = Field.TUNING
	_check(t.knot_hesitate_ticks == 180.0 and t.knot_auto_mark_ticks > 0.0, "the shipped hesitation is 180 ticks")
	var kept := [t.knot_auto_mark_ticks, t.knot_hesitate_ticks, t.knot_arrow_ticks]
	t.knot_auto_mark_ticks = 240.0
	t.knot_hesitate_ticks = 40.0
	t.knot_arrow_ticks = 30.0
	var kane: Node = _route.companion
	var commands: int = kane.commands
	kane.ready_share = 0.25
	boss.last_knot.emit(boss.global_position + Vector3.UP * 4.0)
	await _wait(5)
	_check(_route._badge.phase == "knot", "last knot overrides an unfinished cooldown")
	_check(kane.hushed and kane.shots.is_empty() and _route._hint.text.contains("Mark the last knot"), "she does not shoot")
	_key(KEY_U, true)
	await _wait(2)
	_key(KEY_U, false)
	_check(_route._badge.phase == "arrow", "marking hands control to the automatic arrow")
	_check(kane.commands == commands and boss.knots_cut == 0, "the press marks, it is not a command")
	await _wait(130)
	_check(_route._badge.phase == "recharge", "the cooldown returns after the knot")
	_check(kane.shots.size() == 1 and boss.knots_cut == 1 and not kane.hushed, "then she shoots by herself")
	_check(await _hear("KAGARI: Then let them fall."), "after her line")
	kane.lands = false
	boss.last_knot.emit(boss.global_position + Vector3.UP * 4.0)
	await _wait(240 + 40 + 60 + 30 + 20)
	_check(kane.shots.size() == 2 and boss.knots_cut == 2 and not kane.hushed, "it resolves with no press and no arrow")
	t.knot_auto_mark_ticks = kept[0]
	t.knot_hesitate_ticks = kept[1]
	t.knot_arrow_ticks = kept[2]

func _yield(boss: Node) -> void:
	var kills: int = _arena.kills
	var strings: Array = boss.raised.duplicate()
	_block(true)
	boss.subdued.emit(boss)
	await _wait(75)
	_check(not _mrun.chapter_complete and _mrun.active_group == "10z" and _route._hint.text.begins_with("SAVE FAILED"),
		"a failed write holds the end of his fight")
	_check(strings.all(func(b: Node) -> bool: return b.released == 1) and _arena.grunts == [boss],
		"his strings are let go before he is taken")
	_block(false)
	await _wait(75)
	_check(_mrun.chapter_complete and _mrun.ending_pending and _mrun.has_entitlement(MRun.SEAL_III), "Seal III")
	_check(_arena.kills == kills and _arena.grunts.is_empty(), "he is not a kill")
	_saved_as_live("Seal III")
	for i in 240:
		if _arena.has_node("Ending"):
			break
		await physics_frame
	var layer := _arena.get_node_or_null("Ending")
	_check(layer != null and paused and not _arena.finished, "the ending plays over a stopped arena")
	if layer == null:
		return
	var scene: Node = layer.get_child(0)
	await _wait(45, false)
	_block(true)
	scene.finish()
	_check(scene.failed and _mrun.ending_pending, "a failed write keeps the ending")
	_block(false)
	scene.skip_button.pressed.emit()
	await _wait(4, false)
	_check(not paused and not _mrun.ending_pending and _arena.finished and _arena.results.visible, "Results follows")
	var summary: Dictionary = _arena._last_summary
	var expected_kills: int = _kills_before_retry + _mrun.actors("W").size()
	_check(summary.get("chapter") == MorthisChapter.ID and summary.kills == expected_kills
		and _arena.results.rows["kills"].text == str(expected_kills), "Results counts direct authored kills and excludes Morthis")
	_saved_as_live("the ending watched")
