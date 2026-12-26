extends SceneTree
## Staged pictures of the real chapter III through the game camera. Staging only: Kane is placed, health is held and
## the boss is moved along by hand, so nothing here is a measurement. Windowed (rendering needs it):
##   xvfb-run -a godot --path . --resolution 1280x720 --script res://tests/tools/morthis_bot/pictures.gd -- out=<dir> scratch=<dir>

const ORDER: Array[String] = ["10a", "10b", "10c", "10d", "10e", "10f"]

var _out := ""
var _scratch := ""
var _only: PackedStringArray = []
var _arena: Node
var _route: Variant
var _player: Node3D


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() == 2:
			match pair[0]:
				"out": _out = pair[1]
				"scratch": _scratch = pair[1]
				"only": _only = pair[1].split(",")
	call_deferred("_run")


func _run() -> void:
	IsolatedUserConfig.begin("morthis_pictures")
	InputSettings.config_path = _scratch.path_join("input.cfg")
	CharacterRegistry.config_path = _scratch.path_join("character.cfg")
	WeaponRegistry.config_path = _scratch.path_join("loadout.cfg")
	SkillProfile.config_path = _scratch.path_join("skills.cfg")
	RunRecords.config_path = _scratch.path_join("records.cfg")
	PlaytestLogger.log_dir = _scratch.path_join("logs")
	MorthisChapter.save_path = _scratch.path_join("morthis.cfg")
	GardenChapter.save_path = _scratch.path_join("garden.cfg")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 1
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	if _only.has("commands"):
		await _shot_commands()
	for shot: String in ["arrival", "strung", "holder", "zone", "well", "boss"]:
		if _only.is_empty() or _only.has(shot):
			await call("_shot_" + shot)
	if _only.is_empty() or _only.has("ending"):
		await _shot_ending()
	quit(0)


func _load(cleared: Array) -> void:
	MorthisChapter.reset()
	CampaignBook.chapter = MorthisChapter.ID
	var run: Variant = MorthisChapter.for_map(5)
	for id: String in cleared:
		run.cleared_groups[id] = true
	var old := _arena
	change_scene_to_file(MorthisChapter.MAP_FIVE_SCENE)
	for i in 600:
		await process_frame
		if current_scene != null and current_scene != old and current_scene.get("ready_ok") == true:
			break
	_arena = current_scene
	_route = _arena.get("_campaign_route")
	_player = _arena.get("player")


func _go(at: Vector3) -> void:
	var motor: CharacterBody3D = _player.motor
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	_arena.camera_rig.teleport_to_floor(at.y)


func _point(id: String) -> Vector3:
	return _route.layout.point(id)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
		_player.health = _player.max_health


func _save(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("PICTURE ", name)


## Puts Kane `back` metres past the group's entry line and lets the fight stand up.
func _fight(id: String, back: float, ticks: int) -> void:
	await _load(ORDER.slice(0, ORDER.find(id)))
	_go(_point(id) + Vector3(0, 0, -back))
	await _wait(ticks)


func _shot_arrival() -> void:
	await _load([])
	await _wait(100)
	await _save("01_arrival")


func _shot_strung() -> void:
	await _fight("10b", 2.0, 70)
	await _save("02_first_strung_group")


func _shot_holder() -> void:
	await _fight("10c", 3.0, 70)
	await _save("03_holder_group")


func _shot_zone() -> void:
	await _fight("10f", 3.0, 60)
	_route.companion.command()
	await _wait(70)
	await _save("04_zone_holds_foes")


## only=commands stages the second press in 10e. Lock the target for the photograph, then
## let the actual zone, pull and cooldown run. No changes to the campaign save outside scratch.
func _shot_commands() -> void:
	await _fight("10e", 2.0, 40)
	var she: AshCompanionKagari = _route.companion
	var target: Node3D
	var anchor: Node3D
	for foe: Node3D in _arena.grunts:
		if foe is AshPuppetHolder:
			anchor = foe
			foe.set_physics_process(false)
		elif foe is AshGrunt:
			foe.practice_dummy = true
		if foe is AshPuppetGrunt or foe is AshPuppetLancer:
			target = foe
	if target == null or anchor == null:
		push_error("10e puppet or holder not found")
		return
	_player.set_physics_process(false)
	_player._targeting.snapshot["locked_id"] = anchor.stable_id
	var feet: Vector3 = _point("10e")
	target.global_position = feet + Vector3(3.0, 0.0, -2.5)
	await _wait(4)
	await _command_frame("01_ready", "still")
	she.command()
	await _wait(8)
	await _command_frame("02_forming", "warn")
	_player._targeting.snapshot["locked_id"] = target.stable_id
	await _wait(28)
	await _command_frame("03_pull", "pull")
	if she.command() != "pull":
		push_error("Expected a legal Pull in 10e")
		return
	await _wait(6)
	await _command_frame("04_spent", "spent")
	await _wait(175)
	await _command_frame("05_recharge", "recharge")
	she.offer(1)
	await _wait(2)
	await _command_frame("06_offer", "recharge")


func _command_frame(filename: String, expected: String) -> void:
	var state: Dictionary = _route.companion.command_state()
	print("COMMAND ", filename, " ", state)
	if _route._badge.phase != expected:
		push_error("Unexpected badge phase for " + filename)
	if DisplayServer.get_name() != "headless":
		await _save(filename)


func _shot_well() -> void:
	await _load(ORDER.slice(0, 3))
	_go(_point("two_at_well") + Vector3(1.0, 0, 1.8))
	await _wait(150)
	await _save("05_the_well")


func _cut_strings(boss: Node) -> void:
	for body: Node in boss.strung_bodies():
		if not body.uncuttable:
			body.receiver.apply_damage({"damage": 999.0, "style_event": "issen_true"})


func _shot_boss() -> void:
	await _load(ORDER + ["W"])
	_go(_point("10z") + Vector3(0, 0, -3.5))
	await _wait(100)
	var boss: Node = _route.field.boss
	await _save("06_boss_phase_one")
	for i in 900:
		if boss.state == AshMorthis.State.TELL and boss._ticks > boss._tell_length() * 0.65:
			break
		await _wait(1)
	await _save("07_boss_tell")
	_cut_strings(boss)
	await _wait(20)
	boss.receiver.apply_damage({"damage": 9999.0, "style_event": "heavy"})
	await _wait(150)
	_cut_strings(boss)
	await _wait(20)
	boss.receiver.apply_damage({"damage": 9999.0, "style_event": "heavy"})
	await _wait(60)
	await _save("08_last_knot")


func _shot_ending() -> void:
	MorthisChapter.reset()
	var run: Variant = MorthisChapter.for_map(5)
	run.ending_pending = true
	run.chapter_complete = true
	change_scene_to_file(MorthisChapter.ending_scene)
	for i in 90:
		await process_frame
	await _save("09_ending_title")
	var scene := current_scene
	while int(scene.get("beat")) < 10:
		await process_frame
	for i in 60:
		await process_frame
	await _save("10_ending_plate")
