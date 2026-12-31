extends SmokeBase
## Cold crown and eight predecessor saves are fixtures. The order runs in the real arena.
const Home := preload("res://tests/playtest/support/throne_home_fixture.gd")
const Route := preload("res://game/campaign/throne/route/throne_route.gd")
const Plan := preload("res://game/campaign/throne/logic/throne_plan.gd")
const Story := preload("res://game/campaign/throne/story/throne_story.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const ACTION := AshCampaignInteract.ACTION
const ACTION_LABEL := Story.ORDER_ACTION_LABEL
const DISTANT := "The officer waits on the road back"
const WRONG_FACING := "Face the waiting ranks"

var _arena: Node3D
var _route: Route
var _crown_digest: String

func _run() -> void:
	IsolatedUserConfig.begin("throne_pilot_order")
	InputSettings.reset_to_defaults()
	var home: Home = Home.new()
	var old_path: String = ThroneChapter.save_path
	ThroneChapter.save_path = "user://throne-pilot-order-%d.cfg" % OS.get_process_id()
	ThroneChapter.reset()
	if home.setup() and _stage_crown():
		var predecessor_digests: Array[String] = []
		for path: String in home.paths:
			predecessor_digests.append(FileAccess.get_sha256(path))
		await _exercise_post()
		for i: int in home.paths.size():
			_check(FileAccess.get_sha256(home.paths[i]) == predecessor_digests[i],
				"predecessor %d remains byte-identical" % (i + 1))
	else:
		_check(false, "isolated eighth-seal and cold crown fixtures")
	paused = false
	Input.action_release("ui_cancel")
	home.close()
	DirAccess.remove_absolute(ThroneChapter.save_path)
	ThroneChapter.save_path = old_path
	ThroneChapter.reset()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	InputSettings.reset_to_defaults()
	IsolatedUserConfig.end()
	_finish("throne_pilot_order_smoke")

func _stage_crown() -> bool:
	if ThroneChapter.resume() != OK:
		return false
	var run: ThroneChapter.Run = ThroneChapter.run
	if not (run.pass_gate() and run.break_stone() and run.take_crown()):
		return false
	ThroneChapter.reset()
	return ThroneChapter.resume() == OK and ThroneChapter.run.rooms == 3

func _exercise_post() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 23
	_crown_digest = FileAccess.get_sha256(ThroneChapter.save_path)
	_arena = (load(ThroneChapter.MAP) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_route = _arena._campaign_route as Route
	var motor: AshPlayerMotor = _arena.player.motor
	input_target = _arena.player
	var bot: Bot = Bot.new(_arena, _key)
	await _frames(55)
	_keyboard(KEY_G, true)
	await _frames(1)
	_check(_route._hint.text == DISTANT and _waiting(), "fresh press at a distance keeps the officer's directions and saves nothing")
	_keyboard(KEY_G, false)
	motor.global_position = Plan.ORDER_POINT - Plan.ORDER_FACING * 1.3 + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.reset_physics_interpolation()
	await _frames(5)
	_keyboard(KEY_G, true)
	await _frames(1)
	_check(motor.is_on_floor() and _route._hint.text == WRONG_FACING and not _route.order_armed and _waiting(),
		"a grounded fresh press while facing the throne leaves the facing instruction")
	bot.steer(-Plan.ORDER_FACING)
	await _frames(15)
	bot.steer(Vector3.ZERO)
	await _frames(12)
	_check(_route._hint.text == DISTANT and AshCampaignInteract.held(), "begin the held approach outside the post")
	bot.steer(Plan.ORDER_FACING)
	await _frames(24)
	bot.steer(Vector3.ZERO)
	await _frames(12)
	_check(_route._hint.text == ACTION_LABEL and not _route.order_armed and _waiting(),
		"holding Interact while approaching and turning toward the ranks shows only the action")
	_keyboard(KEY_G, false)
	await _frames(1)
	_check(_ready_prompt("G") and _waiting(), "one release tick shows the binding and arms without ordering")

	_keyboard(KEY_SPACE, true)
	await _frames(6)
	_keyboard(KEY_SPACE, false)
	_keyboard(KEY_G, true)
	await _frames(1)
	_check(not motor.is_on_floor() and _route._hint.text == DISTANT and not _route.order_armed and _waiting(),
		"a fresh airborne press at the post keeps the road instruction and saves nothing")
	_keyboard(KEY_G, false)
	await _frames(55)
	_check(motor.is_on_floor() and _ready_prompt("G"), "landing restores the release-ready prompt")
	Input.action_press("ui_cancel")
	await _frames(1)
	_check(_route._hint.text == ACTION_LABEL and not _route.order_armed and _waiting(),
		"cancel disarms while the action label stays visible")
	Input.action_release("ui_cancel")
	await _frames(1)
	_check(_ready_prompt("G"), "cancel release restores readiness")

	_keyboard(KEY_F1, true)
	await _frames(2)
	_keyboard(KEY_F1, false)
	_check(paused, "the controls overlay pauses the arena")
	_keyboard(KEY_G, true)
	await _frames(2)
	_keyboard(KEY_F1, true)
	await _frames(2)
	_keyboard(KEY_F1, false)
	_check(not paused and _route._hint.text == ACTION_LABEL and _waiting(),
		"resuming with Interact held neither offers a binding nor saves")
	_keyboard(KEY_G, false)
	await _frames(1)
	_check(_ready_prompt("G"), "a release after resume restores the current key")

	_check(InputSettings.set_binding(ACTION, KEY_N).is_empty(), "rebind Interact to an unused key")
	_keyboard(KEY_N, true)
	await _frames(2)
	_check(_route._hint.text == ACTION_LABEL and _waiting(), "a press inherited across rebinding stays action-only")
	_keyboard(KEY_N, false)
	await _frames(1)
	_check(_ready_prompt("N"), "the first release shows the rebound key")
	_keyboard(KEY_G, true)
	await _frames(1)
	_check(_ready_prompt("N") and _waiting(), "the old key neither changes readiness nor issues an order")
	_keyboard(KEY_G, false)

	await _failed_write_and_retry()
	if _route.commands == 1:
		await _check_ending()

func _failed_write_and_retry() -> void:
	# Refuse the real run's temporary file while preserving the published crown save.
	var staging_path: String = _route.run._store._staging_path
	if DirAccess.make_dir_absolute(staging_path) != OK:
		_check(false, "create an isolated write fault")
		return
	_keyboard(KEY_N, true)
	await _frames(1)
	_check(_route.run.save_error != OK and _waiting() and _route._hint.text == ACTION_LABEL
		and _arena.hud.center_label.text == "Order not saved. Release and try again.",
		"a fresh rebound press fails the disk write and retains save-failure feedback")
	DirAccess.remove_absolute(staging_path)
	_keyboard(KEY_N, false)
	await _frames(1)
	_check(_route._order_delay > 0.0 and _route._hint.text == ACTION_LABEL and not _route.order_armed and _waiting(),
		"releasing during the retry cooldown keeps the action label alone")
	_pad(JOY_BUTTON_DPAD_DOWN, true)
	await _frames(55)
	_check(_route._order_delay == 0.0 and _route._hint.text == ACTION_LABEL and not _route.order_armed and _waiting(),
		"a pad press during cooldown cannot arm, show a binding or auto-retry when cooldown expires")
	_pad(JOY_BUTTON_DPAD_DOWN, false)
	await _frames(1)
	_check(_ready_prompt("pad D-Pad Down") and _waiting(), "one pad release tick shows its binding without ordering")
	_pad(JOY_BUTTON_DPAD_DOWN, true)
	await _frames(3)
	_pad(JOY_BUTTON_DPAD_DOWN, false)
	var cold: ThroneChapter.Run = ThroneChapter.peek()
	# The duel's Style rank reaches the run's stats through the arena's wiring; this fixture skips the duel.
	_arena.stats.observe_style({"rank_index": 3, "rank": "A", "best_combo": 4})
	_check(_route.commands == 1 and cold.ending_pending and cold.withdrawal_ordered and cold.cradle_released
		and _route._hint.text == "Withdrawal ordered", "only a fresh pad retry saves one order and shows its receipt")

func _check_ending() -> void:
	await _frames(165)
	_check(current_scene != null and current_scene.scene_file_path == ThroneChapter.ENDING
		and current_scene.view != null, "the stored order opens the authorized epilogue")
	_keyboard(KEY_ESCAPE, true)
	await _frames(2)
	_keyboard(KEY_ESCAPE, false)
	await _frames(20)
	var card: Array = current_scene.find_children("*", "Label", true, false).filter(func(label: Label) -> bool:
		return label.text.contains("Chapter Style A") and label.is_visible_in_tree())
	_check(current_scene.scene_file_path == ThroneChapter.ENDING and card.size() == 1,
		"the finale shows its chapter Style rank after the epilogue")
	var home_buttons: Array = current_scene.find_children("*", "Button", true, false).filter(func(button: Button) -> bool:
		return button.text == "Return to title")
	_check(home_buttons.size() == 1 and root.gui_get_focus_owner() == home_buttons[0], "one focused way home")
	if not home_buttons.is_empty():
		home_buttons[0].pressed.emit()
	await _frames(20)
	ThroneChapter.reset()
	_check(current_scene != null and current_scene.scene_file_path == PlaytestSession.MENU_SCENE
		and ThroneChapter.resume() == OK and ThroneChapter.run.part_i_complete
		and ThroneChapter.destination() == PlaytestSession.MENU_SCENE,
		"acknowledgement reaches title and a cold resume stays complete")

func _waiting() -> bool:
	return (_route.commands == 0 and _route.run.rooms == 3 and not _route.run.withdrawal_ordered
		and not _route.run.cradle_released and FileAccess.get_sha256(ThroneChapter.save_path) == _crown_digest)

func _ready_prompt(binding: String) -> bool:
	return _route.order_armed and _route._hint.text == "%s   ·   %s" % [binding, ACTION_LABEL]

func _keyboard(code: Key, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _pad(code: JoyButton, down: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
