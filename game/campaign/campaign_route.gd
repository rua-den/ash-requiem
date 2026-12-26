extends RefCounted
## What playtest_arena asks of a campaign map's route, one instance per arena, built by
## CampaignBook.new_route with (arena, campaign_stage). Veyr: maps/campaign_map_route.gd. The Garden's
## route extends this too and keeps its own typed `run` and `layout`; the arena reads neither.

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
