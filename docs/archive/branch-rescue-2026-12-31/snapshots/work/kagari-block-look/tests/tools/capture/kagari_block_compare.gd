extends SceneTree
## Record a single side with --write-movie <path> --fixed-fps 60 -- [r34|block] [software].
## Headless execution runs the same combat assertions.

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const ZOOM := 8.5

var _arena: Node3D
var _player: Node3D
var _motor: CharacterBody3D
var _label: Label
var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")


func _step(ticks: int) -> void:
	for tick in ticks:
		await physics_frame


func _until(condition: Callable, limit: int) -> bool:
	for tick in limit:
		if condition.call():
			return true
		await physics_frame
	return false


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	_player.collector.accept_input_event(event)


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _check(result: bool, message: String) -> void:
	print(("PASS " if result else "FAIL ") + message)
	_failed = _failed or not result


func _spawn_grunt(active: bool) -> AshGrunt:
	var grunt := GRUNT.instantiate() as AshGrunt
	_arena.add_child(grunt)
	var facing: Vector3 = _motor.facing
	grunt.global_position = Vector3(_motor.position.x, 0.0, _motor.position.z) + facing * (2.6 if active else 1.3)
	grunt.setup(_player if active else null, null, 701 if active else 700, 12.0)
	_arena.grunts.append(grunt)
	if active:
		_player.set_target_candidates(_arena.grunts)
	return grunt


func _run() -> void:
	IsolatedUserConfig.begin("kagari_block_compare")
	var args := OS.get_cmdline_user_args()
	var block: bool = "block" in args
	if "software" in args:
		AshEnvQuality.forced_level = AshEnvQuality.LOW
	var skin: StringName = &"kagari_block" if block else &"kagari_r34"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	var kagari := CharacterRegistry.get_def(&"kagari")
	if not CharacterRegistry.select(kagari.id) or not SkinRegistry.select(kagari, skin):
		push_error("Could not select " + String(skin))
		quit(1)
		return
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	_arena.set_physics_process(false)
	_player = _arena.player
	_motor = _player.motor
	_player.set_loadout(WeaponRegistry.build_loadout([&"katana"]))
	_arena.hud.hide()
	_arena.camera_rig.set_zoom_target(ZOOM)
	_arena.camera_rig.camera.size = ZOOM
	if block:
		var corner_scene := load("res://game/env/block_corner/block_corner.tscn") as PackedScene
		var corner := corner_scene.instantiate() as Node3D
		corner.set("ruin_corner", Vector2(-4.5, -5.5))
		_arena.add_child(corner)
	_add_labels("KAGARI / BLOCK" if block else "KAGARI / R34")
	await _step(42)

	_label.text = "01   DASH  /  DASH ATTACK"
	var start: Vector3 = _motor.global_position
	_key(KEY_D, true)
	_tap(KEY_F)
	await _step(5)
	_check(_player.is_dodging(), "dash entered dodge state")
	_tap(KEY_J)
	await _step(3)
	_check(_player.get_state_label() == "attack:dash_attack", "dash attack started")
	_key(KEY_D, false)
	await _step(52)
	var travel: float = start.distance_to(_motor.global_position)
	_check(travel > 1.0, "dash distance %.3f m" % travel)

	_motor.global_position = start
	(_motor as Node).call("reset_motion")
	_arena.camera_rig.reset_pose()
	_label.text = "02   LAUNCHER  /  AIR COMBO  /  SLAM"
	var grunt := _spawn_grunt(false)
	var receiver := grunt.get_node("HitReceiver") as HitReceiver
	receiver.max_health = 1000.0
	receiver.reset_health()
	await _step(36)
	_key(KEY_O, true)
	_check(await _until(func() -> bool: return grunt.is_airborne(), 40), "launcher lifted grunt")
	_check(await _until(func() -> bool: return _motor.global_position.y > 1.3, 30), "Kagari followed into air")
	_key(KEY_O, false)
	var before: float = receiver.health
	_tap(KEY_J)
	await _step(10)
	_tap(KEY_J)
	await _step(12)
	_check(receiver.health < before and grunt.is_airborne(), "air combo damage %.2f" % (before - receiver.health))
	_tap(KEY_I)
	_check(await _until(func() -> bool: return _player.get_state_label() == "slam", 24), "slam started")
	_check(await _until(func() -> bool: return _motor.is_on_floor(), 90), "slam landed")
	await _step(65)
	_arena.grunts.erase(grunt)
	grunt.queue_free()

	_label.text = "03   TRUE ISSEN"
	await _step(18)
	grunt = _spawn_grunt(true)
	receiver = grunt.get_node("HitReceiver") as HitReceiver
	before = receiver.health
	var counters: Array[String] = []
	_player.issen_performed.connect(func(kind: String, _target: Node) -> void: counters.append(kind))
	receiver.max_health = 120.0
	receiver.reset_health()
	before = receiver.health
	var cue: bool = await _until(func() -> bool: return bool(grunt.get_threat().get("in_cue", false)), 320)
	_check(cue, "grunt entered real Issen cue")
	if cue:
		_tap(KEY_F)
	_check(await _until(func() -> bool: return not counters.is_empty(), 80), "Issen signal emitted")
	_check(counters == ["true"], "True Issen")
	await _step(50)
	_check(receiver.health < before, "Issen damage %.2f" % (before - receiver.health))
	await _step(25)
	_arena.queue_free()
	await process_frame
	IsolatedUserConfig.end()
	quit(1 if _failed else 0)


func _add_labels(title: String) -> void:
	var overlay := CanvasLayer.new()
	root.add_child(overlay)
	var panel := ColorRect.new()
	panel.color = Color(0.035, 0.045, 0.075, 0.92)
	overlay.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -56
	var title_label := Label.new()
	title_label.text = title
	title_label.position = Vector2(16, 3)
	title_label.add_theme_font_size_override("font_size", 25)
	panel.add_child(title_label)
	_label = Label.new()
	_label.text = "ASH REQUIEM   /   COMBAT LAB"
	_label.position = Vector2(17, 33)
	_label.add_theme_font_size_override("font_size", 15)
	_label.modulate = Color(0.98, 0.64, 0.39)
	panel.add_child(_label)
