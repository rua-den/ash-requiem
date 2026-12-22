extends RefCounted
## Owns only one stage's exit/boss state. No Campaign progress goes to the Lab profile.
## The two play spaces keep the production collision, controls, roster and combat director.
const CausewayFork := preload("res://game/campaign/maps/causeway_fork.gd")
const MAP_ONE_ENCOUNTER := preload("res://game/campaign/maps/map_one_encounter.tres")
const MAP_ONE_CLEAR_KILLS := 3
const MapOneArt := preload("res://game/campaign/maps/map_one_art.gd")
const MapTwoArt := preload("res://game/campaign/maps/map_two_art.gd")
const MapTwoBoss := preload("res://game/campaign/maps/map_two_boss.gd")
const MAP_TWO_SCENE := "res://game/campaign/maps/map_two.tscn"
const MAP_TWO_ENCOUNTER := preload("res://game/campaign/maps/map_two_encounter.tres")
const BOSS_SCENE := preload("res://game/campaign/maps/map_two_boss.tscn")
const BOSS_KIND := &"varkhan"
const CROSSING_TIME := 1.25

var _arena: Node3D
var _stage: int
var _crossing := false
var _fork: CausewayFork
var _boss: Node
var _boss_defeated := false

func _init(arena: Node3D, stage: int) -> void:
	_arena = arena
	_stage = stage
	if stage == 1:
		VeyrChapter.reset_opening()

func build_art() -> void:
	var art := Node3D.new()
	art.name = "CampaignMapOne" if _stage == 1 else "CampaignMapTwo"
	_arena.add_child(art)
	if _stage == 1:
		MapOneArt.build(art)
		_fork = CausewayFork.new(_arena, MAP_ONE_CLEAR_KILLS)
		_fork.name = "CausewayFork"
		art.add_child(_fork)
	else:
		MapTwoArt.build(art)

func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	return MAP_ONE_ENCOUNTER if _stage == 1 else MAP_TWO_ENCOUNTER

## The fork places Map I's ordinary patrol. Map II's boss is a separate PackedScene
## spawned only after the adds; it never falls back to a pooled ordinary elite.
func spawn_special(kind: StringName) -> bool:
	if _stage == 1 and kind == &"grunt":
		_arena.call("spawn_enemy", kind, _fork.next_guard_position())
		return true
	if _stage != 2 or kind != BOSS_KIND:
		return false
	_boss = _arena.call("_spawn_grunt", BOSS_SCENE, Vector3(0.0, 0.0, -8.75)) as Node
	if _boss == null:
		push_error("Campaign: the Varkhan scene could not be spawned.")
		return true
	_boss.set_meta(&"campaign_boss", true)
	if not _boss.is_in_group(&"campaign_boss"):
		_boss.add_to_group(&"campaign_boss")
	MapTwoBoss.configure(_boss)
	return true

func note_death(enemy: Node) -> void:
	if _fork != null:
		_fork.sentry_down()
	if _boss != null and enemy == _boss:
		_boss_defeated = true

## A fallen opponent is still alive. Move it back in-bounds without refreshing HP,
## creating souls or incrementing kill count. A ring-out cannot award the boss clear.
func recover_fall(enemy: Node3D) -> void:
	enemy.global_position = Vector3(0.0, 0.08, -7.0)
	enemy.reset_physics_interpolation()

## True only on the final clear, so Map I never settles a score or presents Results.
func cleared() -> bool:
	if _stage == 2:
		return _boss_defeated and int(_arena.get("kills")) >= 4
	if _crossing or int(_arena.get("kills")) < MAP_ONE_CLEAR_KILLS:
		return false
	_crossing = true
	var stats: AshRunStats = _arena.get("stats") as AshRunStats
	var meter: StyleMeter = _arena.get("style_meter") as StyleMeter
	stats.observe_style(meter.snapshot())
	VeyrChapter.record_opening(stats.summary(float(_arena.get("elapsed")), "VICTORY"))
	_arena.set("finished", true)
	var hud := _arena.get("hud") as Node
	if hud != null and hud.has_method("flash"):
		hud.call("flash", "PASSAGE OPEN  /  ENTERING THE BELLFOUNDRY", CROSSING_TIME)
	# Arena-owned tween: quitting while the exit banner is visible cancels the handoff.
	var crossing := _arena.create_tween()
	crossing.tween_interval(CROSSING_TIME)
	crossing.tween_callback(_enter_next_stage)
	return false

func _enter_next_stage() -> void:
	if not is_instance_valid(_arena) or not _arena.is_inside_tree():
		return
	var tree := _arena.get_tree()
	if tree.current_scene == _arena:
		tree.change_scene_to_file(MAP_TWO_SCENE)
