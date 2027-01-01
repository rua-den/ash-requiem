extends RefCounted
## What playtest_arena asks of a campaign map's route, one instance per arena, built by
## CampaignBook.new_route with (arena, campaign_stage). Veyr: maps/campaign_map_route.gd. The Garden's
## route extends this too and keeps its own typed `run` and `layout`; the arena reads neither.

const LateBadge := preload("res://game/campaign/morthis/route/command_badge.gd")
var _late_badge: Control

## Late chapters reuse the III read-only command panel. These helpers do not
## consume input, advance a timer, choose a target, or write a save.
func _mount_late_badge(arena: Node3D) -> void:
	var overlay := CanvasLayer.new()
	overlay.name = "LateCompanionBadge"
	arena.add_child(overlay)
	_late_badge = LateBadge.new()
	overlay.add_child(_late_badge)
	_late_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_late_badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_late_badge.offset_left = 370
	_late_badge.offset_right = 680
	_late_badge.offset_top = -74
	_late_badge.offset_bottom = -12
	arena.player.died.connect(func() -> void: _end_late_badge())

func _show_late_badge(state: Dictionary, key_action: StringName = &"character_ability") -> void:
	if not is_instance_valid(_late_badge): return
	var keys: Array[String] = ["",""]
	if not key_action.is_empty(): keys = AshTutorialKeys.shown(key_action)
	for field: String in ["title", "reason"]:
		if state.has(field):
			state[field] = CharacterRegistry.companion_text(String(state[field]))
	_late_badge.call("set_command", state, keys[0] + keys[1])

func _late_context(title: String, detail: String, ready: bool = false, key_action: StringName = &"character_ability", seconds: float = 0.0, ratio: float = 0.0) -> void:
	_show_late_badge({"phase":"context","title":title,"reason":detail,"ready":ready,"seconds_left":seconds,"ratio":ratio},key_action)

## Retain completed encounter progress while continuing to show the real
## ordinary Still/Pull state. No invented cooldown or eligibility.
func _late_progress(title: String, state: Dictionary) -> void:
	var phase := String(state.get("phase",""))
	var detail := String(state.get("reason",""))
	var ready := phase in ["still","pull"] and detail.is_empty()
	if detail.is_empty():
		detail = String({"still":"Still ready","pull":"Pull ready","warn":"Still forming","spent":"Pull spent","recharge":"Recharging","hushed":"Unavailable","interrupted":"Interrupted"}.get(phase,"Wait"))
	_late_context(title,detail,ready,&"character_ability",float(state.get("seconds_left",0.0)),float(state.get("ratio",0.0)))

func _end_late_badge(objective: Label = null, receipt: String = "") -> void:
	if is_instance_valid(_late_badge): _late_badge.call("set_command",{},"")
	if is_instance_valid(objective): objective.text = receipt

## A semantic campaign boss identity for existing audio tracks. Lab never reads it.
func music_boss_id() -> String:
	return ""

var _interaction: AshCampaignInteract = AshCampaignInteract.new()

## HUD and Pause both reapply saved controls during arena setup. Sample the final
## binding before the first live tick so a fresh scene_changed press is accepted.
func arm_interaction() -> void:
	_interaction = AshCampaignInteract.new()

## A campaign arena runs no wave runner: this only replaces the Lab encounter.
func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	return AshEncounterDef.new()

## The whole world: called instead of the Lab floor, walls and backdrop.
func build_art() -> void:
	pass

## Puts Kane on the entry or checkpoint and returns that spot, the first fall-recovery point.
func place_player(motor: CharacterBody3D) -> Vector3:
	return motor.global_position

## Extra collision layers that fence in the player only.
func fence_mask() -> int:
	return 0

## The arena is ready: player, HUD and logger exist.
func start() -> void:
	pass

## Every physics tick of a live run.
func advance(_delta: float) -> void:
	pass

## {"accepted", "soul_awarded"}: an unaccepted body stays on the roster.
func note_death(_enemy: Node) -> Dictionary:
	return {"accepted": false, "soul_awarded": false}

## An enemy dropped out of the world; it is moved back, never killed.
func recover_fall(_enemy: Node3D) -> void:
	pass

## True once the chapter is won; the route then asks the arena to finish.
func cleared() -> bool:
	return false

## Kills of this map's run, for Results.
func unique_kills() -> int:
	return 0

## Where a retry starts, for Results.
func local_checkpoint() -> String:
	return ""

## Adds what earlier maps of this chapter counted to the Results summary.
func include_earlier_maps(_summary: Dictionary) -> void:
	pass

## True once Kane is leaving through a map exit (the logger's "map_cleared").
func crossing() -> bool:
	return false

func on_perfect_guard() -> void:
	pass
