extends Node3D

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const GRUNT_SCENE := "res://game/enemy/grunt.tscn"
const DIRECTOR_SCRIPT := "res://game/enemy/grunt_director.gd"
const CAMERA_SCENE := "res://game/camera/combat_camera.tscn"
const HUD_SCENE := "res://game/ui/playtest_hud.tscn"
const PAUSE_SCRIPT := "res://game/ui/pause_menu.gd"

const FLOOR_SIZE := 24.0
const WALL_HEIGHT := 0.8
const ARENA_RADIUS := 11.0
const SPAWN_RADIUS := 9.5
const FIRST_STABLE_ID := 201
const WAVE_DELAY := 2.0
const MAX_ENEMIES := 5
const ELITE_SCENE := "res://game/enemy/elite.tscn"
const ELITE_EVERY := 3
const GRUNT_POOL := 6
const ELITE_POOL := 1
const CASTER_SCENE := "res://game/enemy/caster/caster.tscn"
const CASTER_POOL := 2
## Anything below this height has left the arena for good (floor top is y = 0).
const KILL_Y := -3.0
const BOUNDARY_HEIGHT := 10.0
const BOUNDARY_THICKNESS := 1.0
const ENCOUNTER_PATH := "res://game/playtest/encounter/combat_lab.tres"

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
var _next_id := FIRST_STABLE_ID
var _wave_timer := 0.0
var _grunt_scene: PackedScene
var _elite_scene: PackedScene
var _rng := RandomNumberGenerator.new()
var _pool: AshEnemyPool
var style_meter := StyleMeter.new(SkillRuntime.style_config(StyleConfig.new()))
## Combat Lab encounter (default non-training mode); null in training and endless mode.
var encounter: AshEncounterDef
var runner: AshEncounterRunner
var stats := AshRunStats.new()
## Observes the run for the skill tree economy (Cinders, Mastery); read-only, settled only when the tree flag is on.
var mastery := MasteryTracker.new()
var results: AshResultsScreen
var finished := false
## Premise card of the first Combat Lab entry; the match clock, style and encounter wait until it closes.
var intro_card: AshIntroCard
## Guided tutorial (PlaytestSession.tutorial): it spawns and removes the practice targets, so no waves run.
var tutorial: AshTutorialDirector
## Overridable before add_child (tests): where the caster scene is looked up. Missing -> grunts stand in.
var caster_scene_path := CASTER_SCENE
var _caster_scene: PackedScene
var _last_summary: Dictionary = {}
var _last_safe := Vector3(0.0, 0.1, 0.0)
## Times the player (or an enemy) fell out of the arena and was recovered / removed.
var player_falls := 0
var enemy_falls := 0
var _hud_last_feed: Array = []
var _hud_last_style: Array = []

func _ready() -> void:
	InputSettings.apply_saved()
	Engine.time_scale = 1.0
	training = PlaytestSession.is_training()
	if PlaytestSession.fixed_seed >= 0:
		_rng.seed = PlaytestSession.fixed_seed
	else:
		_rng.randomize()
	if not training and not PlaytestSession.endless and ResourceLoader.exists(ENCOUNTER_PATH):
		encounter = load(ENCOUNTER_PATH) as AshEncounterDef
	_build_world()
	add_child(AshVfxWarmup.new())
	var player_scene := _load_scene(PLAYER_SCENE)
	_grunt_scene = _load_scene(GRUNT_SCENE)
	if ResourceLoader.exists(ELITE_SCENE):
		_elite_scene = load(ELITE_SCENE) as PackedScene
	if ResourceLoader.exists(caster_scene_path):
		_caster_scene = load(caster_scene_path) as PackedScene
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
	selector = AshTargetSelector.new()
	add_child(selector)
	_pool = AshEnemyPool.new(self)
	_pool.prewarm(_grunt_scene, GRUNT_POOL)
	if _elite_scene != null:
		_pool.prewarm(_elite_scene, ELITE_POOL)
	if _caster_scene != null and encounter != null:
		_pool.prewarm(_caster_scene, CASTER_POOL)
	player = player_scene.instantiate()
	add_child(player)
	var motor := player.get_node_or_null("Motor") as Node3D
	if camera_rig != null and camera_rig.has_method("bind_anchors") and motor != null:
		camera_rig.bind_anchors(motor, null, 0.0)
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
	if player.has_signal("weapon_switched"):
		player.connect("weapon_switched", func(_slot: int, _def: Variant, cancel: bool) -> void:
			if hud != null and hud.has_method("weapon_switched"):
				hud.weapon_switched(cancel))
	if player.has_signal("weapon_switch_denied"):
		player.connect("weapon_switch_denied", func(reason: String) -> void:
			if hud != null and hud.has_method("weapon_denied"):
				hud.weapon_denied(reason))
	if player.has_method("set_loadout"):
		player.set_loadout(WeaponRegistry.load_loadout())
	character_kit = CharacterRegistry.apply_to(player, CharacterRegistry.selected())
	if character_kit != null:
		character_kit.connect("ability_refused", func(_r: String) -> void:
			if hud != null and hud.has_method("flash"):
				hud.flash("NO TARGET", 0.6))
	if pause_menu != null:
		pause_menu.set("player", player)
	logger = PlaytestLogger.new(self)
	add_child(logger)
	logger.bind_player(player)
	souls = AshSoulDirector.new()
	add_child(souls)
	souls.bind_player(player)
	if hud != null and hud.has_method("bind_souls"):
		hud.bind_souls(souls, player)
	var rumble := AshRumblePresenter.new()
	add_child(rumble)
	rumble.bind(player, souls)
	var afterimage := AshAfterimagePresenter.new()
	add_child(afterimage)
	afterimage.bind(player)
	_style_bind_player()
	results = AshResultsScreen.new()
	results.restart_requested.connect(restart)
	results.menu_requested.connect(_to_menu)
	add_child(results)
	if encounter != null:
		runner = AshEncounterRunner.new(encounter)
		runner.wave_started.connect(_on_runner_wave_started)
		runner.completed.connect(_on_encounter_completed)
	ready_ok = true
	_wave_timer = 0.5
	if PlaytestSession.tutorial:
		tutorial = AshTutorialDirector.new()
		add_child(tutorial)
		tutorial.bind(self)
	else:
		_show_intro()

## Premise card once per session in the Combat Lab, then the controls strip; restarts go straight in.
func _show_intro() -> void:
	if hud == null or not hud.has_method("show_controls_hint"):
		return
	if encounter == null or PlaytestSession.intro_seen:
		hud.show_controls_hint()
		return
	PlaytestSession.intro_seen = true
	intro_card = AshIntroCard.show_card(self)
	intro_card.dismissed.connect(hud.show_controls_hint)
	var collector: Node = player.get("collector") if player != null else null
	if collector != null and collector.has_method("set_input_gated"):
		collector.call("set_input_gated", true)  # no move/dodge/guard behind the card
		intro_card.dismissed.connect(func() -> void:
			if is_instance_valid(collector):
				collector.call("set_input_gated", false))

func is_intro_open() -> bool:
	return intro_card != null and is_instance_valid(intro_card) and intro_card.is_open

func _load_scene(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		missing.append(path)
		return null
	return load(path) as PackedScene

func _build_world() -> void:
	_add_box("Floor", Vector3(0, -0.1, 0), Vector3(FLOOR_SIZE, 0.2, FLOOR_SIZE), Color(0.08, 0.1, 0.15))
	var half := FLOOR_SIZE * 0.5 - 0.1
	var wall_color := Color(0.25, 0.22, 0.2)
	_add_box("WallN", Vector3(0, WALL_HEIGHT * 0.5, -half), Vector3(FLOOR_SIZE, WALL_HEIGHT, 0.2), wall_color)
	_add_box("WallS", Vector3(0, WALL_HEIGHT * 0.5, half), Vector3(FLOOR_SIZE, WALL_HEIGHT, 0.2), wall_color)
	_add_box("WallE", Vector3(half, WALL_HEIGHT * 0.5, 0), Vector3(0.2, WALL_HEIGHT, FLOOR_SIZE), wall_color)
	_add_box("WallW", Vector3(-half, WALL_HEIGHT * 0.5, 0), Vector3(0.2, WALL_HEIGHT, FLOOR_SIZE), wall_color)
	AshArenaEnvironment.restyle_floor(get_node("Floor"))
	for wall_name in ["WallN", "WallS", "WallE", "WallW"]:
		AshArenaEnvironment.restyle_wall(get_node(wall_name))
	_build_boundary(half)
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
	if is_intro_open():
		return
	elapsed += delta
	style_meter.advance(1)
	if souls != null and SkillRuntime.active():
		mastery.observe_souls(souls.rules.souls, grunts.size())
	if tutorial != null:
		return
	if runner != null:
		for kind in runner.advance(delta, grunts.size()):
			_spawn_grunt(_scene_for(kind))
		return
	if grunts.is_empty():
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_start_next_wave()

## Safety net behind the boundary colliders: whatever drops below KILL_Y is recovered (player) or removed (the rest).
func _enforce_bounds() -> void:
	var motor := player.get_node_or_null("Motor") as CharacterBody3D if player != null else null
	if motor != null:
		var p := motor.global_position
		if p.y < KILL_Y or not p.is_finite():
			recover_player()
		elif motor.is_on_floor() and absf(p.x) < ARENA_RADIUS and absf(p.z) < ARENA_RADIUS:
			_last_safe = Vector3(p.x, 0.1, p.z)
	for g in grunts.duplicate():
		if not is_instance_valid(g) or (g as Node3D).global_position.y < KILL_Y:
			_remove_fallen(g)
	for child in get_children():
		if (child is AshCasterBolt or child is BowArrow) and (child as Node3D).global_position.y < KILL_Y:
			child.queue_free()

## Returns the player to the last safe ground position (spawn before any), upright and at rest; counts a fall.
func recover_player() -> void:
	var motor := player.get_node("Motor") as CharacterBody3D
	var from := motor.global_position
	motor.global_position = _last_safe
	motor.velocity = Vector3.ZERO
	player_falls += 1
	if logger != null:
		logger.log_fall("player", from, _last_safe)

func _remove_fallen(grunt: Node) -> void:
	grunts.erase(grunt)
	if not is_instance_valid(grunt):
		_refresh_candidates()
		return
	enemy_falls += 1
	if logger != null:
		logger.log_fall("enemy", (grunt as Node3D).global_position, Vector3.ZERO)
	var recycler: Variant = grunt.get("recycler")
	if recycler is Callable and (recycler as Callable).is_valid():
		(recycler as Callable).call(grunt)
	else:
		grunt.queue_free()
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
	if training:
		wave = 1
		_spawn_grunt()
		return
	wave += 1
	_begin_wave_rules()
	if director != null and director.has_method("set_wave"):
		director.set_wave(wave)
	if hud != null and hud.has_method("flash"):
		hud.flash("WAVE %d" % wave)
	var grunt_count := mini(wave, MAX_ENEMIES)
	# Every third wave brings an elite plus a lighter grunt escort.
	var vow_first := VowRun.first_elite_wave()  # Early Elite Vow: the first elite arrives in this wave
	if (wave % ELITE_EVERY == 0 or (vow_first > 0 and wave == vow_first)) and _elite_scene != null:
		if hud != null and hud.has_method("flash"):
			hud.flash("WAVE %d — ELITE" % wave)
		_spawn_grunt(_elite_scene)
		grunt_count = maxi(grunt_count - 2, 0)
	for i in grunt_count:
		_spawn_grunt()

## Early Elite Vow: the wave named by the Vow gets an elite unless the authored wave already has one.
func _spawn_vow_elite(index: int) -> void:
	if _elite_scene == null or VowRun.first_elite_wave() != index + 1:
		return
	for group in encounter.waves[index].groups:
		if group.kind == &"elite":
			return
	_spawn_grunt(_elite_scene)

## Re-arms the once-per-wave skill rules (Last Stand, Pyre Ledger); both are off unless a skill sets them.
func _begin_wave_rules() -> void:
	if player != null and player.has_method("begin_wave"):
		player.begin_wave()
	if souls != null:
		souls.begin_wave()

## Encounter kind -> scene. Missing caster/elite scenes fall back to grunts.
func _scene_for(kind: StringName) -> PackedScene:
	var scene: PackedScene = null
	match kind:
		&"caster":
			scene = _caster_scene
		&"elite":
			scene = _elite_scene
	return scene if scene != null else _grunt_scene

func _on_runner_wave_started(index: int, title: String) -> void:
	wave = index + 1
	_begin_wave_rules()
	if director != null and director.has_method("set_wave"):
		director.set_wave(wave)
	if hud != null and hud.has_method("flash"):
		hud.flash(title)
	_spawn_vow_elite(index)

func _on_encounter_completed() -> void:
	_finish("VICTORY")

func _finish(outcome: String) -> void:
	if finished:
		return
	finished = true
	if player != null and player.get("collector") != null:
		player.get("collector").set_process_input(false)  # no attack/jump presses reach combat after the run ends
		player.get("collector").reset_input()
	stats.observe_style(style_meter.snapshot())
	_last_summary = stats.summary(elapsed, outcome)
	_note_vows()
	_settle_economy(outcome == "VICTORY")
	if results != null:
		results.show_results(_last_summary)

## Vows taken this run go into the summary and the loadout hash. With none (flag off, Training) nothing is added.
func _note_vows() -> void:
	var vow_ids := VowRun.ids()
	if vow_ids.is_empty():
		return
	var slots: Array[String] = []
	var loadout: Variant = player.get("weapon_loadout") if player != null else null
	if loadout is WeaponLoadout:
		for def in (loadout as WeaponLoadout).slots:
			slots.append(String(def.id) if def != null else "")
	var base := "%s|%s" % [CharacterRegistry.selected(), ",".join(slots)]
	_last_summary["vows"] = vow_ids
	_last_summary["vow_multiplier"] = VowRun.multiplier()
	_last_summary["loadout_hash"] = VowRun.loadout_hash(base)

## Skill tree economy (flag-gated, never in Training): banks Cinders and Mastery into the saved profile and adds
## the report to the results summary. With the flag off nothing is read or written.
func _settle_economy(won: bool) -> void:
	if souls != null:
		mastery.observe_souls(souls.rules.souls, grunts.size())  # a soul that landed this very frame
	if not SkillRuntime.active():
		return
	var profile := SkillRuntime.current_profile()
	var report := mastery.settle(profile, won, String(_last_summary.get("rank", "D")), null, VowRun.multiplier())
	if report.is_empty():
		return
	profile.save()
	_last_summary["economy"] = report

## Immediate clean new run: the scene reload frees every enemy, soul, style and timer.
func restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()

func _to_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(PlaytestSession.MENU_SCENE)

## Spawns one enemy (default grunt) at `at`, or at a random point of the spawn ring when `at` is not finite.
func _spawn_grunt(scene: PackedScene = null, at: Vector3 = Vector3.INF) -> Node:
	var grunt: Node = _pool.acquire(scene if scene != null else _grunt_scene)
	var player_pos := Vector3.ZERO
	var motor := player.get_node_or_null("Motor") as Node3D
	if motor != null:
		player_pos = motor.global_position
	var away := Vector2(-player_pos.x, -player_pos.z)
	var base_angle := away.angle() if away.length() > 1.0 else _rng.randf() * TAU
	var angle := base_angle + _rng.randf_range(-0.9, 0.9)
	var pos := Vector3(cos(angle) * SPAWN_RADIUS, 0.0, sin(angle) * SPAWN_RADIUS)
	pos.x = clampf(pos.x, -SPAWN_RADIUS, SPAWN_RADIUS)
	pos.z = clampf(pos.z, -SPAWN_RADIUS, SPAWN_RADIUS)
	if at.is_finite():
		pos = at
	if grunt.has_method("unpark"):
		grunt.unpark(pos)
	else:
		grunt.position = pos
		add_child(grunt)
	if grunt.has_method("setup"):
		grunt.setup(player, director, _next_id, ARENA_RADIUS)
	grunt.set("speed_mult", VowRun.enemy_speed_mult())  # Hastened Dead Vow; 1.0 unless the tree flag, a Vow and a non-Training run
	_next_id += 1
	if grunt.has_signal("died") and not grunt.is_connected("died", _on_grunt_died):
		grunt.connect("died", _on_grunt_died)
	grunts.append(grunt)
	_style_bind_enemy(grunt)
	_refresh_candidates()
	return grunt

## Tutorial hooks: a pooled enemy of `kind` (grunt / elite / caster) at `at`, and the early removal of one.
func spawn_enemy(kind: StringName, at: Vector3 = Vector3.INF) -> Node:
	return _spawn_grunt(_scene_for(kind), at)

func despawn_enemy(enemy: Node) -> void:
	grunts.erase(enemy)
	if is_instance_valid(enemy):
		var recycler: Variant = enemy.get("recycler")
		if recycler is Callable and (recycler as Callable).is_valid():
			(recycler as Callable).call(enemy)
		else:
			enemy.queue_free()
	_refresh_candidates()

func _on_grunt_died(grunt: Node) -> void:
	grunts.erase(grunt)
	kills += 1
	stats.on_kill()
	mastery.on_kill(grunt.has_meta(&"issen_kill"))  # read before the soul director consumes the flag
	if souls != null and grunt is Node3D:
		souls.on_enemy_died(grunt)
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

func _on_player_died() -> void:
	dead = true
	if training:
		if hud != null and hud.has_method("show_death"):
			hud.show_death()
		return
	_finish("DEFEAT")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed("restart"):
		restart()
	elif event is InputEventJoypadButton and event.pressed and event.is_action_pressed("restart") and dead:
		restart()  # pad: Start pauses while alive (PauseMenu); once dead it restarts

## Style hookup: read-only listeners that feed combat events into the StyleMeter.
func _style_bind_player() -> void:
	if player.has_signal("damaged"):
		player.connect("damaged", _style_on_damaged)
	if player.has_signal("issen_performed"):
		player.connect("issen_performed", _style_on_issen)
	if player.has_signal("issen_chain"):
		player.connect("issen_chain", _style_on_issen_chain)
	if player.has_signal("weapon_switched"):
		player.connect("weapon_switched", _style_on_weapon_switched)

func _style_bind_enemy(enemy: Node) -> void:
	if enemy.has_signal("hit_taken") and not enemy.is_connected("hit_taken", _style_on_hit):
		enemy.connect("hit_taken", _style_on_hit)
	if enemy.has_signal("died") and not enemy.is_connected("died", _style_on_died):
		enemy.connect("died", _style_on_died)

func _style_on_damaged(result: Dictionary) -> void:
	match String(result.get("outcome", "")):
		"hit":
			style_meter.record(&"damage_taken")
		"dodge":
			style_meter.record(&"dodge")
		"perfect_guard":
			style_meter.record(&"perfect_guard")
			mastery.on_perfect_guard()
	stats.observe_style(style_meter.snapshot())

func _style_on_weapon_switched(_slot: int, def: WeaponDef, _cancel: bool) -> void:
	if def != null:
		style_meter.note_weapon_switch(def.id)
		mastery.on_weapon_used(def.id)

func _style_on_issen_chain(_count: int, _kind: String, _target: Node) -> void:
	style_meter.record(&"issen_chain")
	stats.observe_style(style_meter.snapshot())

func _style_on_issen(kind: String, _target: Node) -> void:
	style_meter.record(StringName("issen_" + kind))
	mastery.on_issen()
	stats.on_issen(kind)
	stats.observe_style(style_meter.snapshot())

func _style_on_hit(enemy: Variant, event: Dictionary) -> void:
	var move := String(event.get("style_event", ""))
	# Issen strikes score through issen_performed; burn/shatter ticks are not player moves.
	if move.begins_with("issen") or EnemyStatus.is_status_damage(move):
		return
	var target := &""
	if enemy is Object and is_instance_valid(enemy):
		target = StringName(str((enemy as Object).get_instance_id()))
	style_meter.record(&"hit", StringName(move), target)
	mastery.on_hit(move)
	stats.observe_style(style_meter.snapshot())

func _style_on_died(_enemy: Variant = null) -> void:
	style_meter.record(&"kill")
	stats.observe_style(style_meter.snapshot())
