extends "res://tests/playtest/garden_save_base.gd"
## What the Campaign puts on screen: checkpoints and watches by name (never an internal id), a HUD without wave, state
## or build words, a flash right under the objective, winch words over Kane's head that never repeat the top line, a
## winch that shows on the dark floor, the 08a still zone on floor the camera can see, and Kagari's line clear of her,
## her bar and Kane, wherever she stands. Outside the Campaign the HUD is as it was.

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
	for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.LAB, PlaytestSession.Mode.TRAINING]:
		await _other_hud(mode)
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	_names()
	await _garden()
	await _morthis()
	await _veyr()
	CampaignBook.reset()
	MorthisChapter.save_path = MorthisChapter.Run.DEFAULT_SAVE_PATH
	GardenChapter.save_path = GardenChapter.Run.DEFAULT_SAVE_PATH
	VeyrChapter.save_path = VeyrChapter.Run.DEFAULT_SAVE_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	_wipe()
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_SCREEN_SMOKE")

func _stamp(hud: Node) -> Label:
	for label: Label in hud.find_children("*", "Label", true, false):
		if label.text.begins_with("DEV PLAYTEST"):
			return label
	return null

func _other_hud(mode: int) -> void:
	PlaytestSession.mode = mode as PlaytestSession.Mode
	var hud: Node = (load("res://game/ui/playtest_hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	await _frames(2)
	hud.set_stats({"wave": 2, "enemies_left": 0, "kills": 3, "state": "idle", "training": mode != PlaytestSession.Mode.PLAY})
	var text: String = hud.info_label.text
	_check(text.contains("FOES 0") and text.contains("SLAIN 3"), "mode %d keeps its counts: '%s'" % [mode, text])
	_check(hud.state_label.visible and hud.state_label.text == "IDLE", "mode %d keeps the state word" % mode)
	_check(_stamp(hud) != null and _stamp(hud).visible, "mode %d keeps the build stamp" % mode)
	_check(is_equal_approx(hud.center_label.offset_top, 100.0) and hud.center_label.get_theme_font_size("font_size") == 48,
		"mode %d keeps its flash" % mode)
	hud.free()

func _campaign_hud(label: String) -> void:
	var hud: Node = _arena.hud
	hud.set_stats({"wave": 9, "enemies_left": 2, "kills": 5, "time": 61.0, "state": "idle"})
	_check(hud.info_label.text == "FOES 2     01:01", "%s fight line: '%s'" % [label, hud.info_label.text])
	hud.set_stats({"wave": 9, "enemies_left": 0, "kills": 5, "time": 61.0, "state": "idle"})
	_check(hud.info_label.text == "01:01", "%s quiet line: '%s'" % [label, hud.info_label.text])
	_check(not hud.state_label.visible, label + " hides the state word")
	_check(_stamp(hud) != null and not _stamp(hud).visible, label + " hides the build stamp")
	var objective: Label = _route._hint
	var flash: Label = hud.center_label
	var under := flash.get_global_rect().position.y - objective.get_global_rect().end.y
	_check(under >= 0.0 and under <= 12.0, "%s: the flash sits right under the objective (%.1f px)" % [label, under])
	_check(flash.get_global_rect().end.y <= root.get_visible_rect().size.y * 0.14, label + ": the flash stays off the fight")

func _stand(at: Vector3) -> void:
	var motor: CharacterBody3D = _arena.player.motor
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	await _frames(4)

## Out of reach the words say what the thing does; in reach the top line says it and the words only name the thing.
func _words(id: String, long: String, short: String, approach_from := Vector3.LEFT) -> void:
	var note: Label3D = _route._labels[id]
	var at: Vector3 = _route.layout.point(id)
	var outside := at + approach_from * 4.6
	await _stand(outside)
	_check(not note.visible, id + " is hidden beyond the approach range")
	await _stand(at + approach_from * 3.4)
	_check(note.visible and note.text == long, "%s on approach: '%s'" % [id, note.text])
	_check(not _route._hint.text.begins_with(AshCampaignInteract.label() + "    ·    ") and not _route.interact(id),
		id + " cannot be used from the approach range")
	await _stand(at + approach_from)
	var top: String = _route._hint.text
	_check(note.visible and note.text == short, "%s in reach: '%s'" % [id, note.text])
	_check(top.contains(long) and not top.contains(note.text + "    "), "%s: the top line has the action: '%s'" % [id, top])
	_check(note.font_size >= 80 and note.outline_size >= 28 and not note.no_depth_test,
		id + " words are large with a dark edge and use world depth")
	await _stand(outside)
	_check(not note.visible, id + " words disappear on departure")

func _winch_shows() -> void:
	var meshes: Array[Node] = _route.layout.get_node("GardenArt").find_children("Winch*", "MeshInstance3D", false, false)
	_check(meshes.size() == 1, "the Garden winch is drawn on its own")
	if meshes.is_empty():
		return
	var mesh := meshes[0] as MeshInstance3D
	var colors: PackedColorArray = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var brightest := 0.0
	for color: Color in colors:
		brightest = maxf(brightest, color.get_luminance())
		_check(color.g > color.r, "the winch is neither red nor gold")
		if color.g <= color.r:
			break
	var floor_tone: Color = (load("res://game/campaign/garden/art/garden_look.tres") as Resource).get("terrace")
	_check(brightest >= floor_tone.get_luminance() + 0.2, "the winch stands out from the floor (%.2f)" % brightest)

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
	_campaign_hud("map IV")
	_winch_shows()
	_advance(["08a", "08b"], "M4_FORK")
	_advance(["U1", "U2", "U3"], "M4_POOL")
	_advance(["08c", "08d"], "M4_STEPS")
	await _words("winch", "Turn the winch  /  open the middle way", "Winch")
	for checkpoint: Dictionary in Run.DATA.checkpoints:
		_results_name(checkpoint["id"])
	await _kagari_line()

func _morthis() -> void:
	var garden: Run = GardenChapter.run
	if not garden.active_group.is_empty():
		_check(garden.retreat(), "Reset the staged Kagari encounter")
	_clear_all(garden, ["09"])
	_check(garden.finish_rebirth(), "Garden rebirth opens Morthis")
	MorthisChapter.save_path = _save_path.replace("_garden.cfg", "_morthis.cfg")
	CampaignBook.chapter = MorthisChapter.ID
	_check(MorthisChapter.resume() == OK, "Morthis opens its isolated save")
	await _load(MorthisChapter.MAP_FIVE_SCENE)
	_labels_over_kane("Morthis")
	for note: Label3D in _route._labels.values():
		_check(not note.visible, "Morthis finds stay hidden at spawn")
	for id: String in ["10a", "10b"]:
		_check(_route.run.activate(id), id + " is ready on the street")
		for actor: Dictionary in _route.run.actors(id):
			_route.run.register_spawn(actor.id, _route.run.active_attempt)
			_route.run.record_death(actor.id, _route.run.active_attempt)
	await _words("plate_688", "A plate on the stones", "Plate", Vector3.RIGHT)
	await _stand(_route.layout.point("plate_688") + Vector3.RIGHT)
	var inspect := InputEventJoypadButton.new()
	inspect.button_index = JOY_BUTTON_DPAD_DOWN
	inspect.pressed = true
	Input.parse_input_event(inspect)
	Input.flush_buffered_events()
	await _frames(2)
	inspect.pressed = false
	Input.parse_input_event(inspect)
	Input.flush_buffered_events()
	_check(_route._said.has("read_plate_688") and not _route._labels["plate_688"].visible,
		"A simulated pad can read the plate, which stops showing its sign")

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
	await _kagari_line_south(boss, camera, height)

## South of Kane she stands where the subtitle lies: that line takes the band under the flash and stays there.
func _kagari_line_south(boss: AshGardenKagari, camera: Camera3D, height: float) -> void:
	boss.auto_attack = false
	boss.set_physics_process(false)
	var kane: Vector3 = _arena.player.motor.global_position
	var home := boss.global_position
	var label: Label = boss.presence._label
	for south: float in [6.0, 8.0]:
		boss.global_position = Vector3(kane.x, home.y, kane.z + south)
		boss.reset_physics_interpolation()
		await _frames(2)
		boss.presence.say("Then read the arrow.", 200.0)
		await _frames(2)
		var rect := label.get_global_rect()
		var feet := camera.unproject_position(boss.global_position).y
		var bar := camera.unproject_position((boss.get_node("HealthBar") as Node3D).global_position).y
		_check(rect.position.y >= _arena.hud.center_label.get_global_rect().end.y, "%.0f m south: under the flash" % south)
		_check(rect.end.y < bar - 8.0 or rect.position.y > feet, "%.0f m south: clear of her and her bar (%s, %.0f..%.0f)" \
			% [south, rect, bar, feet])
		_check(rect.end.y < camera.unproject_position(kane + Vector3.UP).y, "%.0f m south: clear of Kane" % south)
	var upper := label.get_global_rect()
	boss.global_position = home
	boss.reset_physics_interpolation()
	await _frames(4)
	_check(label.get_global_rect() == upper, "a line never hops while it is read")
	boss.presence.say("Stay. Nothing falls here.", 200.0)
	await _frames(2)
	_check(is_equal_approx(label.get_global_rect().position.y, Presence.LINE_TOP * height), "the next line is low again")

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
	_campaign_hud("Veyr I")
	await _fork_signs()
	_veyr_advance(["A1", "A2", "A3", "A4", "04a", "04b"], "CPR")
	await _words("court_winch", "Raise the hammer lift", "Winch")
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
	var gate: StaticBody3D = _route.passages.get_node("red_door")
	var gate_note: Label3D = _route.passages._notes["red_door"]
	await _stand(_route.layout.point("red_door") + Vector3.BACK * 3.0)
	_check(_route._labels["red_door"].visible and not gate_note.visible and gate.collision_layer != 0,
		"A closed red door shows one caption once its action is offered")
	await _stand(_route.layout.point("red_door") + Vector3.BACK)
	_check(_route.interact("red_door") and not gate.visible and gate.collision_layer == 0
		and not gate_note.is_visible_in_tree() and not _route._labels["red_door"].visible,
		"Opening the red door removes both captions and the blocker")
	for id: String in Veyr.CHECKPOINTS:
		_results_name(id)

## The fork's signs read like the other Veyr words, and an open echo stays over Kane's head.
func _fork_signs() -> void:
	var fork: Node = _route.layout.get_node("CausewayFork")
	for row: Array in [["aqueduct_marker", "waystone_a", "AQUEDUCT"], ["weir_marker", "waystone_b", "NORTH WEIR"]]:
		var sign: Label3D = fork.get_node(String(row[0]) + "/Waystone")
		_check(sign.font_size >= 72 and sign.outline_size >= 20, "%s is large with a dark edge" % row[2])
		var at: Vector3 = _route.layout.point(row[1])
		for offset: Vector3 in [Vector3(0.0, 0.0, -0.9), Vector3(0.0, 0.0, 0.9)]:
			await _stand(at + offset)
			_arena.camera_rig.teleport_to_floor(at.y)
			await _frames(4)
			_check(sign.text.contains("VEYR ECHO"), "%s opens at the marker" % row[2])
			var camera: Camera3D = root.get_camera_3d()
			var font: Font = sign.font if sign.font != null else ThemeDB.fallback_font
			var half := font.get_multiline_string_size(sign.text, HORIZONTAL_ALIGNMENT_CENTER, -1, sign.font_size).y \
				* 0.5 * sign.pixel_size
			var bottom := camera.unproject_position(sign.global_position - camera.global_basis.y * half).y
			var head := camera.unproject_position(_arena.player.motor.global_position + Vector3.UP).y
			_check(bottom < head, "%s echo stays over Kane (%.0f px, head %.0f px)" % [row[2], bottom, head])
		await _stand(at + Vector3(4.0 if row[1] == "waystone_a" else -4.0, 0.0, 0.0))
		_check(sign.text == row[2], "%s is the title again" % row[2])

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
