extends "res://game/campaign/campaign_route.gd"
## The Garden's two maps (campaign_stage 3 and 4): terrain, bars, chests, the winch, checkpoints, the story
## arrow and the way from the ash road to Kagari. The fights are garden_field.gd's. GardenChapter holds the
## run across scene changes; only that run is saved.

const Run := preload("res://game/campaign/garden/logic/run.gd")
const Layout := preload("res://game/campaign/garden/terrain/layout.gd")
const Field := preload("res://game/campaign/garden/route/garden_field.gd")
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const Passage := preload("res://game/campaign/veyr/passage.gd")
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
const Art := preload("res://game/campaign/garden/art/garden_art.gd")
const NAMES := {
	"winch": "Turn the winch  /  open the middle way", "map_exit": "Climb to the terraces",
	"T05": "Ledge reliquary", "T06": "Channel reliquary",
}
## What the words over a thing become once the top line offers its action, so no sentence shows twice.
const SHORT_NAMES := {"winch": "Winch", "map_exit": "Stairs", "T05": "Reliquary", "T06": "Reliquary"}
## The lasting bars of map 4: marker -> drawn height. Widths are the layout's.
const BAR_MARKS := {"winch_gate": 1.8, "winch_gate_fork": 1.8, "U_exit": 1.8, "D_exit": 1.8}
## Each branch's exit is barred while the other branch is done and this one is not.
const BRANCH_EXITS := {"U_exit": ["U3", "D3"], "D_exit": ["D3", "U3"]}
const REACH_M := 2.45
## Kane this close to the hanging arrow speaks of it.
const ARROW_NOTE_M := 9.0
## Over Kane's head: lower, Kane stood in front of the winch's words.
const LABEL_HEIGHT_M := 2.6
## Above the HUD, pause menu and Results; below the loading screen.
const REBIRTH_LAYER := 90
const OBJECTIVES := {
	"07a": "A spear on the road   /   step aside, then cut",
	"07b": "Step aside while the others press",
	"07c": "The walking fuse   /   get out of the circle, or launch it",
	"07d": "Watch your flank and the fuse",
	"N1": "Use the low wall against the bolts",
	"07e": "The chain sweeps low   /   step IN, or jump",
	"07f": "Read the sweep inside the crowd",
	"07g": "The garden gate   /   everything at once",
	"08a": "Watch the still rim   /   what reaches it hangs",
	"08b": "Fight from outside the lines of fire",
	"U1": "West colonnade   /   close on the caster between sweeps",
	"U2": "West colonnade   /   a spear and a still rim",
	"U3": "West colonnade   /   watch your back",
	"D1": "East channel   /   mind the low chain",
	"D2": "East channel   /   the fuse and the still rim",
	"D3": "East channel   /   the chain ahead, the blade behind",
	"08c": "The pool court",
	"08d": "The fountain steps",
	"09": "Kagari",
}

static var _earlier: Dictionary = {}

var run: Run
var layout: Layout = Layout.new()
var field: Field

var _arena: Node3D
var _stage: int
var _bars: Dictionary[String, StaticBody3D] = {}
var _labels: Dictionary[String, Label3D] = {}
var _lids: Dictionary[String, Node3D] = {}
var _hint: Label
var _pending: Array[Node] = []
var _retry_left := 0.0
var _crossing := false
## Ticks until the finished chapter leaves the map; negative while it is not finished.
var _end_left := -1.0
var _checkpoint := ""
var _last_group := ""
var _last_attempt := 0
var _story: AshGardenArrow
## Spoken story lines (text only; they read the run and change nothing).
var subtitles: AshCampaignSubtitles
var _arrow_noted := false
var _water_noted := false
var _input_revision := -1
var _key := KEY_G
var _pad := JOY_BUTTON_DPAD_DOWN
var _prompt := ""
var _pressed := false

func _init(arena: Node3D, stage: int) -> void:
	_arena = arena
	_stage = stage
	run = GardenChapter.for_map(stage)

# ---- what the arena asks -----------------------------------------------------

func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	var encounter := AshEncounterDef.new()
	encounter.id = GardenChapter.ID if _stage == Run.FIRST_MAP else &"garden_02"
	return encounter

func build_art() -> void:
	layout.name = "GardenMapThree" if _stage == Run.FIRST_MAP else "GardenMapFour"
	_arena.add_child(layout)
	layout.build(_stage)
	Art.dress(layout, _stage)  # its own sky, moon and anti-aliasing; dress again after any rebuild
	for id: String in BAR_MARKS:
		if layout.points.has(id):
			_bars[id] = Bars.make(layout, id, layout.point(id), Layout.GATE_WIDTHS[id], BAR_MARKS[id])
	for id: String in NAMES:
		if layout.points.has(id):
			_labels[id] = Passage.label_at(layout, NAMES[id], layout.point(id) + Vector3.UP * LABEL_HEIGHT_M)
			_labels[id].hide()
			if Run.DATA.chests.has(id):
				_build_chest(id)

func place_player(motor: CharacterBody3D) -> Vector3:
	var id := run.retry_checkpoint()
	if GardenChapter.arrival != "":
		id = GardenChapter.arrival
		GardenChapter.arrival = ""
	if not layout.points.has(id):
		id = "map_entry"
	motor.global_position = layout.point(id) + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.reset_physics_interpolation()
	return motor.global_position

func fence_mask() -> int:
	return Layout.PLAYER_FENCE_LAYER

func start() -> void:
	_refresh_inputs()
	for bars: StaticBody3D in _bars.values():
		_arena.camera_rig.occlusion_excludes.append(bars.get_rid())
	field = Field.new(_arena, layout, run)
	field.boss_down.connect(_on_boss_down)
	_build_hint()
	subtitles = AshCampaignSubtitles.new()
	_arena.add_child(subtitles)
	subtitles.avoid(_arena.player.motor)
	_checkpoint = run.local_checkpoint()
	_build_story()
	_refresh()
	if run.chapter_complete:
		_end_left = 1.0
		return
	var fresh: bool = _checkpoint.ends_with("_ENTRY")
	var title := "THE GARDEN  /  THE ASH ROAD" if _stage == Run.FIRST_MAP else "THE GARDEN  /  THE TERRACES"
	_arena.hud.flash(title if fresh else _checkpoint_line(), 2.5)

func advance(delta: float) -> void:
	if _crossing:
		return
	if _input_revision != InputSettings.revision:
		_refresh_inputs()
	var pressed := _interact_pressed()
	if not field.error.is_empty():
		_hint.text = field.error
		return
	if _end_left >= 0.0:
		if _end_left > 0.0:
			_end_left -= AshGardenClock.ticks(delta)
			if _end_left <= 0.0:
				_finish_chapter()
		return
	var foot: Vector3 = _arena.player.motor.global_position
	field.tick(foot, delta)
	_observe_group()
	_tell_story()
	_note_arrow(foot)
	var nearest := _nearby(foot)
	for id: String in _labels:
		_labels[id].text = SHORT_NAMES[id] if id == nearest and run.active_group.is_empty() and _pending.is_empty() else NAMES[id]
	if not _pending.is_empty():
		_hint.text = "SAVE FAILED   /   trying again   (%s to retry now)" % _prompt
		_retry_left -= AshGardenClock.ticks(delta)
		if pressed or _retry_left <= 0.0:
			_retry_deaths()
		return
	if not nearest.is_empty() and run.active_group.is_empty():
		_hint.text = _prompt + "    ·    " + NAMES[nearest]
		if pressed:
			interact(nearest)
	else:
		_hint.text = _objective()

func note_death(enemy: Node) -> Dictionary:
	var result := field.note_death(enemy)
	if result.error != OK:
		enemy.set_physics_process(false)  # hold the body: it stays on the roster until the run takes it
		if not _pending.has(enemy):
			_pending.append(enemy)
			_retry_left = Field.TUNING.save_retry_ticks
	elif result.accepted:
		_pending.erase(enemy)
		if result.group_cleared:
			# Observe here: a same-tick next entry would hide this from advance().
			_observe_group()
			_refresh()
		if result.boss_subdued:
			_end_left = Field.TUNING.end_delay_ticks
			_hint.text = ""
	return result

func recover_fall(enemy: Node3D) -> void:
	var at: Vector3 = enemy.get_meta(&"garden_spawn", layout.point("map_entry"))
	enemy.set_meta(&"veyr_ground", at.y)
	enemy.global_position = at
	enemy.reset_physics_interpolation()

func cleared() -> bool:
	return _stage != Run.FIRST_MAP and run.chapter_complete

func unique_kills() -> int:
	var total := 0
	for id: String in run.cleared_groups:
		if not Run.DATA.is_boss(id):  # Kagari is subdued, never a kill
			total += run.actors(id).size()
	return total

func local_checkpoint() -> String:
	return run.local_checkpoint()

## A failed Map IV attempt is not banked: Retry counts only Map IV again, on top of the road already walked.
func include_earlier_maps(summary: Dictionary) -> void:
	if _stage == Run.FIRST_MAP or _earlier.get("run_id", "") != run.run_id:
		return
	var road: Dictionary = _earlier["summary"]
	for key: String in ["kills", "hits_taken", "issen_true", "issen_deflect", "issen_chain"]:
		summary[key] = int(summary.get(key, 0)) + int(road.get(key, 0))
	for key: String in ["damage_taken", "time"]:
		summary[key] = float(summary.get(key, 0.0)) + float(road.get(key, 0.0))
	summary["max_combo"] = maxi(int(summary.get("max_combo", 0)), int(road.get("max_combo", 0)))
	var ranks := StyleConfig.new().rank_names
	if ranks.find(String(road.get("rank", "D"))) > ranks.find(String(summary.get("rank", "D"))):
		summary["rank"] = road["rank"]

func crossing() -> bool:
	return _crossing

## Kagari yields: the run takes it as her group's end, but nothing counts, drops or shows a kill.
func _on_boss_down(body: Node) -> void:
	if not note_death(body).accepted:
		return
	_arena.selector.note_target_defeated(int(body.get("stable_id")))
	_arena.grunts.erase(body)
	_arena._refresh_candidates()

# ---- interactions ------------------------------------------------------------

## The winch, the two chests and the way up. False when it is not offered, out of reach or the write failed.
func interact(id: String) -> bool:
	var motor: Node3D = _arena.player.motor
	if _crossing or not run.active_group.is_empty() or not _labels.has(id) or not _offered(id) \
			or motor.global_position.distance_to(layout.point(id)) > REACH_M:
		_log_interaction(id, "refused")
		return false
	var changed := false
	match id:
		"winch":
			changed = run.open_gate("winch")
			if changed:
				_arena.hud.flash("THE MIDDLE WAY IS OPEN", 2.0)
		"map_exit":
			if run.change_map(Run.EncounterData.MAPS[1]):
				_log_interaction(id, "ok")
				_cross()
				return true
		_:
			if not run.can_open_chest(id):
				_arena.hud.flash("LOCKED  /  " + NAMES[id], 1.5)
				_log_interaction(id, "refused")
				return false
			var reward := run.open_chest(id)
			changed = run.opened_chests.has(id)
			if changed:
				_arena.hud.flash(("ALREADY CLAIMED" if reward.is_empty() else "CLAIMED") + "  /  " + NAMES[id], 1.5)
	_log_interaction(id, "ok" if changed else ("save_failed" if run.save_error != OK else "refused"))
	if changed:
		_refresh()
	elif run.save_error != OK:
		_arena.hud.flash("SAVE FAILED  /  TRY AGAIN", 2.0)
	return changed

func _offered(id: String) -> bool:
	match id:
		"winch":
			return not run.gate_open("winch") and run.cleared_groups.has("08c")
		"map_exit":
			return _stage == Run.FIRST_MAP and run.cleared_groups.has(Run.DATA.map_entry[Run.EncounterData.MAPS[1]])
		_:
			return not run.opened_chests.has(id)

func _nearby(foot: Vector3) -> String:
	var nearest := ""
	var best := REACH_M * REACH_M
	for id: String in _labels:
		var distance := foot.distance_squared_to(layout.point(id))
		_labels[id].visible = distance < 64.0 and _offered(id)
		if _labels[id].visible and distance <= best:
			best = distance
			nearest = id
	return nearest

func _log_interaction(id: String, outcome: String) -> void:
	if _arena.logger != null:
		_arena.logger.log_interaction(id, outcome, _arena.player.motor.global_position)

# Campaign-only interaction. Preserve existing Lab bindings, including legacy
# custom controls. Pick a free input and display its actual name after rebinding.
func _refresh_inputs() -> void:
	_input_revision = InputSettings.revision
	for key: int in [KEY_G, KEY_E, KEY_F, KEY_Y, KEY_U, KEY_O, KEY_P, KEY_BRACKETRIGHT]:
		if InputSettings.key_conflict("", key).is_empty():
			_key = key as Key
			break
	_pad = JOY_BUTTON_INVALID
	_prompt = OS.get_keycode_string(_key)
	for button: int in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_MISC1]:
		var id := "b%d" % button
		if InputSettings.pad_conflict("", id).is_empty():
			_pad = button as JoyButton
			_prompt += " / " + InputSettings.pad_text(id)
			break

func _interact_pressed() -> bool:
	var down := Input.is_physical_key_pressed(_key)
	if _pad != JOY_BUTTON_INVALID:
		for device in Input.get_connected_joypads():
			down = down or Input.is_joy_button_pressed(device, _pad)
	var pressed := down and not _pressed
	_pressed = down
	return pressed

# ---- state on screen ---------------------------------------------------------

func _refresh() -> void:
	for id: String in _bars:
		var shut := false
		if BRANCH_EXITS.has(id):
			shut = run.cleared_groups.has(BRANCH_EXITS[id][1]) and not run.cleared_groups.has(BRANCH_EXITS[id][0])
		else:
			shut = not run.gate_open("winch")
		_bars[id].call(&"set_closed", shut)
	for id: String in _lids:
		_lids[id].rotation.x = -1.9 if run.opened_chests.has(id) else 0.0
	var checkpoint := run.local_checkpoint()
	if checkpoint != _checkpoint:
		_checkpoint = checkpoint
		_arena.hud.flash(_checkpoint_line(), 1.5)
		if _arena.logger != null:
			_arena.logger.log_checkpoint(_checkpoint)

func _checkpoint_line() -> String:
	return "CHECKPOINT  /  " + Run.DATA.checkpoint_name(_checkpoint).to_upper()

## Attempt numbers tell a re-entry of the same group apart from a group that never ended.
func _observe_group() -> void:
	var group := run.active_group
	if group == _last_group and (group.is_empty() or run.active_attempt == _last_attempt):
		return
	_pending.clear()  # a failed death belongs to its attempt; its body has gone home
	var logger: PlaytestLogger = _arena.logger
	if logger != null and not _last_group.is_empty():
		logger.log_group("group_clear" if run.cleared_groups.has(_last_group) else "group_retreat", _last_group, false)
	_last_group = group
	_last_attempt = run.active_attempt
	if group == "08d" and not _water_noted:
		_water_noted = true
		subtitles.say("KANE", "Even the water is afraid to fall.")
	if logger != null and not group.is_empty():
		logger.log_group("group_start", group, false)

func _objective() -> String:
	var clear := run.cleared_groups
	if not run.active_group.is_empty():
		return OBJECTIVES.get(run.active_group, "Clear the watch")
	if _stage == Run.FIRST_MAP:
		if not clear.has("07g"):
			return "Follow the ash road north" if not clear.has("07d") or clear.has("N1") \
				else "Follow the road north   /   the east ledge is optional"
		return "The terraces lie past the garden gate"
	if not clear.has("08b"):
		return "Cross the lower court"
	if not clear.has("08c"):
		if clear.has("U3") or clear.has("D3"):
			return "Cross the pool court"
		return "Choose a way up: the west colonnade or the east channel"
	if not clear.has("08d"):
		return "Climb toward the fountain" if run.gate_open("winch") else "The winch opens the middle way   /   the fountain is north"
	return "The fountain is ahead"

func _build_hint() -> void:
	var overlay := CanvasLayer.new()
	overlay.name = "ChapterObjective"
	_arena.add_child(overlay)
	_hint = Label.new()
	overlay.add_child(_hint)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 17)
	_hint.add_theme_color_override("font_color", Color("#ffe5b5"))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_top = 27
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH

func _build_chest(id: String) -> void:
	var chest := Node3D.new()
	chest.name = "Chest_" + id
	chest.position = layout.point(id)
	layout.add_child(chest)
	_chest_box(chest, Vector3(0.9, 0.45, 0.55), Vector3(0.0, 0.23, 0.0), Color("#5a3626"))
	var lid := Node3D.new()
	lid.position = Vector3(0.0, 0.46, -0.28)
	chest.add_child(lid)
	_chest_box(lid, Vector3(0.96, 0.16, 0.6), Vector3(0.0, 0.08, 0.28), Color("#da9456"))
	_lids[id] = lid

func _chest_box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	parent.add_child(part)

# ---- the arrow that waits ----------------------------------------------------

## Map III: an arrow hangs beside the road before 07e, and after 07f it flies on into the empty cart. It is given
## no player, so it can never hit anyone.
func _build_story() -> void:
	if not layout.points.has("arrow_hang"):
		return
	if run.cleared_groups.has("07f"):
		_stick_arrow()
		return
	var from: Vector3 = layout.point("arrow_hang") + Vector3.UP * ARROW.height_m
	var to: Vector3 = layout.point("arrow_cart") + Vector3.UP * ARROW.height_m
	var flight := ARROW.duplicate() as AshGardenArrowDef
	flight.range_m = from.distance_to(to) - 0.4
	_story = AshGardenArrow.spawn(_arena, flight, from, to - from, null)
	_story.hold()
	(_story.get_node("Lane") as Node3D).hide()  # a red lane means harm; this one only hangs
	_story.resolved.connect(_on_story_done, CONNECT_ONE_SHOT)
	field.kept.append(_story)

func _tell_story() -> void:
	if is_instance_valid(_story) and _story.is_held() and _story.hold_left == INF and run.cleared_groups.has("07f"):
		_story.release_after()

## Said once, standing by the arrow that hangs.
func _note_arrow(foot: Vector3) -> void:
	if not _arrow_noted and is_instance_valid(_story) and _story.is_held() \
			and foot.distance_to(layout.point("arrow_hang")) < ARROW_NOTE_M:
		_arrow_noted = true
		subtitles.say("KANE", "It never landed. Someone would not let it.")

func _on_story_done(_outcome: String) -> void:
	_stick_arrow()

func _stick_arrow() -> void:
	if layout.has_node("StoryArrow"):
		return
	var model := AshArrowVisual.model_node()
	model.name = "StoryArrow"
	model.scale = Vector3(3.5, 3.5, 1.5)
	model.position = layout.point("arrow_cart") + Vector3(0.0, ARROW.height_m - 0.12, -0.45)
	model.rotation.x = -0.18
	layout.add_child(model)

# ---- leaving -----------------------------------------------------------------

func _cross() -> void:
	_crossing = true
	field.clear()
	_earlier = {"run_id": run.run_id, "summary": _arena.stats.summary(_arena.elapsed, "VICTORY")}
	GardenChapter.arrival = "map_entry"
	_arena.get_tree().change_scene_to_file.call_deferred(GardenChapter.destination())

## Kagari is down and the run holds it: the rebirth scene plays over the stopped arena, then Results shows this
## run. Leaving from the scene loses nothing: a Campaign run banks no record, Cinders or Mastery.
func _finish_chapter() -> void:
	_hint.hide()
	if not run.rebirth_pending or GardenChapter.rebirth_scene.is_empty():
		_arena._on_encounter_completed()
		return
	var layer := CanvasLayer.new()
	layer.name = "Rebirth"
	layer.layer = REBIRTH_LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var scene: Node = (load(GardenChapter.rebirth_scene) as PackedScene).instantiate()
	var tree := _arena.get_tree()
	Engine.time_scale = 1.0
	tree.paused = true
	_arena.add_child(layer)
	layer.add_child(scene)
	scene.connect(&"finished", func() -> void:
		layer.queue_free()
		tree.paused = false
		_arena._on_encounter_completed())

func _retry_deaths() -> void:
	_retry_left = Field.TUNING.save_retry_ticks
	for body: Node in _pending.duplicate():
		if not is_instance_valid(body) or not _arena.grunts.has(body):
			_pending.erase(body)
			continue
		body.set_physics_process(true)
		if body == field.boss:
			_on_boss_down(body)
		else:
			_arena._on_grunt_died(body)
