extends SmokeBase
## Kagari's gate: the beta preset without the dev flag, earned by clearing map VIII (stored or derived from the save),
## no progress for a dev-only Kagari, the one-time notice, and New Game+ played as her with Kane as the companion.

const Home := preload("res://tests/playtest/support/throne_home_fixture.gd")
const Menu := preload("res://game/ui/main_menu.tscn")
const ArenaScene := preload("res://game/playtest/playtest_arena.tscn")
const VRun := preload("res://game/campaign/veyr/logic/run.gd")

var _home := Home.new()
var _saved: Dictionary = {}

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	IsolatedUserConfig.begin("kagari_unlock")
	_saved = {"veyr": VeyrChapter.save_path, "throne": ThroneChapter.save_path, "abyss": AzrakarChapter.save_path,
		"log": PlaytestLogger.log_dir}
	PlaytestLogger.log_dir = "user://iso_kagari_unlock_logs"
	var stamp := "%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	VeyrChapter.save_path = "user://kagari-veyr-%s.cfg" % stamp
	ThroneChapter.save_path = "user://kagari-throne-%s.cfg" % stamp
	AzrakarChapter.save_path = "user://kagari-abyss-%s.cfg" % stamp
	_presets()
	_gate_before_map_eight()
	await _dev_only_banks_nothing()
	_earned_from_the_save()
	await _notice_after_map_eight()
	await _earned_banks_again()
	await _new_game_plus_as_kagari()
	for path: String in [VeyrChapter.save_path, ThroneChapter.save_path, AzrakarChapter.save_path]:
		DirAccess.remove_absolute(path)
	VeyrChapter.save_path = _saved.veyr
	ThroneChapter.save_path = _saved.throne
	AzrakarChapter.save_path = _saved.abyss
	PlaytestLogger.log_dir = _saved.log
	CampaignBook.reset()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("KAGARI_UNLOCK_SMOKE")

## The closed beta must not ship the dev unlock; the playtest zip keeps it.
func _presets() -> void:
	var presets := ConfigFile.new()
	_check(presets.load("res://export_presets.cfg") == OK, "export presets parse")
	var features: Dictionary = {}
	for section: String in presets.get_sections():
		if presets.has_section_key(section, "name"):
			features[presets.get_value(section, "name")] = String(presets.get_value(section, "custom_features", "")).split(",", false)
	_check(features.has("Windows Beta"), "there is a beta preset")
	_check(features.has("Windows Beta") and "dev_roster" not in (features["Windows Beta"] as PackedStringArray),
		"the beta preset does not carry dev_roster")
	_check("dev_roster" in (features.get("Windows Release", PackedStringArray()) as PackedStringArray),
		"the playtest preset keeps dev_roster")
	var build := FileAccess.get_file_as_string("res://scripts/build_windows.py")
	_check('BETA_PRESET = "Windows Beta"' in build and '"--beta"' in build, "the build script exports that preset for --beta")

func _gate_before_map_eight() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_check(not CharacterRegistry.kagari_earned(), "a fresh profile has not earned Kagari")
	for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING, PlaytestSession.Mode.LAB]:
		PlaytestSession.mode = mode
		_check(not CharacterRegistry._is_unlocked_for_build(&"kagari", false), "beta build locks her in mode %d" % mode)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_check(CharacterRegistry.is_unlocked(&"kagari") and CharacterRegistry.is_dev_only(&"kagari"), "a dev build opens her as dev-only")
	_check(not CharacterRegistry.is_dev_only(&"ronin"), "Kane is never dev-only")
	_check(CharacterRegistry.campaign_fighter() == &"ronin", "the campaign starts as Kane")
	var notice := AshKagariNotice.open_on(root)
	_check(notice == null, "nothing is announced before map VIII")

func _arena(mode: int) -> Node:
	PlaytestSession.mode = mode
	PlaytestSession.endless = false
	var arena: Node = ArenaScene.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(4)
	return arena

func _drop(node: Node) -> void:
	paused = false
	current_scene = null
	node.queue_free()
	await process_frame
	await process_frame

func _dev_only_banks_nothing() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_check(CharacterRegistry.select(&"kagari"), "dev build picks Kagari")
	var arena := await _arena(PlaytestSession.Mode.PLAY)
	_check(arena.player.get_meta("character_id") == &"kagari", "the Lab is played as Kagari")
	_check(not arena._settlement.banks_progress and not arena.has_node("WeaponMastery"), "no weapon mastery for a dev-only run")
	var summary := {"outcome": "VICTORY", "rank": "S", "time": 90.0, "max_combo": 20}
	arena._settlement.add_defeat_context(summary, 3)
	arena._settlement._settle_economy(summary, arena.souls, 0, true)
	arena._settlement.flush_writes()
	_check(not summary.has("record") and not summary.has("economy"), "no record and no Cinders for a dev-only run")
	await _drop(arena)

## A save that already cleared VIII, from before the flag existed.
func _earned_from_the_save() -> void:
	var run := AzrakarChapter.Run.new(AzrakarChapter.save_path)
	var state: Dictionary = run._snapshot()
	state.merge({"rooms": 4, "surrender_side": 1, "seal": true, "chapter_complete": true, "ending_pending": false,
		"ending_ack": true, "leg": 3}, true)
	_check(run._store.write(state) == OK, "fixture: map VIII cleared")
	_check(CharacterRegistry.kagari_earned() and not CharacterRegistry.is_dev_only(&"kagari"), "the seal in the save earns her")
	for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING, PlaytestSession.Mode.LAB]:
		PlaytestSession.mode = mode
		_check(CharacterRegistry._is_unlocked_for_build(&"kagari", false), "earned: open in the beta build, mode %d" % mode)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_check(run.start_new() and CharacterRegistry.kagari_earned(), "replaying VIII keeps her")

func _pad(button: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button as JoyButton
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _notice_after_map_eight() -> void:
	var unread := AshKagariNotice.open_on(root)
	_check(unread != null and paused, "the notice pauses the tree")
	unread.queue_free()
	await _frames(2)
	_check(not paused and CharacterRegistry.kagari_unannounced(), "freed unread: the tree runs again and she is still to be told")
	var arena := await _arena(PlaytestSession.Mode.LAB)
	arena._last_summary = {"outcome": "VICTORY", "chapter": AzrakarChapter.ID, "rank": "A", "time": 60.0}
	arena._present_results_deferred()
	await _frames(4)
	var found: Array[Node] = arena.get_children().filter(func(n: Node) -> bool: return n is AshKagariNotice)
	_check(found.size() == 1 and not arena.results.visible, "clearing map VIII shows the notice before Results")
	if found.size() == 1:
		var notice := found[0] as AshKagariNotice
		await process_frame
		_check(notice.button.has_focus() and paused, "the button is focused and the arena waits")
		await _pad(JOY_BUTTON_A)
		_check(is_instance_valid(notice) and notice.visible, "a held or early press does not dismiss it")
		while not notice.armed():
			await process_frame
		await _pad(JOY_BUTTON_A)
		_check(not is_instance_valid(notice) or not notice.visible, "pad A dismisses it")
		await _frames(2)
		_check(arena.results.visible, "Results follow the notice")
	_check(not CharacterRegistry.kagari_unannounced() and AshKagariNotice.open_on(root) == null, "it is shown once")
	DirAccess.remove_absolute(AzrakarChapter.save_path)
	_check(CharacterRegistry.kagari_earned(), "once announced she stays even if the VIII save goes")
	await _drop(arena)

func _earned_banks_again() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	CharacterRegistry.select(&"kagari")
	var arena := await _arena(PlaytestSession.Mode.PLAY)
	_check(arena._settlement.banks_progress and arena.has_node("WeaponMastery"), "an earned Kagari banks progress")
	await _drop(arena)

func _new_game_plus_as_kagari() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	CharacterRegistry.select(&"ronin")
	_check(_home.setup(), "eight earlier seals")
	var finale := ThroneChapter.Run.new(ThroneChapter.save_path)
	_check(finale.start_new() and finale.pass_gate() and finale.break_stone() and finale.take_crown()
		and finale.order_withdrawal() and finale.finish_ending(), "finished Finale")
	var menu: Variant = Menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_campaign()
	await process_frame
	menu.veyr_replay_button.grab_focus()
	var veyr_sha := FileAccess.get_sha256(VeyrChapter.save_path) # the fixture's Veyr save, seal I earned
	await _pad(JOY_BUTTON_A)
	var select: CharacterSelect = menu.character_select
	_check(select.visible and FileAccess.get_sha256(VeyrChapter.save_path) == veyr_sha, "New Game+ asks for a fighter and writes nothing yet")
	await _pad(JOY_BUTTON_B)
	_check(not select.visible and menu.chapter_box.visible and FileAccess.get_sha256(VeyrChapter.save_path) == veyr_sha,
		"back returns to the chapters")
	await _pad(JOY_BUTTON_A)
	await process_frame
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	_check(select.continue_button.has_focus(), "pad picks Kagari and lands on Continue")
	await _pad(JOY_BUTTON_A)
	var saved := VRun.new(VeyrChapter.save_path)
	_check(saved.load_save() == OK and saved.has_entitlement(VRun.NEW_GAME_PLUS), "New Game+ is committed")
	_check(PlaytestSession.is_campaign() and CharacterRegistry.campaign_fighter() == &"kagari", "she is the campaign fighter")
	await _frames(30)
	if current_scene != null:
		await _drop(current_scene)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	CharacterRegistry.select(&"ronin")
	CampaignBook.reset()
	await _campaign_arena(&"kagari")
	_check(CharacterRegistry.set_campaign_fighter(&"ronin"), "choose Kane again")
	await _campaign_arena(&"ronin")
	_home.close()

## Morthis, where the companion first stands: the other of the two must be at the player's side.
func _campaign_arena(fighter: StringName) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = MorthisChapter.ID
	MorthisChapter.run = null
	change_scene_to_file(MorthisChapter.MAP_FIVE_SCENE)
	for i in 600:
		await process_frame
		if current_scene != null and bool(current_scene.get("ready_ok")):
			break
	var arena: Node = current_scene
	await _frames(20)
	var tag := String(fighter)
	_check(arena.player.get_meta("character_id") == fighter and CharacterRegistry.selected() == fighter,
		"%s: campaign played as the campaign fighter, not the Lab pick" % tag)
	var companion: Node = arena._campaign_route.companion
	var body: Node = companion.get("_body")
	_check((body is AshCompanionKaneBody) == (fighter == &"kagari") and (body is AshGardenKagariBody) == (fighter == &"ronin"),
		"%s: the companion is the other one" % tag)
	_check(not bool(arena.character_kit.get_hud_data().has_ability), "%s: the ability button is the companion's" % tag)
	var name_of := "Kane" if fighter == &"kagari" else "Kagari"
	_check(("Call " + name_of) in load("res://game/ui/playtest_hud.gd").controls_text(), "%s: HUD calls %s" % [tag, name_of])
	input_target = arena.player
	_tap(KEY_U)
	await _frames(12)
	_check(is_instance_valid(companion.get("_zone")), "%s: the button casts the companion's still" % tag)
	_check(arena.character_kit.times_used == 0, "%s: no second ability fires with it" % tag)
	await _drop(arena)
