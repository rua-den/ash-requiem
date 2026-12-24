extends "res://tests/playtest/garden_save_base.gd"
## What the Campaign puts on screen: checkpoints and watches by name (never an internal id), winch words over Kane's
## head, the 08a still zone on floor the camera can see, and Kagari's line clear of her, her bar and Kane.

const Tuning := preload("res://game/campaign/garden/route/garden_route_tuning.gd")
const Presence := preload("res://game/campaign/garden/boss/kagari_presence.gd")
const MapRoute := preload("res://game/campaign/maps/campaign_map_route.gd")
## Watches whose objective is its own sentence.
const OWN_LINE: Array[String] = ["A1", "B1", "04c", "05a", "05b", "06"]
## The near (south and east) rails hide this much floor behind them from the camera, plus the rail's half width.
const RAIL_SHADOW_M := 0.9

var _arena: Node
var _route: Variant
var _ids: Array[String] = []

func _run() -> void:
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 7
	IsolatedUserConfig.begin("campaign_screen")
	PlaytestLogger.log_dir = "user://iso_campaign_screen_logs"
	_setup("campaign_screen")
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	_names()
	await _garden()
	await _veyr()
	CampaignBook.reset()
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_wipe()
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_SCREEN_SMOKE")

func _names() -> void:
	for checkpoint: Dictionary in Run.DATA.checkpoints:
		var id: String = checkpoint["id"]
		_ids.append(id)
		_check(not Run.DATA.checkpoint_name(id).is_empty(), "Garden checkpoint %s has a name" % id)
	for id: String in Veyr.CHECKPOINTS:
		_ids.append(id)
		_check(not String(Veyr.CHECKPOINT_NAMES.get(id, "")).is_empty(), "Veyr checkpoint %s has a name" % id)
	for id: String in Run.DATA.groups.keys() + Veyr.DATA.groups.keys() + Run.DATA.chests.keys():
		if id.length() > 1:
			_ids.append(id)
	for id: String in Veyr.DATA.groups:
		_check(id in OWN_LINE or MapRoute.GROUP_NAMES.has(id), "Veyr watch %s has a name" % id)

## Flashes may be letter-spaced, so compare without spaces.
func _no_ids(text: String, label: String) -> void:
	var bare := text.replace(" ", "")
	var found := _ids.filter(func(id: String) -> bool: return bare.containsn(id))
	_check(found.is_empty(), "%s shows no internal id: '%s' %s" % [label, text, found])

func _flashed(label: String) -> void:
	var text: String = _arena.hud.center_label.text
	_check(not text.is_empty(), label + " flashes")
	_no_ids(text, label)

func _load(path: String) -> void:
	var old := current_scene
	change_scene_to_file(path)
	for i in 600:
		await process_frame
		if current_scene != null and current_scene != old and bool(current_scene.get("ready_ok")):
			break
	_arena = current_scene
	_route = _arena.get("_campaign_route")
	await _frames(3)

## Clears groups through the run, then lets the route put the new checkpoint on screen.
func _advance(ids: Array, checkpoint: String) -> void:
	_arena.hud.center_label.text = ""
	_clear_all(_route.run, ids)
	_route._refresh()
	_check(_route.run.local_checkpoint() == checkpoint, "%s is reached" % checkpoint)
	_flashed(checkpoint)

func _results_name(id: String) -> void:
	_no_ids(_arena.results._checkpoint_name(id), "Results for " + id)

func _labels_over_kane(label: String) -> void:
	for id: String in _route._labels:
		var height: float = _route._labels[id].global_position.y - _route.layout.to_global(_route.layout.point(id)).y
		_check(height >= 2.4, "%s: the words at %s stand over Kane's head (%.2f m)" % [label, id, height])

func _garden() -> void:
	CampaignBook.chapter = GardenChapter.ID
	_check(GardenChapter.resume() == OK, "a fresh Garden run starts")
	await _load(GardenChapter.MAP_THREE_SCENE)
	_flashed("the ash road")
	_advance(["07a", "07b", "07c"], "M3_07C")
	await _load(GardenChapter.MAP_THREE_SCENE)
	_flashed("continuing the ash road")
	_advance(["07d", "07e", "07f", "07g"], "M3_07G")
	_check(_route.run.change_map(4), "on to the terraces")
	await _load(GardenChapter.MAP_FOUR_SCENE)
	_flashed("the terraces")
	_labels_over_kane("map IV")
	_zone_on_floor()
	_advance(["08a", "08b"], "M4_FORK")
	_advance(["U1", "U2", "U3"], "M4_POOL")
	_advance(["08c", "08d"], "M4_STEPS")
	for checkpoint: Dictionary in Run.DATA.checkpoints:
		_results_name(checkpoint["id"])
	await _kagari_line()

func _zone_on_floor() -> void:
	var tuning: Tuning = load("res://game/campaign/garden/route/garden_route_tuning.tres")
	var zone: AshGardenZoneDef = load("res://game/campaign/garden/rules/still_zone.tres")
	var floor_box: AABB = _route.layout.area("08a")
	var spot: Vector2 = tuning.zone_spots["08a"]
	_check(is_equal_approx(zone.radius_m, 5.0), "the still zone is still 5 m")
	_check(spot.y + zone.radius_m <= floor_box.end.z - RAIL_SHADOW_M, "08a's zone clears the south rail")
	_check(spot.x + zone.radius_m <= floor_box.end.x - RAIL_SHADOW_M and spot.x - zone.radius_m >= floor_box.position.x + 0.12,
		"08a's zone clears the side rails")

func _kagari_line() -> void:
	var motor: CharacterBody3D = _arena.player.motor
	var at: Vector3 = _route.layout.point("09") + Vector3(0.0, AshPlayerAerial.STAND_HEIGHT + 0.01, -1.0)
	motor.global_position = at
	motor.reset_physics_interpolation()
	_arena.camera_rig.teleport_to_floor(at.y)
	await _frames(20)
	var boss: AshGardenKagari = _route.field.boss
	_check(boss != null and not boss.presence.line().is_empty(), "Kagari speaks as she wakes")
	if boss == null:
		return
	var camera: Camera3D = root.get_camera_3d()
	var height := root.get_visible_rect().size.y
	var top := Presence.LINE_TOP * height
	var bar: Node3D = boss.get_node("HealthBar")
	_check(camera.unproject_position(bar.global_position).y < camera.unproject_position(boss.global_position).y,
		"her bar is over her")
	_check(camera.unproject_position(boss.global_position + Vector3.DOWN).y < top, "the line starts below her and her bar")
	_check(camera.unproject_position(motor.global_position + Vector3.DOWN).y < top, "and below Kane")
	_check(Presence.LINE_BOTTOM * height <= height - 110.0, "and above the controls hint")

func _veyr() -> void:
	CampaignBook.chapter = VeyrChapter.ID
	var path := "user://iso_campaign_screen_%d_veyr2.cfg" % OS.get_process_id()
	VeyrChapter.save_path = path
	var fresh: Veyr = Veyr.new(path)
	fresh.complete_opening()
	_check(VeyrChapter.resume(), "a Veyr run opens")
	await _load(VeyrChapter.destination())
	_flashed("Veyr's start")
	_veyr_advance(["01a", "01b", "02a", "02b"], "CPR")
	await _load(VeyrChapter.destination())
	_flashed("continuing Veyr")
	_labels_over_kane("Veyr I")
	_veyr_advance(["A1", "A2", "A3", "A4", "04a", "04b"], "CPR")
	_check(_route.run.operate_court_winch(), "the lift is raised")
	_veyr_advance(["04c"], "CP1")
	_objectives()
	_check(_route.run.change_map(2), "on to the Bellfoundry")
	await _load(VeyrChapter.destination())
	_labels_over_kane("Veyr II")
	_veyr_advance(["05a", "05b"], "CP1")
	_arena.hud.center_label.text = ""
	_check(_route.run.stop_machine(), "the forge stops")
	_route._refresh()
	_flashed("CPX")
	_veyr_advance(["05c", "05d", "05e"], "CP2")
	for id: String in Veyr.CHECKPOINTS:
		_results_name(id)

func _veyr_advance(groups: Array, checkpoint: String) -> void:
	var before: String = _route.run.checkpoint
	_arena.hud.center_label.text = ""
	_veyr_clear(_route.run, groups)
	_route._refresh()
	_check(_route.run.checkpoint == checkpoint, "%s is the checkpoint" % checkpoint)
	if before != checkpoint:
		_flashed(checkpoint)

func _objectives() -> void:
	for id: String in Veyr.DATA.groups:
		_route.run.active_group = id
		_no_ids(_route._objective(), "objective of " + id)
	_route.run.active_group = ""
