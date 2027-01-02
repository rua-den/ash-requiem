extends "res://tests/playtest/garden_save_base.gd"
## The Garden's two maps in real arenas, one load each plus a reopen and a retry: fights, limits, retreat and retry
## at every checkpoint, a failed write, chests, winch, bars, the way up, Kagari and Results. Kane is teleported and
## enemies are damaged directly; fighting for real is tests/tools/garden_bot.

const Field := preload("res://game/campaign/garden/route/garden_field.gd")
const Art := preload("res://game/campaign/garden/art/garden_art.gd")

var _arena: Node
var _route: Variant
var _run_now: Run
var _max_alive := 0
var _over_limit := 0

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	IsolatedUserConfig.begin("garden_route")
	PlaytestLogger.log_dir = "user://iso_garden_route_logs"
	_setup("garden_route")
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = GardenChapter.ID
	_check(GardenChapter.resume() == OK, "a fresh Garden run starts")
	await _load(GardenChapter.MAP_THREE_SCENE)
	if _ready_route():
		await _map_three()
	if _ready_route():
		await _map_four()
	_check(_max_alive > 1 and _max_alive <= Run.EncounterData.MAX_ACTORS, "at most five enemies alive (saw %d)" % _max_alive)
	_check(_over_limit <= 0, "attacker limit held")
	_veyr_untouched("the whole Garden")
	CampaignBook.reset()
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_wipe()
	IsolatedUserConfig.end()
	_finish("GARDEN_ROUTE_SMOKE")

# ---- helpers -----------------------------------------------------------------

func _load(path: String) -> void:
	change_scene_to_file(path)
	await _arrive(null)

## Waits for an arena other than `old` to be ready.
func _arrive(old: Node) -> void:
	for i in 600:
		await process_frame
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			break
	_arena = current_scene
	_route = _arena.get("_campaign_route")
	_run_now = _route.run
	await _frames(3)

func _ready_route() -> bool:
	var ok: bool = _route != null and _route.field != null and _route.field.error.is_empty()
	_check(ok, "the route is built")
	return ok

func _wait(count: int) -> void:
	for i in count:
		await physics_frame
		_arena.player.health = _arena.player.max_health
		_max_alive = maxi(_max_alive, _alive().size())
		_over_limit = maxi(_over_limit, _arena.director.attacker_count() - _arena.director.max_attackers)

func _go(at: Vector3) -> void:
	var motor: CharacterBody3D = _arena.player.motor
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _point(id: String) -> Vector3:
	return _route.layout.point(id)

func _alive() -> Array:
	return _arena.grunts.filter(func(e: Node) -> bool: return is_instance_valid(e) and not e.is_dead())

func _enter(id: String) -> void:
	_go(_point(id) + Vector3(0.0, 0.0, -1.0))
	await _wait(4)
	_check(_run_now.active_group == id, id + " starts on entry (active '%s')" % _run_now.active_group)
	# The fight core is an inscribed AABB, not necessarily as wide as its exit.
	# A closed fight bar must instead cover the whole actual mouth at both flanks.
	for door: StaticBody3D in _route.field.doors():
		var span: Vector3 = _route.layout.fight_section(id, door.position.z)
		var space: PhysicsDirectSpaceState3D = door.get_world_3d().direct_space_state
		for x: float in [span.x + 0.55, (span.x + span.y) * 0.5, span.y - 0.55]:
			var cross := Vector3(x, span.z + 2.0, door.position.z)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
				cross + Vector3.BACK * 0.28, cross + Vector3.FORWARD * 0.28, 1))
			_check(hit.get("collider") == door, "%s fight bar closes actual mouth at x=%.2f" % [id, x])

func _strike(enemy: Node) -> void:
	enemy.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light_1"})

## Damages every enemy of the running group, wave by wave, until the run has it cleared.
func _win(id: String) -> void:
	for i in 80:
		if _run_now.active_group != id:
			break
		for enemy: Node in _alive():
			_strike(enemy)
		await _wait(6)
	_check(_run_now.cleared_groups.has(id), id + " is cleared")

func _fight(id: String) -> void:
	await _enter(id)
	await _win(id)

## Clears groups through the run alone, where no fight is under test.
func _grant(ids: Array) -> void:
	_clear_all(_run_now, ids)
	_route._refresh()

func _hazards() -> Array:
	var found: Array = _arena.get_children().filter(func(c: Node) -> bool:
		return not c.is_queued_for_deletion() and not _route.field.kept.has(c) \
			and (c is AshCasterBolt or c is AshGardenStillZone or c is AshGardenArrow or c is AshGardenLowArc))
	return found

func _nothing_left(label: String) -> void:
	await _wait(3)
	var bodies := _arena.get_children().filter(func(c: Node) -> bool:
		return c.has_method("get_state_label") and c.has_method("is_dead") and c != _arena.player \
			and (c as Node3D).visible and not c.is_dead() and not c.is_queued_for_deletion())  # the dead dissolve on their own
	_check(_arena.grunts.is_empty() and bodies.is_empty(), label + ": no enemy left (%d, %d)" % [_arena.grunts.size(), bodies.size()])
	_check(_hazards().is_empty(), label + ": nothing in flight left " + str(_hazards()))
	_check(_route.field.doors().is_empty() and _route.layout.find_children("FightDoor_*", "", false, false).is_empty(),
		label + ": doors gone")
	_check(_run_now.active_group.is_empty() and _arena.director.attacker_count() == 0 and _arena.director.reserved_threats == 0,
		label + ": run and director at rest")

func _retreat(id: String) -> void:
	var token: int = _run_now.active_attempt
	var door: Node3D = _route.field.doors()[0]
	var body: Node = _alive()[0]
	_go(_point(id) + Vector3(0.0, 0.0, 6.0))
	await _wait(3)
	_check(_run_now.active_group == id and _run_now.active_attempt == token and _route.field.doors().has(door)
		and _alive().has(body), id + " keeps original attempt, actor and gate")
	_route.field.retreat()
	_check(_run_now.group_state(id) == "ready", id + " resets on explicit cancellation")
	await _nothing_left(id + " retreat")

## Where a Retry puts Kane.
func _checkpoint(id: String) -> void:
	_check(_run_now.local_checkpoint() == id, "checkpoint %s (at %s)" % [id, _run_now.local_checkpoint()])
	var point := id if _route.layout.points.has(id) else "map_entry"
	var placed: Vector3 = _route.place_player(_arena.player.motor)
	_check(placed.distance_to(_point(point) + Vector3.UP * 0.91) < 0.05, "a retry at %s starts there" % id)

## True when something solid stands across the marker.
func _barred(id: String) -> bool:
	var at := _point(id) + Vector3(0.0, 0.9, 0.0)
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 0.0, 1.2), at - Vector3(0.0, 0.0, 1.2), 1)
	var hit: Dictionary = _arena.get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and String((hit.collider as Node).name) == id

func _use(id: String) -> bool:
	_go(_point(id) + Vector3(0.0, 0.0, 0.8))
	await _wait(2)
	return _route.interact(id)

# ---- map III -----------------------------------------------------------------

func _map_three() -> void:
	var story: AshGardenArrow = _route.field.kept[0] if not _route.field.kept.is_empty() else null
	_check(story != null and story.is_held() and story.get_node_or_null("Lane") == null, "an arrow hangs, without a lane")
	_check(_story_arrow_legacy_look(story), "cart narrative held indefinitely keeps original projectile art")
	for scene: PackedScene in _route.field._scene.values():
		_check(_arena._pool.free_count(scene) > 0, "prewarmed " + scene.resource_path.get_file())
	_checkpoint("M3_ENTRY")
	await _enter("07a")
	_check(_route.field.doors().size() == 1 and _arena.director.max_attackers == 2, "a door shuts and two may attack")
	await _retreat("07a")
	await _failed_write()
	await _enter("07b")
	var wave_attempt: int = _run_now.active_attempt
	var wave_gate: Node3D = _route.field.doors()[0]
	for enemy: Node in _alive():
		_strike(enemy)
	await _wait(3)
	_check(_run_now.active_wave() == 2 and _alive().is_empty(), "07b second wave pending")
	_go(_point("07b") + Vector3.BACK * 6.0)
	await _wait(48)
	_check(_run_now.active_group == "07b" and _run_now.active_attempt == wave_attempt
		and _alive().size() == 1 and _route.field.doors().has(wave_gate), "07b releases pending wave once across threshold")
	await _win("07b")
	await _enter("07c")
	_check(_arena.director.max_attackers == 1, "07c allows one attacker")
	await _win("07c")
	_checkpoint("M3_07C")
	await _enter("07d")
	await _retreat("07d")
	await _fight("07d")
	_check(not await _use("T05") and not _run_now.opened_chests.has("T05"), "T05 is shut before N1")
	await _fight("N1")
	_check(await _use("T05") and _run_now.has_entitlement("Garden.Chest.T05"), "T05 opens")
	_check(not await _use("T05"), "T05 opens once")
	await _enter("07e")
	await _wait(90)
	await _retreat("07e")
	_grant(["07e"])
	_check(not await _use("map_exit"), "no way up before 07g")
	await _fight("07f")
	var story_states := {}
	var story_look_ok := true
	var story_hp: float = _arena.player.health
	for i in 150:
		if not is_instance_valid(story):
			break
		var mode := "flight" if story.state == AshGardenArrow.State.FLYING else "release_countdown" if story.hold_left < INF else "waiting"
		story_states[mode] = true
		story_look_ok = story_look_ok and _story_arrow_legacy_look(story)
		await physics_frame
	_check(story_states.has("release_countdown") and story_states.has("flight") and story_look_ok,
		"cart narrative release countdown and flight never show combat-only cues: %s" % str(story_states))
	_check(is_equal_approx(_arena.player.health, story_hp), "cart narrative flight leaves HP unchanged")
	_check(not is_instance_valid(story) and _route.layout.has_node("StoryArrow"), "the arrow flies on into the cart")
	_grant(["07g"])
	_checkpoint("M3_07G")
	var kills: int = _arena.kills
	var old := _arena
	_check(await _use("map_exit") and _route.crossing(), "map III is left by crossing")
	await _arrive(old)
	_check(_arena.campaign_stage == 4 and _run_now.current_map == 4, "map IV loads")
	var summary := {"kills": 0}
	_route.include_earlier_maps(summary)
	_check(kills > 0 and summary.kills == kills, "map III's kills count on map IV (%d)" % kills)

## One body is held while the write fails, and taken once it can be written.
func _failed_write() -> void:
	await _enter("07a")
	await _wait(3)
	_check(DirAccess.make_dir_absolute(_run_now._store._staging_path) == OK, "block the save")
	for enemy: Node in _alive():
		_strike(enemy)
	await _wait(75)
	_check(_run_now.save_error != OK and _run_now.active_group == "07a" and _arena.grunts.size() == 1 \
		and _route._hint.text.begins_with("SAVE FAILED"), "a failed write keeps the fight and says so")
	_check(DirAccess.remove_absolute(_run_now._store._staging_path) == OK, "unblock the save")
	await _wait(75)
	_check(_run_now.cleared_groups.has("07a") and _arena.kills == 1 and _route.field.doors().is_empty(),
		"the same death is written once the save works")
	_reopen(_run_now, "a death written late")

# ---- map IV ------------------------------------------------------------------

func _map_four() -> void:
	_checkpoint("M4_ENTRY")
	_check(_barred("winch_gate") and _barred("winch_gate_fork"), "the shortcut is shut")
	await _enter("08a")
	await _wait(10)
	var zones := _hazards().filter(func(n: Node) -> bool: return n is AshGardenStillZone)
	_check(zones.size() == 1 and _arena.director.max_attackers == 1, "08a: one still zone, one attacker")
	if zones.size() == 1:
		var slowed: Array = zones[0].enemy_provider.call()
		_check(slowed.size() == 1 and not slowed.has(_arena.player), "the zone slows enemies, never Kane")
	_held_shots_are_no_turn()
	await _retreat("08a")
	await _fight("08a")
	await _enter("08b")
	await _wait(150)
	await _retreat("08b")
	await _fight("08b")
	_checkpoint("M4_FORK")
	await _enter("U1")
	await _retreat("U1")
	_grant(["U1", "U2"])
	await _fight("U3")
	_checkpoint("M4_POOL")
	_check(_barred("D_exit") and not _barred("U_exit"), "the unused branch's exit is barred")
	_check(not await _use("T06"), "T06 is shut before D3")

	# Close the game here and come back.
	var state: Dictionary = _run_now._snapshot()
	GardenChapter.reset()
	CampaignBook.chapter = GardenChapter.ID
	_check(GardenChapter.resume() == OK and GardenChapter.run._snapshot() == state, "the run reopens as it was")
	await _load(GardenChapter.destination())
	_check(_arena.campaign_stage == 4 and _arena.player.motor.global_position.distance_to(_point("M4_POOL")) < 1.5,
		"it continues at M4_POOL")
	_check(_barred("D_exit") and _barred("winch_gate"), "bars are back after reopening")
	await _nothing_left("reopen")

	_grant(["D1", "D2", "D3"])
	_check(not _barred("D_exit") and not _barred("U_exit"), "both exits open once both branches are done")
	_check(await _use("T06") and _run_now.has_entitlement("Garden.Chest.T06"), "T06 opens")
	_check(not await _use("winch") and not _run_now.gate_open("winch"), "the winch waits for 08c")
	await _enter("08c")
	await _wait(130)
	await _retreat("08c")
	await _fight("08c")
	_check(_barred("winch_gate"), "the shortcut stays shut until the winch is used")
	_check(await _use("winch") and _run_now.gate_open("winch"), "the winch turns")
	await _wait(2)
	_check(not _barred("winch_gate") and not _barred("winch_gate_fork"), "both shortcut bars open")
	await _enter("08d")
	await _retreat("08d")
	await _fight("08d")
	_checkpoint("M4_STEPS")
	await _rebuild()
	var old := _arena
	_arena.restart()
	await _arrive(old)
	_check(_arena.player.motor.global_position.distance_to(_point("M4_STEPS")) < 1.5, "Retry starts at M4_STEPS")
	await _nothing_left("retry")
	await _boss()

## A rebuilt layout throws its art away; dressed again it has one sky and moon, and the route's bars stay.
func _rebuild() -> void:
	_route.layout.build(4)
	Art.dress(_route.layout, 4)
	await _wait(3)
	var art: Array = _route.layout.get_children().filter(func(c: Node) -> bool: return c.get_script() == Art)
	_check(art.size() == 1 and art[0].has_node("ArenaEnvironment") and art[0].has_node("Moonlight") \
		and _arena.find_children("*", "WorldEnvironment", true, false).size() == 1, "a rebuilt map is dressed once")
	_check(_barred("D_exit") == false and not _barred("winch_gate"), "open ways stay open through a rebuild")
	_check(_route.layout.has_node("Chest_T06"), "the route's own props stay")

## A bolt hanging at a still rim takes no attack turn; one in flight does.
func _held_shots_are_no_turn() -> void:
	var bolts: Array[AshCasterBolt] = []
	for held: bool in [true, false]:
		var bolt := AshCasterBolt.new()
		bolt.set_physics_process(false)
		if held:
			bolt.set_meta(AshGardenStillZone.HELD_META, true)
		_arena.add_child(bolt)
		bolts.append(bolt)
	var flying: int = _arena.get_children().filter(func(c: Node) -> bool:
		return c is AshCasterBolt and not AshGardenStillZone.is_held(c)).size()
	_route.field._count_bolts()
	_check(_arena.director.reserved_threats == flying and flying >= 1, "held shots are not attack turns")
	for bolt in bolts:
		bolt.free()

func _boss() -> void:
	await _enter("09")
	var boss: Node = _route.field.boss
	_check(boss is AshGardenKagari and _arena.grunts == [boss] and _route.field.doors().size() == 1, "Kagari wakes, the door shuts")
	if not boss is AshGardenKagari:
		return
	await _logs_her_recovery(boss)
	_go(_point("08d"))
	_route.field.retreat()
	await _nothing_left("boss retreat")
	_check(_run_now.group_state("09") == "ready", "09 can be tried again")
	await _enter("09")
	boss = _route.field.boss
	if not is_instance_valid(boss):
		return
	boss.auto_attack = false  # quiet: this part is about her gates and the failed write, not her attacks
	var kills: int = _arena.kills
	_check(DirAccess.make_dir_absolute(_run_now._store._staging_path) == OK, "block the save before she yields")
	for i in 60:
		if boss.is_dead():
			break
		boss.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
		await _wait(10)
	await _wait(75)
	_check(boss.is_dead() and not _run_now.chapter_complete and _run_now.active_group == "09" and not _arena.finished \
		and _route._hint.text.begins_with("SAVE FAILED"), "a failed write holds the end of her fight")
	_check(DirAccess.remove_absolute(_run_now._store._staging_path) == OK, "unblock the save")
	await _wait(75)
	_check(boss.is_dead() and _run_now.chapter_complete and _run_now.rebirth_pending and _run_now.has_entitlement(Run.SEAL_II),
		"Kagari yields and the run holds it")
	_check(_arena.kills == kills and _arena.grunts.is_empty() and boss.visible, "she is not a kill, and she stays")
	_check(_hazards().is_empty() and _route.field.doors().is_empty(), "her court is clear")
	await _rebirth_then_results()
	_reopen(_run_now, "the finished chapter")

## The rebirth plays over the stopped arena, nothing opens over it, and Results then shows this run.
func _rebirth_then_results() -> void:
	for i in 180:
		if _arena.has_node("Rebirth"):
			break
		await physics_frame
	var layer := _arena.get_node_or_null("Rebirth") as CanvasLayer
	_check(layer != null and paused and not _arena.finished, "the rebirth plays over a stopped arena")
	if layer == null:
		return
	var scene: Node = layer.get_child(0)
	var over: Array = _arena.find_children("*", "CanvasLayer", true, false).filter(func(n: CanvasLayer) -> bool:
		return n != layer and n.layer >= layer.layer)
	_check(over.is_empty() and _arena.hud.layer < layer.layer, "it sits above the HUD and every arena overlay")
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and root.get_node("AudioDirector").theme.is_empty(), "quiet, with a pointer")
	var elapsed: float = _arena.elapsed
	await _wait(45)  # past the scene's grace for presses still in flight from the fight
	_press_start_and_help()
	await _wait(2)
	_check(not _arena.pause_menu.is_open() and paused and _arena.elapsed == elapsed,
		"Start and help open nothing and the simulation stays stopped")
	_check(DirAccess.make_dir_absolute(_run_now._store._staging_path) == OK, "block the rebirth write")
	_key_event(KEY_ESCAPE)
	await _wait(2)
	_check(scene.failed and _run_now.rebirth_pending and paused and not _arena.pause_menu.is_open(),
		"Esc skips without opening pause, and a failed write stays")
	_check(DirAccess.remove_absolute(_run_now._store._staging_path) == OK, "unblock the rebirth write")
	scene.skip_button.pressed.emit()
	await _wait(4)
	var summary: Dictionary = _arena._last_summary
	_check(not paused and not _arena.has_node("Rebirth") and not _run_now.rebirth_pending and _run_now.kagari_reborn,
		"the retry settles the rebirth and the arena resumes")
	_check(_arena.finished and _arena.results.visible and String(summary.get("outcome", "")) == "VICTORY" \
		and summary.kills == _route.unique_kills() and summary.kills > 0 and float(summary.time) > 0.0,
		"Results shows this run")
	_check(not SkillRuntime.active() and not summary.has("economy") and not summary.has("record"),
		"a Campaign run banks nothing")
	_check(root.get_node("AudioDirector").theme == "combat", "the music is back")

func _press_start_and_help() -> void:
	for pressed: bool in [true, false]:
		var start := InputEventJoypadButton.new()
		start.button_index = JOY_BUTTON_START
		start.pressed = pressed
		Input.parse_input_event(start)
	_key_event(KEY_F1)

func _key_event(code: Key) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		Input.parse_input_event(key)

## She attacks for real until she recovers. The playtest log must take that state although she has no
## `last_attack_result` (the runner fails this smoke on any script error).
func _logs_her_recovery(boss: Node) -> void:
	for i in 900:
		if boss.get_state_label() == "recovery":
			break
		await _wait(1)
	_check(boss.get_state_label() == "recovery", "Kagari attacks and recovers")
	await _wait(2)
	_arena.logger.flush_now(false)
	var rows := Array(FileAccess.get_file_as_string(_arena.logger.log_path).split("\n", false)).map(
		func(line: String) -> Variant: return JSON.parse_string(line))
	_check(rows.any(func(row: Variant) -> bool: return row is Dictionary and row.get("event") == "grunt_state" \
		and int(row.id) == boss.stable_id and row.to == "recovery" and not row.has("attack_result")), "her recovery is logged")
