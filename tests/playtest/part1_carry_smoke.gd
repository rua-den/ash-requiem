extends SmokeBase
## Part I's unlock chain after the required legs: ONE save profile carried IV -> V -> VI -> VII -> VIII -> Finale.
## This is NOT a playthrough. Per chapter:
##  - REAL INPUT: title Campaign button and the IV chooser row, each required leg (walking, fighting, Use, absorb;
##    a scripted bot on Vesper, never Leg.complete), the ending's Skip, the Kagari notice, the Results "Continue to"
##    button, any committed Progression page and its confirmation into the next chapter, and in the Finale
##    the walk through the eight grooves and the epilogue's Skip.
##    Buttons are focused by the test and pressed with Enter; tab order is not covered.
##  - FIXTURE: the earlier seals I-III; every chapter's rooms, puzzles and boss after its leg (the run's own save
##    transactions), the route's ending timer set to start the real ending; the Finale's duel, crown and order.
## The chapter bodies have their own route and rules smokes. Times and hp printed are the bot's, not a player's.

const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const CastingRoad := preload("res://game/campaign/bragor/leg/casting_road.gd")
const LampStreet := preload("res://game/campaign/nocthar/leg/lamp_street.gd")
const SlopeRoad := preload("res://game/campaign/azrakar/leg/slope_road.gd")
const GroveFloor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const ThronePlan := preload("res://game/campaign/throne/logic/throne_plan.gd")
const HAMMER_HOT := 2
const HAMMER_COOL := 3
const GRACE_MSEC := 800

## Map, leg's first checkpoint, the chapter's own entry checkpoint behind the leg.
const CHAPTERS := [
	[&"bragor_01", BragorChapter.MAP, "M6_LEG1", "M6_ENTRY"],
	[&"nerissa_01", NerissaChapter.MAP, "M7_LEG1", "M7_SHORE"],
	[&"gharoth_01", GharothChapter.MAP, "M8_LEG1", "M8_BRANCH"],
	[&"nocthar_01", NoctharChapter.MAP, "M9_LEG1", "M9_LAMP"],
	[&"azrakar_01", AzrakarChapter.MAP, "M10_LEG1", "M10_PILLARS"],
]

class Room:
	extends Node
	var player: Node
	var enemies: Array = []

var arena: Node3D
var route: RefCounted
var bot: Bot
var room := Room.new()
var damaged := 0.0
var _dodge_rest := 0
var _owners: Array[GDScript] = []
var _old_paths: Array[String] = []
var _paths: Array[String] = []
var _old_style: String
var _old_mastery: String

func _run() -> void:
	IsolatedUserConfig.begin("part1_carry")
	InputSettings.reset_to_defaults()
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_KEYBOARD
	_redirect_saves()
	await _carry()
	_restore_saves()
	IsolatedUserConfig.end()
	room.free()
	_finish("PART1_CARRY_SMOKE")

## All nine slots, mastery and style live in files of this run only.
func _redirect_saves() -> void:
	var tag := "user://carry-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for path: String in Gate.ADAPTERS + ["res://game/campaign/throne/throne_chapter.gd"]:
		var owner := load(path) as GDScript
		_owners.append(owner)
		_old_paths.append(owner.save_path)
		owner.save_path = "%s-%d.cfg" % [tag, _owners.size()]
		_paths.append(owner.save_path)
	_old_style = ChapterStyle.save_path
	_old_mastery = AshWeaponMastery.save_path
	ChapterStyle.save_path = tag + "-style.cfg"
	AshWeaponMastery.save_path = tag + "-mastery.cfg"
	_paths.append_array([ChapterStyle.save_path, AshWeaponMastery.save_path])

func _restore_saves() -> void:
	CampaignBook.reset()
	ThroneChapter.reset()
	for i: int in _owners.size():
		_owners[i].save_path = _old_paths[i]
	ChapterStyle.save_path = _old_style
	AshWeaponMastery.save_path = _old_mastery
	for path: String in _paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _carry() -> void:
	if not _earlier_seals():
		_check(false, "fixture: seals I-III")
		return
	PlaytestSession.fixed_seed = 19
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	if not await _until_scene(PlaytestSession.MENU_SCENE):
		_check(false, "title opens")
		return
	var menu: Variant = current_scene
	_check(BragorChapter.unlocked() and not NerissaChapter.unlocked(), "seals I-III open IV and nothing past it")
	await _press(menu.campaign_button, "title Campaign")
	var rows: Dictionary = menu._late_rows
	if not rows.has(BragorChapter.ID) or rows.size() != 1:
		_check(false, "the chooser offers IV as the only late chapter: %s" % str(rows.keys()))
		return
	await _press(rows[BragorChapter.ID].resume, "IV's chooser row")

	for index: int in CHAPTERS.size():
		if not await _chapter(index):
			return
	await _finale()

## FIXTURE: the three earlier chapters in their owners' formats.
func _earlier_seals() -> bool:
	for i: int in 3:
		var run: RefCounted = _owners[i].Run.new(_owners[i].save_path)
		var state: Dictionary = run.call("_snapshot")
		state.entitlements[Gate.IDS[i]] = true
		if i == 1:
			state.kagari_reborn = true
		if i == 2:
			state.entitlements[MorthisChapter.Run.ENDING_ACK] = true
		if run.get("_store").write(state) != OK:
			return false
	return true

# ---- one chapter --------------------------------------------------------------

func _chapter(index: int) -> bool:
	var row: Array = CHAPTERS[index]
	var entry := AshLateChapters.by_id(row[0])
	var next := AshLateChapters.after(entry.id)
	var label := entry.heading
	if not await _enter(row[1]):
		_check(false, label + ": the arena opens")
		return false
	route = arena._campaign_route
	var run: RefCounted = route.run
	_check(run.save_error == OK and run.leg == 0 and run.local_checkpoint() == row[2]
		and FileAccess.file_exists(entry.adapter.save_path), "%s: a fresh save on the leg's first step" % label)
	_check(not next.available(), "%s: the next chapter is still shut" % label)
	print("PART1_CARRY ", label, " weapon=", arena.player.active_weapon().id, " slots=", arena.player._slot_count())

	damaged = 0.0
	var started := Engine.get_physics_frames()
	match index:
		0: await _leg_foundry()
		1: await _leg_wharf()
		2: await _leg_grove()
		3: await _leg_street()
		4: await _leg_slope()
	var seconds := (Engine.get_physics_frames() - started) / 60.0
	var cold: RefCounted = entry.peek()
	var walked: bool = not arena.player.is_dead() and run.leg == 3 and run.local_checkpoint() == row[3] and run.rooms == 0 \
		and cold.save_error == OK and cold.leg == 3 \
		and route.leg.gates.all(func(gate: Variant) -> bool: return gate == null or gate.collision_layer == 0)
	_check(walked, "%s: the leg is walked, saved and opens the old entry (leg %d, %s, z %.1f, hp %.0f)" % [label,
		run.leg, run.local_checkpoint(), arena.player.motor.global_position.z, arena.player.health])
	print("PART1_CARRY ", label, " leg_bot_seconds=%.1f damage_taken=%.0f" % [seconds, damaged])
	if not walked:
		return false

	# FIXTURE: the rest of the chapter, then the real ending.
	bot.release()
	var credited: bool = _complete_body(index, run)
	_check(credited and run.ending_pending and not next.available(),
		"%s: fixture wins the chapter; an unwatched ending still holds the next one shut" % label)
	route._end = 0.05
	if not await _until_true(func() -> bool: return arena.has_node("Ending"), 240):
		_check(false, label + ": the ending opens")
		return false
	var view: Node = arena.get_node("Ending").get_child(0)
	await _frames(60)
	await _press(view.skip_button, label + " ending Skip")
	if not await _to_results(label):
		return false
	var done: RefCounted = entry.peek()
	_check(done.save_error == OK and done.chapter_complete and not done.ending_pending and next.available(),
		"%s: the watched ending unlocks %s" % [label, next.heading])
	var onward: Button = arena.results.bragor_button
	_check(onward.is_visible_in_tree() and onward.text == "CONTINUE TO " + next.place.to_upper(),
		"%s: Results offer the next chapter: %s" % [label, onward.text])
	_check(not FileAccess.file_exists(next.adapter.save_path), "%s: nothing of the next chapter is saved yet" % label)
	bot = null
	# Results now presents settled gains before advancing. The first action must not pre-create
	# the next save, and the second is a fresh real key press on its frozen destination.
	var screen: AshResultsScreen = arena.results
	var receipt: Dictionary = arena._last_summary.get("progression_receipt", {})
	_check(receipt.has("has_delta") and receipt.is_read_only(), "%s: settled, immutable progression receipt" % label)
	var before: Dictionary = _save_hashes()
	await _press(onward, label + " Results Continue")
	if receipt.get("has_delta", false):
		if not is_instance_valid(screen) or not screen.progression.is_visible_in_tree():
			_check(false, "%s: committed gains open their dedicated page before entering the next chapter" % label)
			return false
		_check(not screen.title_label.is_visible_in_tree() and screen.progression.advance.has_focus()
			and screen.progression.advance.text == "CONTINUE TO " + next.place.to_upper(),
			"%s: progression replaces Results and keeps the exact selected destination" % label)
		_check(CampaignBook.chapter == entry.id and current_scene == arena and not FileAccess.file_exists(next.adapter.save_path)
			and before == _save_hashes(), "%s: reading gains changes no save and grants no early route" % label)
		_check(_shown_gains(screen, receipt), "%s: the page reports only this run's committed mastery and chapter rewards" % label)
		await _wall_grace()
		_check(screen.accepting_input(), "%s: a new confirmation is ready after releasing the first" % label)
		await _press(screen.progression.advance, label + " Progression Continue")
	else:
		_check(not is_instance_valid(screen) or not screen.progression.is_visible_in_tree(),
			"%s: zero delta does not insert a progression page" % label)
	# Continue must dispatch the normal route, not just dismiss the page; the next _chapter()
	# still checks the fresh saved checkpoint and walks every existing leg as before.
	var advanced: bool = CampaignBook.chapter == next.id and FileAccess.file_exists(next.adapter.save_path)
	_check(advanced, "%s: the selected Continue opens %s and only now creates its save" % [label, next.heading])
	return advanced

func _save_hashes() -> Dictionary:
	var hashes := {}
	for path: String in _paths + [SkillProfile.config_path]:
		hashes[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
	return hashes

func _shown_gains(screen: AshResultsScreen, receipt: Dictionary) -> bool:
	var copy := ""
	for field: Label in screen.progression.body.find_children("*", "Label", true, false):
		if field.is_visible_in_tree():
			copy += field.text + "|"
	var paid := int(receipt.get("chapter_cinders", 0))
	var best: Dictionary = receipt.get("chapter_best", {})
	if paid > 0 and not ("+%d Cinders" % paid in copy):
		return false
	if not best.is_empty() and not ("New chapter best · %s" % best["best"] in copy):
		return false
	for id: StringName in receipt.get("weapon_mastery", {}):
		var row: Dictionary = receipt.weapon_mastery[id]
		var def := WeaponRegistry.get_def(id)
		var name := def.display_name if def != null else String(id).capitalize()
		if not ("%s   ·   %d → %d XP   (+%d)" % [name, row.xp_before, row.xp_after, row.xp_delta] in copy):
			return false
	# These chapters award no early Moon unlock or scored-mode Cinders/style XP.
	return (paid > 0 or not best.is_empty() or not receipt.get("weapon_mastery", {}).is_empty()) \
		and receipt.get("weapon_unlocks", []).is_empty() and int(receipt.get("score_cinders", 0)) == 0 \
		and receipt.get("style_mastery", {}).is_empty() and receipt.get("record", {}).is_empty() \
		and not ("WEAPON UNLOCKED · MOON" in copy)

func _complete_body(index: int, run: RefCounted) -> bool:
	match index:
		0:
			for n: int in run.ACTORS.size():
				for i: int in run.ACTORS[n].size():
					if not run.accept_actor(n, run.ACTORS[n][i], i == run.ACTORS[n].size() - 1):
						return false
			return run.inspect_mark() and run.subdue()
		1:
			return run.reach_tower() and run.clear_archer() and run.subdue()
		2:
			var cuts := {}
			for key: StringName in run.Source.ROOTS:
				cuts[key] = true
			return run.clear_demo() and run.claim_guard(0) and run.claim_guard(1) and run.free_first_cart() \
				and run.rescue_food(cuts, true) and run.subdue()
		3:
			return run.read_lamp() and run.clear_columns() and run.subdue() and run.open_case()
		4:
			return run.cross_pillars() and run.read_slab() and run.subdue(1) and run.save_soldier()
	return false

## The ending, Kagari's one-time notice when VIII earns it, then Results.
func _to_results(label: String) -> bool:
	for i: int in 600:
		var notices := arena.find_children("*", "CanvasLayer", false, false).filter(
			func(node: Node) -> bool: return node is AshKagariNotice)
		if not notices.is_empty():
			await _wall_grace()
			await _press(notices[0].button, label + " Kagari notice")
		var onward: Button = arena.results.bragor_button # null until Results builds itself
		if onward != null and onward.is_visible_in_tree():
			await _wall_grace()
			return true
		await physics_frame
	_check(false, label + ": Results appear with the next chapter")
	return false

# ---- the Finale ---------------------------------------------------------------

func _finale() -> void:
	if not await _enter(ThroneChapter.MAP):
		_check(false, "Finale: the throne opens from VIII's Results")
		return
	route = arena._campaign_route
	var run: RefCounted = route.run
	_check(route.proof.ready() and run.rooms == 0, "Finale: all eight carried seals pass the gate")
	await _walk(Vector3(0, 0, -8), 0.65, 600)
	_check(run.rooms == 1, "Finale: walking the eight grooves saves the passage")
	# FIXTURE: the duel, the crown and the order.
	bot.release()
	_check(run.break_stone() and run.take_crown() and run.order_withdrawal() and run.ending_pending,
		"Finale: fixture wins the duel and gives the order")
	route._end = 0.05
	if not await _until_scene(ThroneChapter.ENDING):
		_check(false, "Finale: the epilogue opens")
		return
	var host: Variant = current_scene
	await _frames(60)
	if host.view == null:
		_check(false, "Finale: the epilogue is authorised")
		return
	await _press(host.view.skip_button, "epilogue Skip")
	var cold := ThroneChapter.peek()
	_check(cold.save_error == OK and cold.has_entitlement(ThroneChapter.Run.COMPLETE), "Finale: Part I is saved as complete")
	if is_instance_valid(host) and host.notice != null:
		var home: Array = host.notice.get_children().filter(
			func(node: Node) -> bool: return node is Button and node.text == "Return to title")
		await _press(home[0], "Return to title")
	if not await _until_scene(PlaytestSession.MENU_SCENE):
		_check(false, "Finale: back at the title")
		return
	var menu: Variant = current_scene
	await _press(menu.campaign_button, "title Campaign after Part I")
	_check(menu._late_rows.has(ThroneChapter.ID) and menu._late_rows.size() == AshLateChapters.entries.size()
		and CampaignBook.new_game_plus_available(), "the chooser lists every late chapter and offers New Game+")

# ---- driving ------------------------------------------------------------------

func _until_scene(path: String) -> bool:
	return await _until_true(func() -> bool:
		return current_scene != null and current_scene.scene_file_path == path and current_scene.is_node_ready(), 1200)

## The arena the last button asked for, adopted by a fresh bot.
func _enter(map: String) -> bool:
	if not await _until_scene(map):
		return false
	arena = current_scene as Node3D
	await _frames(16)
	input_target = arena.player
	room.player = arena.player
	bot = Bot.new(room, _key)
	arena.player.damaged.connect(func(result: Dictionary) -> void: damaged += float(result.get("damage", 0.0)))
	return true

func _until_true(condition: Callable, ticks: int) -> bool:
	for i: int in ticks:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

## Results and the notice refuse a confirm for a moment of wall-clock time, which fixed-fps frames outrun.
func _wall_grace() -> void:
	var shown := Time.get_ticks_msec()
	while Time.get_ticks_msec() - shown < GRACE_MSEC:
		await process_frame

## Enter on a focused, visible, enabled button.
func _press(button: Button, label: String) -> void:
	_check(button.is_visible_in_tree() and not button.disabled, label + " can be pressed")
	button.grab_focus()
	await process_frame
	_send_key(KEY_ENTER, true)
	await process_frame
	_send_key(KEY_ENTER, false)
	await _frames(3)

func _send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _interact() -> void:
	await _until_true(func() -> bool: return arena.player.motor.is_on_floor() and arena.player.is_neutral(), 120)
	var code := InputSettings.current_key(AshCampaignInteract.ACTION) as Key
	_send_key(code, true)
	await _frames(3)
	_send_key(code, false)
	await _frames(3)

func _walk(target: Vector3, reach: float, ticks: int) -> void:
	for i: int in ticks:
		var offset: Vector3 = target - arena.player.motor.global_position
		offset.y = 0
		if offset.length() <= reach or arena.player.is_dead():
			break
		bot.steer(offset)
		await physics_frame
	bot.steer(Vector3.ZERO)
	await _frames(2)

## The shared bot, plus the two reads the legs need: dodge an unguardable wind-up, wait out a raised tower shield.
func _bot_step() -> void:
	room.enemies = arena.grunts
	_dodge_rest -= 1
	var foot: Vector3 = arena.player.motor.global_position
	for body: Node in arena.grunts:
		if not body.has_method("get_threat"):
			continue
		var threat: Dictionary = body.get_threat()
		if bool(threat.get("unblockable", false)) and bool(threat.get("threatening", false)) \
				and float(threat.get("seconds_to_strike", 9.0)) < 0.45 and _dodge_rest <= 0:
			var away: Vector3 = foot - (body as Node3D).global_position
			away.y = 0
			bot.release()
			bot.steer(away)
			_tap(KEY_F)
			_dodge_rest = 30
			return
	if _dodge_rest > 18:
		return
	var at: Node3D = bot.target()
	if at != null and at.has_method("shield_raised") and at.shield_raised():
		if not bot._answer(foot):
			var to := Vector3(at.global_position.x - foot.x, 0.0, at.global_position.z - foot.z)
			bot.steer(to if to.length() > Bot.REACH else Vector3.ZERO)
		return
	bot.step()

func _fight(ticks: int = 12000) -> void:
	for i: int in ticks:
		if arena.grunts.is_empty() or arena.player.is_dead():
			break
		_bot_step()
		await physics_frame
	bot.release()
	await _frames(30)

func _absorb() -> void:
	await _until_true(func() -> bool: return arena.player.is_neutral(), 120)
	_tap(KEY_C)
	await _frames(100)

# ---- the five legs, as each chapter's leg smoke walks them ---------------------

func _leg_foundry() -> void:
	for i: int in CastingRoad.CHANNELS.size():
		var z: float = CastingRoad.CHANNELS[i]
		var ram: Node = route.leg.hazards[0][i]
		await _walk(Vector3(0, 0, z + 1.8), 0.2, 240)
		await _until_true(func() -> bool: return ram._phase == HAMMER_HOT, 240)
		await _until_true(func() -> bool: return ram._phase == HAMMER_COOL, 60)
		await _walk(Vector3(0, 0, z - 2.0), 0.3, 120)
	await _walk(Vector3(0, 0, 45.0), 0.4, 120)
	await _walk(Vector3(0, 0, 40.0), 0.4, 200)
	await _fight()
	await _absorb()
	for lever: Vector3 in [Vector3(4.9, 0, 12.0), Vector3(-4.9, 0, 16.0)]:
		await _walk(lever, 0.35, 600)
		await _interact()
		await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 2.5), 0.4, 600)

func _leg_wharf() -> void:
	await _walk(Vector3(0, 0, 54.0), 0.4, 300)
	await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 40.0), 0.6, 600)
	for winch: Vector3 in [Vector3(4.9, 0, 26.0), Vector3(-4.9, 0, 31.0)]:
		await _walk(winch, 0.35, 600)
		await _interact()
		await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 19.0), 0.6, 600)
	await _walk(Vector3(0, 0, 15.5), 0.4, 300)
	await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 2.5), 0.4, 600)

func _leg_grove() -> void:
	await _walk(Vector3(0, 0, 55.5), 0.4, 300)
	await _cut_knot(&"gate_w", 1200)
	await _fight()
	await _cut_knot(&"gate_e", 900)
	await _absorb()
	await _walk(Vector3(0, 0, 38.0), 0.4, 600)
	await _fight()
	await _absorb()
	await _walk(Vector3(1.2, 0, maxf(arena.player.motor.global_position.z, 34.0)), 0.4, 300)
	await _walk(Vector3(0.6, 0, 27.0), 0.5, 400)
	await _walk(Vector3(0, 0, 18.0), 0.4, 900)
	await _fight(15000)
	await _absorb()
	await _walk(Vector3(0, 0, 2.0), 0.4, 600)

## Sword only at the knot; the watch is left for _fight.
func _cut_knot(id: StringName, ticks: int) -> void:
	var target: Vector3 = GroveFloor.GATE_ROOTS[id]
	for i: int in ticks:
		if route.gate_cuts.has(id) or arena.player.is_dead():
			break
		var offset: Vector3 = target - arena.player.motor.global_position
		offset.y = 0
		if offset.length() > 1.1:
			bot.steer(offset)
		elif i % 14 == 0:
			bot.steer(offset)
			await physics_frame
			bot.release()
			_tap(KEY_J)
		else:
			bot.release()
		await physics_frame
	bot.release()
	await _frames(20)

func _leg_street() -> void:
	var before := Vector3(0, 0, 1.4)
	await _walk(LampStreet.DARK_LAMPS[LampStreet.true_lamp()] + before, 0.3, 600)
	await _interact()
	await _walk(Vector3(0, 0, 44.0), 0.5, 600)
	await _walk(Vector3(0, 0, 36.5), 0.4, 600)
	await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 23.0), 0.6, 600)
	await _walk(Vector3(0, 0, 18.5), 0.4, 600)
	await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 22.0), 0.5, 600)
	for i: int in [1, 2, 0]:
		await _walk(LampStreet.SQUARE_LAMPS[i] + before, 0.35, 600)
		await _interact()
	await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 12.0), 0.5, 600)
	await _walk(Vector3(0, 0, 2.5), 0.4, 900)

func _leg_slope() -> void:
	for i: int in SlopeRoad.BANDS.size():
		var z: float = SlopeRoad.BANDS[i].z
		await _walk(Vector3(0, 0, z + 2.4), 0.2, 240)
		var field: Node = route.leg.hazards[0][i]
		var strikes: int = field.hands.strikes
		await _until_true(func() -> bool: return field.hands.strikes > strikes, 400)
		await _frames(3)
		await _walk(Vector3(0, 0, z - 3.4), 0.3, 150)
	await _walk(Vector3(0, 0, 40.0), 0.4, 120)
	await _walk(Vector3(0, 0, 35.0), 0.4, 200)
	await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 22.0), 0.5, 600)
	for fragment: Vector3 in [Vector3(4.8, 0, 12.9), Vector3(-4.8, 0, 17.6)]:
		await _walk(fragment, 0.35, 600)
		await _interact()
	await _fight()
	await _absorb()
	await _walk(Vector3(0, 0, 8.0), 0.5, 600)
	await _walk(Vector3(0, 0, 2.0), 0.4, 600)
