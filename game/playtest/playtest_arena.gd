extends Node3D

signal enemy_killed(stable_id: int)

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const GRUNT_SCENE := "res://game/enemy/grunt.tscn"
const DIRECTOR_SCRIPT := "res://game/enemy/grunt_director.gd"
const CAMERA_SCENE := "res://game/camera/combat_camera.tscn"
const HUD_SCENE := "res://game/ui/playtest_hud.tscn"
const PAUSE_SCRIPT := "res://game/ui/pause_menu.gd"
const RunSettlement := preload("res://game/playtest/arena_run_settlement.gd")
const StyleWiring := preload("res://game/playtest/arena_style_wiring.gd")
const Roster := preload("res://game/playtest/arena_roster.gd")
const Waves := preload("res://game/playtest/arena_waves.gd")
const CampaignRoute := preload("res://game/campaign/campaign_route.gd")
const ChapterStyle := preload("res://game/style/chapter/chapter_style.gd")
const LabRange := preload("res://game/playtest/arena_lab_range.gd")
const Corruption := preload("res://game/progression/corruption/corruption.gd")
const RematchArena := preload("res://game/campaign/rematch/rematch_arena.gd")

const FLOOR_SIZE := 24.0
const WALL_HEIGHT := 0.8
const ARENA_RADIUS := 11.0
const SPAWN_RADIUS := 9.5
const FIRST_STABLE_ID := 201
const WAVE_DELAY := 2.0
const MAX_ENEMIES := Waves.MAX_ENEMIES
const ELITE_SCENE := "res://game/enemy/elite.tscn"
const ELITE_EVERY := Waves.ELITE_EVERY
const GRUNT_POOL := 7
const ELITE_POOL := 1
const CASTER_SCENE := "res://game/enemy/caster/caster.tscn"
const CASTER_POOL := 2
const VARIETY_PATH := "res://game/playtest/endless_variety.tres"
## Campaign safe spot: the deck must carry this far out in every direction, so
## recovery never lands on a rail or at an edge. Heights are measured from the capsule's feet, which ride above a
## slope: on the steepest ramp (0.75) the downhill sample reads 0.84. A parapet top is 0.9 above flat deck.
## (On a steep ramp a rail beside the player reads 0.81-0.84 and passes as deck; an open edge still does not.)
const SAFE_MARGIN := 1.0
const SAFE_STEP_TOLERANCE := 0.86
## Anything below this height has left the arena for good (floor top is y = 0).
const KILL_Y := -3.0
const BOUNDARY_HEIGHT := 10.0
const BOUNDARY_THICKNESS := 1.0
const ProgressionReceipt := preload("res://game/playtest/progression_receipt.gd")
const ENCOUNTER_PATH := "res://game/playtest/encounter/combat_lab.tres"

## Each campaign stage inherits this arena, not its transient run state. Zero is the ordinary Lab,
## 1-2 are Veyr's maps, 3-4 the Garden's, 5 Morthis, 6 the Foundry, 7 Mirror Lake.
@export_range(0, 11) var campaign_stage := 0
var _campaign_route: CampaignRoute
var _chapter_style: ChapterStyle
## Campaign play only; null everywhere else.
var _corruption: Corruption
## Set in a boss rematch, which keeps no record of any kind.
var _rematch: RematchArena

var player: Node3D
var director: Node
var selector: AshTargetSelector
var _target_marker: AshTargetMarker
var camera_rig: Node3D
var hud: Node
var pause_menu: Node
var character_kit: Node
var logger: PlaytestLogger
var souls: AshSoulDirector
var grunts: Array = []
var wave := 0
var kills := 0
var elapsed := 0.0
var dead := false
var training := false
var ready_ok := false
var missing: Array[String] = []
var _wave_timer := 0.0
var _grunt_scene: PackedScene
var _elite_scene: PackedScene
var _rng := RandomNumberGenerator.new()
var _pool: AshEnemyPool
var style_meter := _make_style_meter()
## Combat Lab encounter (default non-training mode); null in training and endless mode.
var encounter: AshEncounterDef
var runner: AshEncounterRunner
var stats := AshRunStats.new()
## Observes the run for the skill tree economy (Cinders, Mastery); read-only, settled only for normal combat.
var mastery := MasteryTracker.new()
var _settlement := RunSettlement.new(stats, style_meter, mastery)
var _style_wiring := StyleWiring.new(style_meter, stats, mastery)
var _roster := Roster.new(_rng, FIRST_STABLE_ID, SPAWN_RADIUS)
var _waves := Waves.new(self)
var _lab_range: LabRange
var _r2_prototype := false
var results: AshResultsScreen
var finished := false
## Legacy diagnostic field. Normal Combat Lab entry starts without a modal intro.
var intro_card: AshIntroCard
var wave_one_coach: AshWaveOneCoach
## Guided tutorial (PlaytestSession.tutorial): it spawns and removes the practice targets, so no waves run.
var tutorial: AshTutorialDirector
## Overridable before add_child (tests): where the caster scene is looked up. Missing -> grunts stand in.
var caster_scene_path := CASTER_SCENE
var _caster_scene: PackedScene
## Newer kinds and the Endless line-ups: loaded only for Endless and ENTER LAB, null everywhere else.
var _variety: EndlessVariety
var _last_summary: Dictionary = {}
var _weapon_mastery: AshMasteryObserver
var _weapon_unlocks: Array[StringName] = []
var _last_safe := Vector3(0.0, 0.1, 0.0)
## Campaign: height of the last footing of any kind; a long drop is measured from here, not from the safe spot.
var _floor_y := 0.0
## Times the player (or an enemy) fell out of the arena and was recovered / removed.
var player_falls := 0
var enemy_falls := 0
var _hud_last_feed: Array = []
var _hud_last_style: Array = []

func _make_style_meter() -> StyleMeter:
	var base := StyleConfig.new()
	return StyleMeter.new(SkillRuntime.style_config(base), base)

func _ready() -> void:
	InputSettings.apply_saved()
	Engine.time_scale = 1.0
	# F6 on any authored map is also a valid standalone checkpoint.
	if campaign_stage > 0 and not PlaytestSession.is_campaign():
		PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
		PlaytestSession.endless = false
		PlaytestSession.tutorial = false
		CampaignBook.reset()
	_r2_prototype = AshR2TrainingSession.claim(self)
	var practice_range := PlaytestSession.is_lab() or _r2_prototype
	if PlaytestSession.is_campaign():
		campaign_stage = maxi(1, campaign_stage)
		if BossRematch.active():
			BossRematch.prepare()
			_rematch = RematchArena.new(self)
		_campaign_route = CampaignBook.new_route(self, campaign_stage)
		if _campaign_route == null:
			# Never dispatch an unknown map into Morthis or the scored Lab.
			get_tree().change_scene_to_file.call_deferred(PlaytestSession.MENU_SCENE)
			return
	training = PlaytestSession.is_training()
	if PlaytestSession.fixed_seed >= 0:
		_rng.seed = PlaytestSession.fixed_seed
	else:
		_rng.randomize()
	if not training and not PlaytestSession.endless and ResourceLoader.exists(ENCOUNTER_PATH):
		encounter = load(ENCOUNTER_PATH) as AshEncounterDef
		if _campaign_route != null:
			encounter = _campaign_route.encounter_from(encounter)
	_build_world()
	var warmup := AshVfxWarmup.new()
	add_child(warmup)
	AshLoadingScreen.cover_until_freed(self, warmup)
	var player_scene := _load_scene(PLAYER_SCENE)
	_grunt_scene = _load_scene(GRUNT_SCENE)
	if ResourceLoader.exists(ELITE_SCENE):
		_elite_scene = load(ELITE_SCENE) as PackedScene
	if ResourceLoader.exists(caster_scene_path):
		_caster_scene = load(caster_scene_path) as PackedScene
	if practice_range or (PlaytestSession.endless and not training and _campaign_route == null):
		_variety = load(VARIETY_PATH) as EndlessVariety
	var camera_scene := _load_scene(CAMERA_SCENE)
	if camera_scene != null:
		camera_rig = camera_scene.instantiate()
		add_child(camera_rig)
		for edge in ["BoundaryN", "BoundaryS", "BoundaryE", "BoundaryW"]:
			var wall := get_node_or_null(edge) as CollisionObject3D
			if wall != null and "occlusion_excludes" in camera_rig:
				camera_rig.occlusion_excludes.append(wall.get_rid())
	var hud_scene := _load_scene(HUD_SCENE)
	if hud_scene != null:
		hud = hud_scene.instantiate()
		add_child(hud)
	var pause_script := load(PAUSE_SCRIPT) as GDScript
	if pause_script != null:
		pause_menu = pause_script.new()
		add_child(pause_menu)
	if player_scene == null or _grunt_scene == null:
		push_warning("PlaytestArena: missing scene(s): %s" % ", ".join(missing))
		return
	if ResourceLoader.exists(DIRECTOR_SCRIPT):
		var director_script := load(DIRECTOR_SCRIPT) as GDScript
		director = director_script.new()
		add_child(director)
		# Ranged enemies hold fire off screen: the scored challenge and Endless.
		var gated := encounter != null or (_variety != null and not practice_range)
		if gated and _campaign_route == null and camera_rig != null:
			director.set("ranged_view", camera_rig.is_in_logical_viewport)
	selector = AshTargetSelector.new()
	add_child(selector)
	_pool = AshEnemyPool.new(self)
	_pool.prewarm(_grunt_scene, GRUNT_POOL)
	if _elite_scene != null:
		_pool.prewarm(_elite_scene, ELITE_POOL)
	if _caster_scene != null and (encounter != null or practice_range):
		_pool.prewarm(_caster_scene, CASTER_POOL)
	if _variety != null:
		for kind: StringName in _variety.scenes:
			_pool.prewarm(_variety.scenes[kind], 1 if practice_range else _variety.pool_size(kind))
		if not practice_range:
			for kind: StringName in _variety.endless_scenes:
				_pool.prewarm(_variety.endless_scenes[kind], _variety.pool_size(kind))
			if _caster_scene != null:
				_pool.prewarm(_caster_scene, _variety.pool_size(&"caster"))
	player = player_scene.instantiate()
	if _r2_prototype:
		player.skills.power_source = AshR2TrainingSession.clean_power
	add_child(player)
	if encounter != null and _campaign_route == null:
		# Built after the player so these kinds still tick after them, as a body built on spawn does (dodge timing).
		for kind: StringName in encounter.scenes:
			_pool.prewarm(encounter.scenes[kind], encounter.pool_size(kind))
	var motor := player.get_node_or_null("Motor") as Node3D
	if _campaign_route != null:
		_last_safe = _campaign_route.place_player(motor)
		_floor_y = _last_safe.y
		(motor as CharacterBody3D).collision_mask |= _campaign_route.fence_mask()
	if camera_rig != null and camera_rig.has_method("bind_anchors") and motor != null:
		camera_rig.follow_terrain = _campaign_route != null
		camera_rig.bind_anchors(motor, null, _last_safe.y - 0.91 if _campaign_route != null else 0.0)
	if player.has_method("configure_targeting"):
		player.configure_targeting(selector, camera_rig, grunts)
		_target_marker = AshTargetMarker.new()
		add_child(_target_marker)
		_target_marker.bind(selector, camera_rig, func(id: int) -> Node3D: return _find_grunt(id))
	if player.has_signal("damaged"):
		player.connect("damaged", _on_player_damaged)
	if player.has_signal("died"):
		player.connect("died", _on_player_died)
	if player.has_signal("dodge_denied"):
		player.connect("dodge_denied", func(_r: String) -> void:
			if hud != null and hud.has_method("dodge_denied"):
				hud.dodge_denied())
	if player.has_signal("ultimate_denied"):
		player.connect("ultimate_denied", func() -> void:
			if hud != null and hud.has_method("ultimate_denied"):
				hud.ultimate_denied())
	if player.has_signal("weapon_switched"):
		player.connect("weapon_switched", func(_slot: int, _def: Variant, cancel: bool) -> void:
			if hud != null and hud.has_method("weapon_switched"):
				hud.weapon_switched(cancel))
	if player.has_signal("weapon_switch_denied"):
		player.connect("weapon_switch_denied", func(reason: String) -> void:
			if hud != null and hud.has_method("weapon_denied"):
				hud.weapon_denied(reason))
	CharacterRegistry.refresh_companion()
	if PlaytestSession.is_campaign():
		if player.has_method("set_loadout"):
			player.set_loadout(AshStoryArsenal.loadout())
		var fighter := CharacterRegistry.campaign_fighter()
		character_kit = CharacterRegistry.apply_to(player, fighter, VeyrChapter.skin() if fighter == VeyrChapter.FIGHTER_ID else null)
	elif _r2_prototype:
		player.set_loadout(AshR2TrainingSession.loadout_for(self))
		character_kit = CharacterRegistry.apply_to(player, CharacterRegistry.DEFAULT_ID)
	else:
		if player.has_method("set_loadout"):
			player.set_loadout(WeaponRegistry.load_loadout())
		character_kit = CharacterRegistry.apply_to(player, CharacterRegistry.selected())
	if character_kit != null:
		character_kit.connect("ability_refused", func(_r: String) -> void:
			if hud != null and hud.has_method("flash"):
				hud.flash("NO TARGET", 0.6))
	if pause_menu != null:
		pause_menu.set("player", player)
	# Practice modes award no progression, and neither does a fighter only the dev flag offers.
	var dev_only := CharacterRegistry.is_dev_only(StringName(player.get_meta("character_id", &"")))
	_settlement.banks_progress = not dev_only and not _r2_prototype
	if not PlaytestSession.is_training() and not dev_only and _rematch == null:
		_weapon_mastery = AshMasteryObserver.new()
		_weapon_mastery.name = "WeaponMastery"
		add_child(_weapon_mastery)
		_weapon_mastery.bind(self, player)
		if _campaign_route != null:
			_weapon_mastery.enter_map(_campaign_route.get("run"))
	logger = PlaytestLogger.new(self)
	if _rematch == null:
		add_child(logger)  # outside the tree it opens no file, and the routes can still bind to it
	logger.bind_player(player)
	enemy_killed.connect(logger.log_enemy_killed)
	if pause_menu != null:
		pause_menu.set("playtest_logger", logger)
	souls = AshSoulDirector.new()
	add_child(souls)
	souls.bind_player(player)
	var demon_energy: AshDemonEnergy = player.get("demon_energy")
	if demon_energy != null:
		souls.absorbed.connect(func(count: int, _heal: float) -> void: demon_energy.on_souls(count))
	if hud != null and hud.has_method("bind_souls"):
		hud.bind_souls(souls, player)
	var rumble := AshRumblePresenter.new()
	add_child(rumble)
	rumble.bind(player, souls)
	var wind := AshWindTrailPresenter.new()
	add_child(wind)
	wind.bind(player)
	var combat_fx := AshCombatFx.new()
	add_child(combat_fx)
	_style_wiring.fx = combat_fx
	_style_wiring.bind_player(player)
	results = AshResultsScreen.new()
	results.restart_requested.connect(_replay_or_restart)
	results.menu_requested.connect(_to_menu)
	results.retry_requested.connect(restart)
	results.garden_requested.connect(_continue_to_garden)
	results.morthis_requested.connect(_continue_to_morthis)
	results.bragor_requested.connect(_continue_to_region.bind(BragorChapter.ID))
	results.next_region_requested.connect(_continue_to_region)
	add_child(results)
	if encounter != null and _campaign_route == null:
		runner = AshEncounterRunner.new(encounter)
		runner.wave_started.connect(_waves.on_runner_wave_started)
		runner.completed.connect(_on_encounter_completed)
	ready_ok = true
	_wave_timer = 0.5
	if _campaign_route != null:
		_start_corruption()
		_campaign_route.arm_interaction()
		_campaign_route.start()
		if _rematch != null:
			add_child(_rematch)
		else:
			_chapter_style = ChapterStyle.new(CampaignBook.chapter, campaign_stage, _campaign_route.get("run"), stats)
			add_child(_chapter_style)
	elif training and PlaytestSession.tutorial:
		tutorial = AshTutorialDirector.new()
		add_child(tutorial)
		tutorial.bind(self)
	else:
		_prepare_wave_one()
		if practice_range:
			_lab_range = LabRange.new(self)
			_lab_range.start()

## The level gathered so far weakens this spawn; the fighter's own numbers are already applied.
func _start_corruption() -> void:
	if _rematch != null:
		return
	_corruption = Corruption.for_campaign(_campaign_route.get("run"))
	if _corruption == null:
		return
	player.call("apply_corruption", _corruption.vitality_scale(AshDifficulty.current().id), _corruption.demon_gain_scale())
	_show_corruption()
	logger.log_corruption(_corruption.level, "arena_start")

func _show_corruption() -> void:
	if hud != null and hud.has_method("set_corruption"):
		hud.set_corruption(_corruption.hud_text())
	if pause_menu != null and pause_menu.has_method("set_corruption_note"):
		pause_menu.set_corruption_note(_corruption.pause_text(AshDifficulty.current().id))

## Prepare the nonblocking Wave 1 coach on the first Combat Lab entry of the session.
func _prepare_wave_one() -> void:
	if hud != null and hud.has_method("show_controls_hint"):
		hud.show_controls_hint()
	if runner == null or PlaytestSession.intro_seen or PlaytestSession.is_campaign():
		return
	PlaytestSession.intro_seen = true
	wave_one_coach = AshWaveOneCoach.new()
	add_child(wave_one_coach)
	wave_one_coach.bind(player, selector)
	runner.wave_started.connect(wave_one_coach.on_wave_started)
	runner.practice_enemy = wave_one_coach.extra_enemy

func is_intro_open() -> bool:
	return intro_card != null and is_instance_valid(intro_card) and intro_card.is_open

func _load_scene(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		missing.append(path)
		return null
	return load(path) as PackedScene

func _build_world() -> void:
	if _campaign_route != null:
		AshEnvQuality.apply_aa(get_viewport())
		_campaign_route.build_art()
		return
	_add_box("Floor", Vector3(0, -0.1, 0), Vector3(FLOOR_SIZE, 0.2, FLOOR_SIZE), Color(0.08, 0.1, 0.15))
	var half := FLOOR_SIZE * 0.5 - 0.1
	var wall_color := Color(0.25, 0.22, 0.2)
	_add_box("WallN", Vector3(0, WALL_HEIGHT * 0.5, -half), Vector3(FLOOR_SIZE, WALL_HEIGHT, 0.2), wall_color)
	_add_box("WallS", Vector3(0, WALL_HEIGHT * 0.5, half), Vector3(FLOOR_SIZE, WALL_HEIGHT, 0.2), wall_color)
	_add_box("WallE", Vector3(half, WALL_HEIGHT * 0.5, 0), Vector3(0.2, WALL_HEIGHT, FLOOR_SIZE), wall_color)
	_add_box("WallW", Vector3(-half, WALL_HEIGHT * 0.5, 0), Vector3(0.2, WALL_HEIGHT, FLOOR_SIZE), wall_color)
	_build_boundary(half)
	AshArenaEnvironment.restyle_floor(get_node("Floor"))
	for wall_name in ["WallN", "WallS", "WallE", "WallW"]:
		AshArenaEnvironment.restyle_wall(get_node(wall_name))
	AshArenaEnvironment.build(self)

## Invisible, tall, thick colliders flush with the inner wall faces. They overlap at the corners and extend past
## them, so no jump, dash or slide can clear the 0.8 m visible wall or slip through a corner seam.
func _build_boundary(half: float) -> void:
	var inner := half - 0.1
	var reach := FLOOR_SIZE + BOUNDARY_THICKNESS * 2.0
	var off := inner + BOUNDARY_THICKNESS * 0.5
	var y := BOUNDARY_HEIGHT * 0.5 - 1.0
	var specs := {
		"BoundaryN": [Vector3(0, y, -off), Vector3(reach, BOUNDARY_HEIGHT, BOUNDARY_THICKNESS)],
		"BoundaryS": [Vector3(0, y, off), Vector3(reach, BOUNDARY_HEIGHT, BOUNDARY_THICKNESS)],
		"BoundaryE": [Vector3(off, y, 0), Vector3(BOUNDARY_THICKNESS, BOUNDARY_HEIGHT, reach)],
		"BoundaryW": [Vector3(-off, y, 0), Vector3(BOUNDARY_THICKNESS, BOUNDARY_HEIGHT, reach)],
	}
	for key in specs:
		var body := StaticBody3D.new()
		body.name = key
		body.collision_layer = 1
		body.position = specs[key][0]
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = specs[key][1]
		shape.shape = bs
		body.add_child(shape)
		add_child(body)

func _add_box(box_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = box_name
	body.collision_layer = 1
	body.position = pos
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)

func _physics_process(delta: float) -> void:
	if not ready_ok:
		return
	_enforce_bounds()
	if dead or finished:
		return
	elapsed += delta
	style_meter.advance(1)
	if souls != null and SkillRuntime.active():
		mastery.observe_souls(souls.rules.souls, grunts.size())
	if tutorial != null:
		return
	if _campaign_route != null:
		_campaign_route.advance(delta)
	elif _lab_range != null:
		_lab_range.advance(delta)
	else:
		_waves.advance(delta)

## Safety net behind the boundary colliders: whatever drops below KILL_Y is recovered (player) or removed (the rest).
func _enforce_bounds() -> void:
	var motor := player.get_node_or_null("Motor") as CharacterBody3D if player != null else null
	if motor != null:
		var p := motor.global_position
		if p.y < KILL_Y or not p.is_finite() or (_campaign_route != null and not motor.is_on_floor() and p.y < _floor_y - 3.5):
			recover_player()
		elif motor.is_on_floor() and _campaign_route != null:
			_floor_y = p.y
			_save_safe_spot(motor)
			camera_rig.follow_floor(p.y - 0.9)
		elif motor.is_on_floor() and absf(p.x) < ARENA_RADIUS and absf(p.z) < ARENA_RADIUS:
			_last_safe = Vector3(p.x, 0.1, p.z)
	for g in grunts.duplicate():
		if not is_instance_valid(g) or (g as Node3D).global_position.y < KILL_Y:
			_remove_fallen(g)
	for child in get_children():
		if (child is AshCasterBolt or child is BowArrow) and (child as Node3D).global_position.y < KILL_Y:
			child.queue_free()

## Saves where the player stands, or, near an edge, a spot set in from it. Saves nothing on a rail.
func _save_safe_spot(motor: CharacterBody3D) -> void:
	var space := motor.get_world_3d().direct_space_state
	var spot := motor.global_position
	var inward := _toward_deck(space, spot)
	if inward != Vector3.ZERO:
		if not inward.is_finite():
			return
		var shifted := spot + inward * SAFE_MARGIN
		var line := PhysicsRayQueryParameters3D.create(spot, shifted, 1)
		if not space.intersect_ray(line).is_empty() or _toward_deck(space, shifted) != Vector3.ZERO:
			return
		spot = shifted
	_last_safe = spot + Vector3.UP * 0.08

## ZERO when deck surrounds `at`; otherwise the direction away from the missing sides, or INF when none is clear.
func _toward_deck(space: PhysicsDirectSpaceState3D, at: Vector3) -> Vector3:
	var feet := at.y - 0.9
	var away := Vector3.ZERO
	var clear := true
	for index: int in range(9):
		var side := Vector3.ZERO if index == 8 else Vector3.RIGHT.rotated(Vector3.UP, index * TAU / 8.0)
		var sample := at + side * SAFE_MARGIN
		var ray := PhysicsRayQueryParameters3D.create(Vector3(sample.x, feet + 1.0, sample.z),
			Vector3(sample.x, feet - 1.0, sample.z), 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf((hit.position as Vector3).y - feet) > SAFE_STEP_TOLERANCE:
			clear = false
			away -= side
	if clear:
		return Vector3.ZERO
	return away.normalized() if away.length_squared() > 0.01 else Vector3.INF

## Returns the player to the last safe ground position (spawn before any), upright and at rest; counts a fall.
func recover_player() -> void:
	var motor := player.get_node("Motor") as CharacterBody3D
	var from := motor.global_position
	motor.global_position = _last_safe
	motor.reset_physics_interpolation()
	motor.velocity = Vector3.ZERO
	if _campaign_route != null:
		_floor_y = _last_safe.y
		camera_rig.teleport_to_floor(motor.global_position.y - 0.9)
	player_falls += 1
	if logger != null:
		logger.log_fall("player", from, _last_safe)

func _remove_fallen(grunt: Node) -> void:
	if _campaign_route != null and is_instance_valid(grunt):
		enemy_falls += 1
		var body := grunt as Node3D
		var previous := body.global_position
		_campaign_route.recover_fall(body)
		if logger != null:
			logger.log_fall("enemy", previous, body.global_position)
		return
	grunts.erase(grunt)
	if not is_instance_valid(grunt):
		_refresh_candidates()
		return
	enemy_falls += 1
	if logger != null:
		logger.log_fall("enemy", (grunt as Node3D).global_position, Vector3.ZERO)
	Roster.recycle(grunt)
	_refresh_candidates()
	if grunts.is_empty() and runner == null:
		_wave_timer = WAVE_DELAY

## HUD feed, change-driven: every HUD line, bar and badge is a pure function of the values gathered here, so an
## unchanged set means the HUD already shows the right thing and set_stats (string formats, binding text, redraws) is
## skipped. The shown clock is whole seconds, so it keys on int(elapsed); the HUD still receives the exact elapsed.
func _process(_delta: float) -> void:
	if hud == null or not hud.has_method("set_stats"):
		return
	var feed := _hud_feed()
	if feed != _hud_last_feed:
		_hud_last_feed = feed
		hud.set_stats(_hud_stats(feed))
	if hud.has_method("set_style"):
		var look: Array = [style_meter.rank_name(), int(style_meter.points), style_meter.combo]
		if look != _hud_last_style:
			_hud_last_style = look
			hud.set_style(style_meter.snapshot())

## What the HUD can show right now, in a fixed order (see _hud_stats): [training, wave, kills, whole seconds, enemies,
## hp, max_hp, state, dodge_charges, dodge_max, weapon_slot, switch_ready (or null), weapon names (or null), ability
## data (or null), input binding revision (the weapon-switch key text follows rebinds)].
func _hud_feed() -> Array:
	var hp: Variant = 0.0
	var max_hp: Variant = 1.0
	var state := "(no player)"
	var feedback: Variant = null
	var names: Variant = null
	if player != null:
		var player_hp: Variant = player.get("health")
		var player_max: Variant = player.get("max_health")
		hp = player_hp if player_hp != null else 0.0
		max_hp = player_max if player_max != null else 1.0
		if player.has_method("get_state_label"):
			state = player.get_state_label()
		if player.has_method("get_feedback_state"):
			var fb: Dictionary = player.get_feedback_state()
			feedback = [int(fb.get("dodge_charges", 0)), int(fb.get("dodge_max", 3)), int(fb.get("weapon_slot", 0)), bool(fb.get("switch_ready", false))]
		var loadout: Variant = player.get("weapon_loadout")
		if loadout is WeaponLoadout:
			var list: Array = []
			for def in (loadout as WeaponLoadout).slots:
				list.append(def.display_name if def != null else "")
			names = list
	var ability: Variant = null
	if character_kit != null and is_instance_valid(character_kit) and character_kit.has_method("get_hud_data"):
		ability = character_kit.get_hud_data()
	return [training, wave, kills, int(elapsed), grunts.size(), hp, max_hp, state, feedback, names, ability, InputSettings.revision]

func _hud_stats(feed: Array) -> Dictionary:
	var stats := {"training": feed[0], "wave": feed[1], "kills": feed[2], "time": elapsed,
		"enemies_left": feed[4], "hp": feed[5], "max_hp": feed[6], "state": feed[7]}
	if feed[8] != null:
		stats["dodge_charges"] = feed[8][0]
		stats["dodge_max"] = feed[8][1]
		stats["weapon_slot"] = feed[8][2]
		stats["switch_ready"] = feed[8][3]
	if feed[9] != null:
		stats["weapons"] = feed[9]
	if feed[10] != null:
		stats["ability"] = feed[10]
	return stats

func _start_next_wave() -> void:
	_waves.start_next_wave()

func _on_encounter_completed() -> void:
	if _campaign_route != null and not _campaign_route.cleared():
		return
	_finish("VICTORY")

## Called only by the route that just committed the unlock. Reopening Results never queries save ownership.
func note_weapon_unlock(id: StringName) -> void:
	if _rematch == null and not finished and not _weapon_unlocks.has(id):
		_weapon_unlocks.append(id)

func _finish(outcome: String) -> void:
	if finished:
		return
	finished = true
	if outcome == "VICTORY" and _corruption != null:
		_corruption.chapter_won()
		_show_corruption()
		logger.log_corruption(_corruption.level, "chapter_win")
	if wave_one_coach != null:
		wave_one_coach.end()
	if player != null and player.get("collector") != null:
		player.get("collector").set_process_input(false)  # no attack/jump presses reach combat after the run ends
		player.get("collector").reset_input()
	if _rematch != null:
		_rematch.finish(outcome == "VICTORY")
		return
	# Snapshot the fight now; save on the next frame, then build Results with the real save outcome.
	# Keep UI and disk I/O off the kill frame (60 ms hitch in the 2026-12-17 playtest).
	_settlement.defer_writes = true
	_last_summary = _settlement.summarize(outcome, elapsed, player, souls, grunts.size())
	_settlement.add_defeat_context(_last_summary, wave)
	if PlaytestSession.is_campaign():
		_last_summary["chapter"] = CampaignBook.chapter
		_last_summary["campaign_stage"] = campaign_stage
		# Results distinguish this attempt from the previously counted cleared maps.
		_last_summary["attempt_time"] = elapsed
		_last_summary["attempt_damage"] = _last_summary.get("damage_taken", 0.0)
		_campaign_route.include_earlier_maps(_last_summary)
		_last_summary["checkpoint"] = _campaign_route.local_checkpoint()
		_last_summary["kills"] = _campaign_route.unique_kills()
	_present_results_deferred()

func _present_results_deferred() -> void:
	var mode := PlaytestLogger._session_kind()
	var run: RefCounted = _campaign_route.get("run") if _campaign_route != null else null
	var campaign_id: Variant = run.get("run_id") if run != null else null
	var run_id := str(campaign_id) if campaign_id != null else str(get_instance_id())
	var tree := get_tree()
	await tree.process_frame
	if not is_inside_tree() or _last_summary.has("progression_receipt"):
		return
	_flush_settlement()
	if _chapter_style != null:
		_chapter_style.settle(_last_summary)
	_last_summary["progression_receipt"] = ProgressionReceipt.freeze(_last_summary, _weapon_mastery, _weapon_unlocks,
		mode, run_id, _chapter_style.settled_cinders if _chapter_style != null else 0)
	await tree.process_frame
	if is_inside_tree() and _last_summary.get("chapter") == AzrakarChapter.ID and _last_summary.get("outcome") == "VICTORY":
		var notice := AshKagariNotice.open_on(self)
		if notice != null:
			await notice.dismissed
	if is_inside_tree() and results != null:
		results.show_results(_last_summary)

func _flush_settlement() -> void:
	_settlement.flush_writes()
	if is_instance_valid(_weapon_mastery):
		_weapon_mastery.flush()
	if _corruption != null:
		_corruption.flush()

func _exit_tree() -> void:
	AshR2TrainingSession.release(self)
	if _corruption != null:
		_corruption.arena_left()
	_flush_settlement()  # a restart or menu exit in the gap must not lose the run
	if _campaign_route != null and _campaign_route.crossing() and not finished and is_instance_valid(_weapon_mastery):
		_weapon_mastery.pass_to_next_map(_campaign_route.get("run"))
	if _rematch != null and logger != null:
		logger.free()  # it never entered the tree

## Victory's "Replay Chapter" starts this chapter over (Veyr's films first); defeat's Retry reloads this map.
func _replay_or_restart() -> void:
	if _campaign_route != null:
		get_tree().paused = false
		Engine.time_scale = 1.0
		if CampaignBook.replay():
			CampaignBook.start(get_tree())
		else:
			hud.flash("SAVE FAILED  /  TRY REPLAY AGAIN", 3.0)
			if CampaignBook.in_garden() or CampaignBook.in_morthis() or AshLateChapters.by_id(CampaignBook.chapter) != null:
				results.show_notice("SAVE FAILED  /  TRY REPLAY AGAIN")
	else:
		restart()

## Veyr Results: on into the Garden. A save that cannot be read or written keeps Results up.
func _continue_to_garden() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	var error := GardenChapter.resume()
	if error != OK:
		results.show_notice("GARDEN SAVE ERROR (%s)  /  TRY AGAIN OR RETURN TO THE MENU" % error_string(error))
		return
	CampaignBook.chapter = GardenChapter.ID
	CampaignBook.start(get_tree())

## Garden Results: down into Morthis, the same way.
func _continue_to_morthis() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	var error := MorthisChapter.resume()
	if error != OK:
		results.show_notice("MORTHIS SAVE ERROR (%s)  /  TRY AGAIN OR RETURN TO THE MENU" % error_string(error))
		return
	CampaignBook.chapter = MorthisChapter.ID
	CampaignBook.start(get_tree())

## Results never create a chapter save unless its predecessor's ending actually released it.
func _continue_to_region(id: StringName) -> void:
	var entry := AshLateChapters.by_id(id)
	if entry == null or not entry.available():
		return
	var error := entry.enter(false)
	if error != OK:
		results.show_notice("SAVE ERROR (%s)  /  TRY AGAIN OR RETURN TO THE MENU" % error_string(error))
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	CampaignBook.chapter = entry.id
	CampaignBook.start(get_tree())

## Immediate clean new run: the scene reload frees every enemy, soul, style and timer.
func restart() -> void:
	if _r2_prototype and not AshR2TrainingSession.prepare_restart(self):
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	var error := get_tree().reload_current_scene()
	if error != OK and _r2_prototype:
		AshR2TrainingSession.clear()

## Leaving an unfinished Endless run from Pause still enters it on the local board.
func abandon_run() -> void:
	if AshR2TrainingSession.active_for(self):
		AshR2TrainingSession.clear()
		return
	if finished or not PlaytestSession.endless:
		return
	finished = true
	_settlement.record_abandoned(elapsed, wave)

func _to_menu() -> void:
	if AshR2TrainingSession.active_for(self):
		AshR2TrainingSession.clear()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(PlaytestSession.MENU_SCENE)

## Spawns one enemy (default grunt) at `at`, or at a random point of the spawn ring when `at` is not finite.
func _spawn_grunt(scene: PackedScene = null, at: Vector3 = Vector3.INF) -> Node:
	var grunt: Node = _roster.spawn(_pool, scene if scene != null else _grunt_scene, at, self, player, director, 0.0 if _campaign_route != null else ARENA_RADIUS)
	if logger != null:
		logger.bind_enemy(grunt)  # before the arena's own listeners, so a killing blow is logged before grunt_killed
	if grunt.has_signal("died") and not grunt.is_connected("died", _on_grunt_died):
		grunt.connect("died", _on_grunt_died)
	grunts.append(grunt)
	_style_wiring.bind_enemy(grunt)
	if wave_one_coach != null:
		wave_one_coach.observe_enemy(grunt)
	_refresh_candidates()
	return grunt

## A campaign encounter can expose a paid hit ledger without entering the
## ordinary enemy roster or acquiring targeting, death, and settlement hooks.
func bind_campaign_hit_source(source: Node) -> void:
	_style_wiring.bind_hit_source(source)
	get_node("/root/AudioDirector").bind_hit_source(source)
	if logger != null:
		logger.bind_hit_source(source)

## Tutorial hooks: a pooled enemy of `kind` (grunt / elite / caster) at `at`, and the early removal of one.
func spawn_enemy(kind: StringName, at: Vector3 = Vector3.INF) -> Node:
	return _spawn_grunt(_waves.scene_for(kind), at)

func despawn_enemy(enemy: Node) -> void:
	grunts.erase(enemy)
	if is_instance_valid(enemy):
		Roster.recycle(enemy)
	_refresh_candidates()

func _on_grunt_died(grunt: Node) -> void:
	var award := true
	if _campaign_route != null:
		if not grunts.has(grunt):
			return
		var result := _campaign_route.note_death(grunt)
		if not result.accepted:
			return
		award = result.soul_awarded
	if selector != null and grunts.has(grunt):
		selector.note_target_defeated(int(grunt.get("stable_id")))
	grunts.erase(grunt)
	# A burster that burst by itself leaves the roster and the wave, but pays the player nothing.
	if grunt.has_meta(AshBurster.SELF_BURST):
		_close_death()
		return
	kills += 1
	stats.on_kill()
	enemy_killed.emit(int(grunt.get("stable_id")))
	mastery.on_kill(grunt.has_meta(&"issen_kill"))  # read before the soul director consumes the flag
	if award and souls != null and grunt is Node3D:
		souls.on_enemy_died(grunt)
	_close_death()

## After a death has left the roster: the player's candidates, and the next wave when this was the last body.
func _close_death() -> void:
	_refresh_candidates()
	if grunts.is_empty() and runner == null:
		_wave_timer = WAVE_DELAY

func _find_grunt(stable_id: int) -> Node3D:
	for g in grunts:
		if is_instance_valid(g) and int(g.get("stable_id")) == stable_id:
			return g as Node3D
	return null

func _refresh_candidates() -> void:
	if player != null and player.has_method("set_target_candidates"):
		player.set_target_candidates(grunts)

func _on_player_damaged(result: Variant = null) -> void:
	if result is Dictionary:
		stats.on_damaged(result)
	if result is Dictionary and str(result.get("outcome", result.get("result", ""))) == "perfect_guard" and hud != null and hud.has_method("flash"):
		hud.flash("PERFECT GUARD!", 0.9)
		if _campaign_route != null:
			_campaign_route.on_perfect_guard()

func _on_player_died() -> void:
	dead = true
	if training:
		if hud != null and hud.has_method("show_death"):
			hud.show_death()
		return
	# Once per death: a retry reloads the arena, and a finished run counts nothing more.
	if _corruption != null and not finished:
		_corruption.add_death()
		_show_corruption()
		logger.log_corruption(_corruption.level, "death")
	_finish("DEFEAT")

