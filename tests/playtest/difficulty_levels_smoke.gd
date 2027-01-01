extends SmokeBase
## Difficulty: Normal is identity, Story/Hard scale enemy pools, gates and damage, the choice persists, and the
## settings screen picks it by mouse, keyboard and gamepad (locked while a run is paused).
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/difficulty_levels_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
## Every enemy scene and the pool it is authored with (the Normal size).
const POOLS := {
	"res://game/enemy/grunt.tscn": 60.0,
	"res://game/enemy/elite.tscn": 300.0,
	"res://game/enemy/caster/caster.tscn": 30.0,
	"res://game/enemy/assassin/assassin.tscn": 40.0,
	"res://game/enemy/burster/burster.tscn": 35.0,
	"res://game/enemy/chainbearer/chainbearer.tscn": 60.0,
	"res://game/enemy/lancer/lancer.tscn": 60.0,
	"res://game/campaign/maps/map_two_boss.tscn": 700.0,
	"res://game/campaign/veyr/logic/boss.tscn": 700.0,
	"res://game/campaign/veyr/logic/heavy.tscn": 135.0,
	"res://game/campaign/veyr/logic/shield.tscn": 78.0,
	"res://game/campaign/garden/boss/kagari_demon.tscn": 750.0,
	"res://game/campaign/morthis/boss/morthis.tscn": 900.0,
	"res://game/campaign/morthis/foes/holder.tscn": 90.0,
	"res://game/campaign/morthis/foes/puppet_grunt.tscn": 60.0,
	"res://game/campaign/morthis/foes/puppet_lancer.tscn": 60.0,
	"res://game/campaign/bragor/boss/bragor.tscn": 144.0,
	"res://game/campaign/bragor/boss/hammer_hand.tscn": 45.0,
	"res://game/campaign/gharoth/boss/gharoth.tscn": 188.0,
	"res://game/campaign/nerissa/boss/nerissa.tscn": 131.0,
	"res://game/campaign/nerissa/boss/tower_archer.tscn": 69.0,
	"res://game/campaign/throne/boss/malachar.tscn": 215.0,
	"res://game/campaign/azrakar/boss/azrakar.tscn": 193.75,
}
const CrownReceiver := preload("res://game/campaign/throne/boss/crown_receiver.gd")
const NoctharWatch := preload("res://game/campaign/nocthar/boss/watch.gd")

func _run() -> void:
	InputSettings.config_path = "user://test_difficulty_settings.cfg"
	_clear_config()
	GameSettings.reload()
	_test_levels_and_persistence()
	_test_enemy_pools()
	await _test_damage_and_pause()
	await _test_settings_screen()
	_clear_config()
	_finish("DIFFICULTY_LEVELS_SMOKE")

func _clear_config() -> void:
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))

func _pick(id: StringName) -> AshDifficultyLevel:
	GameSettings.set_difficulty(id)
	GameSettings.reload()
	return AshDifficulty.current()

func _test_levels_and_persistence() -> void:
	var ids: Array = AshDifficulty.levels().map(func(l: AshDifficultyLevel) -> StringName: return l.id)
	_check(ids == [&"story", &"normal", &"hard"], "three levels in menu order %s" % str(ids))
	_check(GameSettings.difficulty() == &"normal" and AshDifficulty.current().id == &"normal", "a fresh config plays Normal")
	_check(AshDifficulty.enemy_hp() == 1.0 and AshDifficulty.enemy_damage() == 1.0, "Normal is exact identity")
	for id: StringName in ids:
		_check(_pick(id).id == id, "%s persists" % id)
	var story := _pick(&"story")
	var hard := _pick(&"hard")
	_check(story.enemy_hp < 1.0 and story.enemy_damage < 1.0 and hard.enemy_hp > 1.0 and hard.enemy_damage > 1.0,
		"Story is softer and Hard is harsher")
	_check(_pick(&"nightmare").id == &"normal", "an unknown saved id reads as Normal")
	_pick(&"normal")

func _spawn(path: String) -> Node:
	var enemy: Node = (load(path) as PackedScene).instantiate()
	root.add_child(enemy)
	return enemy

func _test_enemy_pools() -> void:
	for id: StringName in [&"normal", &"story", &"hard"]:
		var level := _pick(id)
		for path: String in POOLS:
			if not ResourceLoader.exists(path):
				_check(false, "%s exists" % path)
				continue
			var enemy := _spawn(path)
			var receiver: HitReceiver = enemy.receiver
			var expected: float = POOLS[path] * level.enemy_hp
			_check(is_equal_approx(receiver.max_health, expected) and receiver.health == receiver.max_health,
				"%s %s pool %.2f/%.2f, expected %.2f" % [id, path.get_file(), receiver.health, receiver.max_health, expected])
			if id == &"normal":
				_check(receiver.max_health == POOLS[path], "Normal %s pool is exactly the authored one" % path.get_file())
			if enemy.has_method("reset_for_reuse") and path.begins_with("res://game/enemy/"):
				receiver.health = 1.0
				enemy.call("reset_for_reuse")
				_check(is_equal_approx(receiver.health, expected), "%s %s keeps its size when recycled" % [id, path.get_file()])
			_check_gates(id, level, path, enemy)
			enemy.free()
		_check(is_equal_approx(CrownReceiver.stone_health(), CrownReceiver.STONE_HEALTH * level.enemy_hp), "%s crown stone threshold" % id)
		_check_watch(id, level)
	_pick(&"normal")

## Nocthar's keeper has one code-built pool instead of an enemy scene.
func _check_watch(id: StringName, level: AshDifficultyLevel) -> void:
	var watch := NoctharWatch.new()
	var player := Node.new()
	root.add_child(watch)
	watch.setup(player, 1)
	_check(is_equal_approx(watch.pool.max_health, 181.25 * level.enemy_hp) and watch.pool.health == watch.pool.max_health,
		"%s Nocthar pool %.2f" % [id, watch.pool.max_health])
	watch.free()
	player.free()

## Phase gates are health values: they must keep their share of the pool.
func _check_gates(id: StringName, level: AshDifficultyLevel, path: String, enemy: Node) -> void:
	if path.ends_with("kagari_demon.tscn"):
		var floor_health: float = enemy.receiver.floor_health
		_check(is_equal_approx(floor_health, enemy.tuning.gate_health[0] * level.enemy_hp), "%s Kagari first gate %.1f" % [id, floor_health])
	elif path.ends_with("morthis.tscn"):
		var floor_health: float = enemy.receiver.floor_health
		_check(is_equal_approx(floor_health, enemy.tuning.gate_health * level.enemy_hp), "%s Morthis gate %.1f" % [id, floor_health])
	elif path.ends_with("malachar.tscn"):
		enemy.call("set_wings")
		_check(is_equal_approx(enemy.receiver.health, 80.0 * level.enemy_hp), "%s Malachar enters the wings phase at %.1f" % [id, enemy.receiver.health])

func _test_damage_and_pause() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(5)
	var player: Node = arena.get("player")
	for id: StringName in [&"normal", &"story", &"hard"]:
		var level := _pick(id)
		player.health = player.max_health
		player._invuln_left = 0
		player._hitstun_left = 0
		var before: float = player.health
		var outcome: String = player.receive_enemy_attack({"damage": 10.0, "attacker_position": player.motor.global_position + Vector3.FORWARD, "attacker_id": 7})
		_check(outcome == "hit" and is_equal_approx(before - player.health, 10.0 * level.enemy_damage),
			"%s enemy hit takes %.2f (%s)" % [id, before - player.health, outcome])
		if id == &"normal":
			_check(before - player.health == 10.0, "Normal damage is exactly the authored damage")
	_pick(&"normal")
	var pause: Node = arena.find_child("PauseMenu", true, false)
	if pause == null:
		for node: Node in arena.find_children("*", "", true, false):
			if "controls_menu" in node:
				pause = node
				break
	_check(pause != null, "the arena has a pause menu")
	if pause != null:
		var settings: ControlsMenu = pause.controls_menu
		settings.refresh()
		_check(settings.difficulty_locked and settings.difficulty_buttons.is_empty()
			and settings.difficulty_line.text == "Normal. Change it from the main menu.",
			"a paused run shows its difficulty without offering a change (%s)" % settings.difficulty_line.text)
		pause.call("open")
		pause.call("_on_controls")
		await process_frame
		await process_frame
		_check(root.gui_get_focus_owner() == settings.shake_slider, "locked settings still focus their first control")
		settings.close()
		pause.call("resume")
	paused = false
	arena.queue_free()
	current_scene = null
	await _frames(3)

func _accept_key() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _click(at: Vector2) -> void:
	var where := root.get_final_transform() * at
	var motion := InputEventMouseMotion.new()
	motion.position = where
	motion.global_position = where
	Input.parse_input_event(motion)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = where
		event.global_position = where
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _lit(menu: ControlsMenu) -> Array:
	return menu.difficulty_buttons.map(func(b: Button) -> bool: return b.button_pressed)

func _test_settings_screen() -> void:
	_pick(&"normal")
	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	await process_frame
	await process_frame
	var buttons := menu.difficulty_buttons
	_check(buttons.size() == 3 and _lit(menu) == [false, true, false], "the saved level is lit %s" % str(_lit(menu)))
	_check(root.gui_get_focus_owner() == buttons[0], "the screen opens on the difficulty row")
	_check(root.get_visible_rect().encloses(buttons[2].get_global_rect()), "the difficulty row is on screen")
	# Gamepad: D-pad right walks the row, A picks.
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == buttons[2], "D-pad reaches Hard")
	await _pad(JOY_BUTTON_A)
	GameSettings.reload()
	_check(GameSettings.difficulty() == &"hard" and _lit(menu) == [false, false, true], "gamepad A picks Hard %s" % str(_lit(menu)))
	_check(menu.difficulty_line.text == AshDifficulty.current().description, "the line describes the picked level")
	# Keyboard: Enter picks the focused segment; pressing it again keeps it lit.
	buttons[0].grab_focus()
	await _accept_key()
	await _accept_key()
	GameSettings.reload()
	_check(GameSettings.difficulty() == &"story" and _lit(menu) == [true, false, false], "Enter picks Story %s" % str(_lit(menu)))
	# Mouse.
	await _click(buttons[1].get_global_rect().get_center())
	GameSettings.reload()
	_check(GameSettings.difficulty() == &"normal" and _lit(menu) == [false, true, false], "a click picks Normal %s" % str(_lit(menu)))
	GameSettings.set_difficulty(&"hard")
	menu.close()
	menu.open()
	_check(_lit(menu) == [false, false, true], "reopening shows the saved level")
	_pick(&"normal")
	menu.free()
	InputSettings.reset_to_defaults()
