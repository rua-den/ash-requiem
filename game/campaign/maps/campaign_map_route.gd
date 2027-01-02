extends "res://game/campaign/campaign_route.gd"
## One campaign map. The chapter holds only the serializable run across scene changes.
const Fork := preload("res://game/campaign/maps/causeway_fork.gd")
const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const Passage := preload("res://game/campaign/veyr/passage.gd")
const Field := preload("res://game/campaign/veyr/encounter_field.gd")
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const NAMES := {
	"bridge_winch": "Lower the bridge", "bridge_winch_forward": "Lower the bridge",
	"court_winch": "Raise the hammer lift", "shortcut_winch": "Open the shortcut",
	"wheel": "Latch the wheel", "machine_stop": "Stop the forge", "vault_winch": "Open the vault",
	"red_door": "Open the red door", "map_exit": "Enter the Bellfoundry",
	"map_return": "Return to the Causeway", "T01": "Vesper shard", "T02": "Cracked bell",
	"T03": "Vault Soul", "T04": "Memory  /  Requires Kagari",
}
## What the words over a thing become once the top line offers its action, so no sentence shows twice.
const SHORT_NAMES := {
	"bridge_winch": "Winch", "bridge_winch_forward": "Winch", "court_winch": "Winch", "shortcut_winch": "Winch",
	"wheel": "Wheel", "machine_stop": "Lever", "vault_winch": "Winch", "red_door": "Red door",
	"map_exit": "North arch", "map_return": "Return arch", "T01": "Shard", "T02": "Bell", "T03": "Soul",
	"T04": "Memory",
}
## Where each watch without its own objective line stands.
const GROUP_NAMES: Dictionary[String, String] = {
	"01a": "Ash Field", "01b": "Ash Field", "02a": "Causeway", "02b": "Causeway Gate",
	"A2": "Aqueduct", "A3": "Aqueduct", "A4": "Aqueduct",
	"B2": "North Weir", "B3": "North Weir", "B4": "North Weir",
	"04a": "Northern Court", "04b": "Northern Court",
	"05c": "Cooled Forge", "05d": "Vault Stair", "05e": "Red Door", "K": "Vault",
}
## Over Kane's head: lower, Kane stood in front of a winch's words.
const LABEL_HEIGHT_M := 2.6
const REACH_M := 2.45
var run: Run
var layout := Layout.new()
var passages := Passage.new()
var field: Field
var _fork: Fork
var _arena: Node3D
var _stage: int
var _crossing := false
var _outro_left := -1.0
var _subdual: Node3D
var _labels: Dictionary[String, Label3D] = {}
var _pending: Array[Node] = []
var _hint: Label
var _last_group := ""
var _last_attempt := 0
var _last_reverse := false
var _checkpoint := ""
var _blocked := false
## Spoken story lines (text only; they read the run and change nothing).
var subtitles: AshCampaignSubtitles
var _gate_asked := false

func _init(arena: Node3D, stage: int) -> void:
	_arena = arena
	_stage = stage
	run = VeyrChapter.for_map(stage)

func build_art() -> void:
	layout.name = "CampaignMapOne" if _stage == 1 else "CampaignMapTwo"
	_arena.add_child(layout)
	AshEnvQuality.apply_aa(_arena.get_viewport())
	layout.build(_stage)
	layout.add_child(passages)
	passages.build(layout, _stage)
	if _stage == 1:
		_fork = Fork.new()
		_fork.name = "CausewayFork"
		layout.add_child(_fork)
		_fork.build(_arena, layout)
	for id: String in NAMES:
		if layout.points.has(id):
			_labels[id] = Passage.label_at(layout, NAMES[id], layout.point(id) + Vector3.UP * LABEL_HEIGHT_M)

func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	var encounter := AshEncounterDef.new()
	encounter.id = VeyrChapter.ID if _stage == 1 else &"veyr_02"
	return encounter

func place_player(motor: CharacterBody3D) -> Vector3:
	var id := run.retry_checkpoint()
	if _stage == 2 and id == "CP1":
		id = "map_entry"
	if VeyrChapter.arrival != "":
		id = VeyrChapter.arrival
		VeyrChapter.arrival = ""
	if not layout.points.has(id):
		id = "CP0" if _stage == 1 else "map_entry"
	motor.global_position = layout.point(id) + Vector3.UP * 0.91
	motor.reset_physics_interpolation()
	return motor.global_position

func start() -> void:
	if _stage == 1:
		# The grille is mostly air, but its tall gameplay blocker is a solid box.
		# Only the camera query ignores it; Kane, foes and projectiles still hit it.
		var grille: StaticBody3D = passages.get_node("bridge_gate")
		_arena.camera_rig.occlusion_excludes.append(grille.get_rid())
	field = Field.new(_arena, layout, run)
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
	subtitles = AshCampaignSubtitles.new()
	_arena.add_child(subtitles)
	subtitles.avoid(_arena.player.motor)
	_checkpoint = run.checkpoint
	if _stage == 1 and run.cleared_groups.is_empty():
		subtitles.say("COMMAND", "Hold your position. Do not retreat.", 2.4)
		subtitles.say("KANE", "We held. No one came for the wounded.", 2.5)
		subtitles.say("KANE", "K-ANE-0731. Only the letters are worth keeping.", 2.8)
		subtitles.say("KANE", "I only want the war to stop.", 2.2)
		subtitles.say("TUR", "Eight seals to reach the throne. From there, call them home.", 3.1)
	_refresh()
	if run.chapter_complete:
		_begin_outro()
	elif _stage == 2:
		_arena.hud.flash("BELLFOUNDRY  /  DODGE THE RUSH AND SWEEP", 3.0)
	else:
		_arena.hud.flash("VEYR  /  FOLLOW THE ASHEN FOOTPRINTS" if _checkpoint == "CP0" else "VEYR  /  " + _checkpoint_name(), 2.0)

func _checkpoint_name() -> String:
	return Run.CHECKPOINT_NAMES.get(_checkpoint, "").to_upper()

func _refresh() -> void:
	if _stage == 1:
		for id in ["court_a", "court_b"]:
			passages.update_gate(id, run.court_open())
		for id in ["shortcut_gate", "shortcut_gate_court"]:
			passages.update_gate(id, run.court_shortcut_open)
		passages.update_gate("bridge_gate", run.bridge_open)
	else:
		passages.update_gate("red_door", run.red_door_open)
		passages.update_gate("vault_gate", run.vault_open)
	if run.checkpoint != _checkpoint:
		_checkpoint = run.checkpoint
		_arena.hud.flash("CHECKPOINT  /  " + _checkpoint_name(), 1.5)
		if _arena.logger != null:
			_arena.logger.log_checkpoint(_checkpoint)

func advance(delta: float) -> void:
	if _crossing:
		return
	var pressed: bool = _interaction.pressed()
	if not field.error.is_empty():
		_hide_words()
		_hint.text = field.error
		return
	if not _pending.is_empty() or _blocked:
		_hide_words()
		_hint.text = "SAVE FAILED   /   %s to retry" % AshCampaignInteract.label()
		if pressed:
			_retry_write()
		return
	if _outro_left >= 0.0:
		if _subdual.finished or _subdual.covered():
			return
		_outro_left -= delta
		if pressed or _outro_left <= 0.0:
			_finish_outro()
		return
	var foot: Vector3 = _arena.player.motor.global_position
	field.tick(foot)
	_observe_group()
	var nearest := _nearby(foot)
	if not nearest.is_empty() and run.active_group.is_empty():
		_hint.text = AshCampaignInteract.label() + "    ·    " + _interaction_name(nearest)
		if pressed:
			interact(nearest)
	else:
		_hint.text = _objective()

## Attempt numbers tell a re-entry of the same group apart from a group that never ended.
func _observe_group() -> void:
	var group := run.active_group
	if group == _last_group and (group.is_empty() or run.active_attempt == _last_attempt):
		return
	var logger: PlaytestLogger = _arena.logger
	if logger != null and not _last_group.is_empty():
		var ended := "group_clear" if run.cleared_groups.has(_last_group) else "group_retreat"
		logger.log_group(ended, _last_group, _last_reverse)
	_last_group = group
	_last_attempt = run.active_attempt
	_last_reverse = not group.is_empty() and field.is_reverse()
	if group == "06":
		_ask_at_gate()
	if logger != null and not group.is_empty():
		logger.log_group("group_start", group, _last_reverse)
	if _fork != null and group.left(1) in ["A", "B"]:
		_fork.choice = Fork.AQUEDUCT if group.begins_with("A") else Fork.WEIR

func _ask_at_gate() -> void:
	if not _gate_asked:
		_gate_asked = true
		subtitles.say("VARKHAN", "That armour was ordered to hold. Why do you walk?")

func _interaction_name(id: String) -> String:
	if id != "T04" or not run._r05_ally_available:
		return NAMES[id]
	return "Open Memory" if run.wheel_latched else "Memory  /  Latch the wheel first"

func _nearby(foot: Vector3) -> String:
	var nearest := ""
	var best := INF
	var ready := false
	var approach := ""
	var best_approach := Passage.APPROACH_M_SQUARED
	for id: String in _labels:
		if not _show(id) or (id == "T04" and run.active_group == "A3"):
			continue
		var distance := foot.distance_squared_to(layout.point(id))
		if distance <= best_approach:
			best_approach = distance
			approach = id
		if distance > REACH_M * REACH_M:
			continue
		var usable: bool = not id.begins_with("T") or run.can_open_chest(id)
		if (usable and not ready) or (usable == ready and distance < best):
			best = distance
			nearest = id
			ready = usable
	var shown := nearest if not nearest.is_empty() else approach
	var note := _labels.get(shown) as Label3D
	if note != null:
		note.text = SHORT_NAMES[shown] if shown == nearest and run.active_group.is_empty() else _interaction_name(shown)
	Passage.show_only(_labels, note)
	var fork_visible := _fork != null and _fork.show_nearby(foot, note == null)
	# A usable red door already has its own label at the same anchor as the closed gate.
	passages.show_nearby(foot, note == null and not fork_visible)
	return nearest

func _hide_words() -> void:
	Passage.show_only(_labels)
	passages.hide_notes()
	if _fork != null:
		_fork.hide_labels()

func _show(id: String) -> bool:
	match id:
		"bridge_winch_forward": return not run.bridge_open and run.cleared_groups.has("B3")
		"bridge_winch": return not run.bridge_open and run.cleared_groups.has("04c")
		"court_winch": return not run.court_winch_operated and run.cleared_groups.has("04b")
		"shortcut_winch": return not run.court_shortcut_open and run.can_operate_court_shortcut()
		"wheel": return not run.wheel_latched and run.cleared_groups.has("A3")
		"machine_stop": return not run.machine_stopped and run.cleared_groups.has("05b")
		"vault_winch": return not run.vault_open and run.cleared_groups.has("05d")
		"red_door": return not run.red_door_open and run.cleared_groups.has("05e")
		"map_exit", "map_return": return run.cleared_groups.has("04c")
		_: return not run.opened_chests.has(id)

func interact(id: String) -> bool:
	if _crossing or not run.active_group.is_empty() or not _labels.has(id) or not _show(id):
		_log_interaction(id, "refused")
		return false
	var motor: Node3D = _arena.player.motor
	if motor.global_position.distance_to(layout.point(id)) > REACH_M:
		_log_interaction(id, "refused")
		return false
	var changed := false
	match id:
		"bridge_winch", "bridge_winch_forward": changed = run.open_bridge(id == "bridge_winch")
		"court_winch": changed = run.operate_court_winch()
		"shortcut_winch": changed = run.open_court_shortcut()
		"machine_stop": changed = run.stop_machine()
		"vault_winch": changed = run.open_vault()
		"wheel": changed = run.latch_wheel()
		"red_door":
			changed = run.open_red_door()
			if changed:
				_ask_at_gate()
		"map_exit", "map_return":
			if run.change_map(3 - _stage):
				_log_interaction(id, "ok")
				_cross()
				return true
		_:
			if not run.can_open_chest(id):
				_arena.hud.flash("LOCKED  /  " + _interaction_name(id), 1.5)
				_log_interaction(id, "refused")
				return false
			var reward := run.open_chest(id)
			changed = run.opened_chests.has(id)
			if changed:
				var message := "ALREADY CLAIMED" if reward.is_empty() else "CLAIMED"
				_arena.hud.flash(message + "  /  " + SHORT_NAMES[id], 1.5)
	_log_interaction(id, "ok" if changed else ("save_failed" if run.save_error != OK else "refused"))
	if changed:
		_labels[id].hide()
		_refresh()
	elif run.save_error != OK:
		_arena.hud.flash("SAVE FAILED  /  TRY AGAIN", 2.0)
	return changed

func _log_interaction(id: String, outcome: String) -> void:
	if _arena.logger != null:
		_arena.logger.log_interaction(id, outcome, _arena.player.motor.global_position)

func _objective() -> String:
	var clear := run.cleared_groups
	if run.active_group != "":
		if field.is_reverse():
			if run.active_group == "A4":
				return "Use the pillar to block the caster’s shot"
			if run.active_group == "B4":
				return "Sidestep the shield rush and strike from behind"
		match run.active_group:
			"A1", "05a": return "Take cover behind a pillar"
			"B1": return "Dodge the shield rush and strike from behind"
			"04c": return "Avoid the hammer and strike the exposed clasp"
			"05b": return "Stay clear of the glowing hammer lane"
			"06":
				var boss := field.boss as AshElite
				if is_instance_valid(boss) and boss.state == AshGrunt.State.RECOVERY and boss._kind == "sweep" and boss.receiver.health > 0.0:
					return "Varkhan   /   Sweep recovery"
				return "Varkhan   /   Sidestep the rush, back away from the sweep"
			_: return "Clear the watch   /   " + GROUP_NAMES.get(run.active_group, "Veyr")
	if _stage == 1:
		if not clear.has("02b"):
			return "Follow the footprints north and clear the gate"
		if not run.court_open():
			if clear.has("B3") and not run.bridge_open:
				return "Lower the bridge at the east winch or take the aqueduct"
			return "Clear the aqueduct (I) or the north weir (II)"
		if not clear.has("04b"):
			if not clear.has("04a") and _show("shortcut_winch"):
				return "Clear the court · Optional winch: shortcut back to fork"
			return "Enter the northern court and clear the guard"
		if not run.court_winch_operated:
			return "Operate the winch on the east side of the court"
		if not clear.has("04c"):
			return "Approach the hammer lift"
		if run.court_shortcut_open:
			return "Enter the Bellfoundry through the north arch"
		return "Open the shortcut or enter the Bellfoundry through the north arch"
	if clear.has("05e"):
		return "Confront Varkhan" if run.red_door_open else "Open the red door"
	if clear.has("05b") and not run.machine_stopped:
		return "Stop the forge at the eastern lever"
	if clear.has("05d"):
		return "Clear the red door watch   /   Vault optional"
	return "Cross the foundry   /   Watch the hammer"

func _cross() -> void:
	_crossing = true
	_hide_words()
	if _stage == 1:
		VeyrChapter.record_opening(_arena.stats.summary(_arena.elapsed, "VICTORY"))
	VeyrChapter.arrival = "map_entry" if _stage == 1 else "CP1"
	_arena.get_tree().change_scene_to_file.call_deferred(VeyrChapter.destination())

func recover_fall(enemy: Node3D) -> void:
	var at: Vector3 = enemy.get_meta(&"veyr_spawn", layout.point(run.active_group))
	enemy.set_meta(&"veyr_ground", at.y)
	enemy.global_position = at
	enemy.reset_physics_interpolation()

func local_checkpoint() -> String:
	return run.local_checkpoint()

func fence_mask() -> int:
	return Layout.PLAYER_FENCE_LAYER

func include_earlier_maps(summary: Dictionary) -> void:
	if _stage == 2:
		VeyrChapter.include_opening(summary)

func crossing() -> bool:
	return _crossing

func on_perfect_guard() -> void:
	if run.has_entitlement("Veyr.CrackedBell"):
		var audio := _arena.get_tree().root.get_node_or_null("AudioDirector")
		if audio != null:
			audio.call("play", "issen_ring", {"pitch": 1.4, "db": -8.0})

func unique_kills() -> int:
	var total := 0
	for id in run.cleared_groups:
		total += run.actors(id).size()
	return total

func note_death(enemy: Node) -> Dictionary:
	var result := field.note_death(enemy)
	if result.error != OK:
		enemy.set_physics_process(false)
		if not _pending.has(enemy):
			_pending.append(enemy)
	elif result.accepted:
		_pending.erase(enemy)
		if result.group_cleared:
			# Observe here: the boss outro and a same-tick next entry would hide this from advance().
			_observe_group()
			_refresh()
		if result.boss_subdued:
			var weapon := StringName(result.get("weapon_unlock", &""))
			if weapon != &"":
				_arena.note_weapon_unlock(weapon)
			_begin_outro()
	return result

func _retry_write() -> void:
	for body: Node in _pending.duplicate():
		body.set_physics_process(true)
		_arena._on_grunt_died(body)
	if _blocked:
		_finish_outro()

func _begin_outro() -> void:
	_hide_words()
	_subdual = preload("res://game/campaign/veyr/subdual.gd").new()
	_arena.add_child(_subdual)
	_subdual.play(_arena, layout, field.boss, AshCampaignInteract.label())
	_outro_left = _subdual.LENGTH
	subtitles.clear()
	subtitles.say("VARKHAN", "Seven more will ask what you want. Have an answer.", 4.0)
	_hint.text = "" # the scene carries its own captions

func _finish_outro() -> void:
	_blocked = not run.mark_outro_seen()
	if not _blocked:
		_hint.hide()
		subtitles.clear()
		_subdual.finish()
		_arena._on_encounter_completed()
	else:
		_subdual.captions.hide() # the save warning takes their place

func cleared() -> bool:
	return _stage == 2 and run.chapter_complete and run.outro_seen
