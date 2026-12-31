extends RefCounted
## Wave director of the playtest arena: which enemies come when. Endless and Training spawn from a wave formula
## (`start_next_wave`), the Combat Lab plays the authored encounter through the AshEncounterRunner (`advance`). The arena
## stays the composition root and keeps the state (`wave`, `_wave_timer`, `runner`, scenes); this reads and writes it
## through the arena reference and spawns through the arena's `_spawn_grunt`.

const MAX_ENEMIES := 5
## Every third wave brings an elite plus a lighter grunt escort.
const ELITE_EVERY := 3

var _arena

func _init(arena: Node) -> void:
	_arena = arena

## One tick of wave progress after the clock advanced (not called in the tutorial, which spawns its own targets).
func advance(delta: float) -> void:
	var runner: AshEncounterRunner = _arena.runner
	var grunts: Array = _arena.grunts
	if runner != null:
		for kind in runner.advance(delta, grunts.size()):
			_arena._spawn_grunt(scene_for(kind))
		return
	if grunts.is_empty():
		_arena._wave_timer -= delta
		if _arena._wave_timer <= 0.0:
			start_next_wave()

func start_next_wave() -> void:
	if _arena.training:
		_arena.wave = 1
		_arena._spawn_grunt()
		return
	_arena.wave += 1
	var wave: int = _arena.wave
	_begin_wave(wave, "WAVE %d" % wave)
	var grunt_count := mini(wave, MAX_ENEMIES)
	var vow_first := VowRun.first_elite_wave()  # Early Elite Vow: the first elite arrives in this wave
	if (wave % ELITE_EVERY == 0 or (vow_first > 0 and wave == vow_first)) and _arena._elite_scene != null:
		_flash("WAVE %d — ELITE" % wave)
		_arena._spawn_grunt(_arena._elite_scene)
		grunt_count = maxi(grunt_count - 2, 0)
	# Endless: some grunt slots go to newer kinds. Waves 1-6 keep the formula's number of spawns; an act's opening
	# wave may field fewer.
	var variety: EndlessVariety = _arena._variety
	var newer: Array[StringName] = []
	if variety != null:
		grunt_count = variety.bodies_for(wave, grunt_count)
		newer = variety.kinds_for(wave, grunt_count)
	for i in grunt_count - newer.size():
		_arena._spawn_grunt()
	for kind in newer:
		_arena._spawn_grunt(scene_for(kind))

## Authored encounter: a wave begins (`index` is zero based).
func on_runner_wave_started(index: int, title: String) -> void:
	_arena.wave = index + 1
	_begin_wave(_arena.wave, title)
	_spawn_vow_elite(index)

## Enemy kind -> scene. A scene that is missing or not loaded in this mode falls back to the grunt.
func scene_for(kind: StringName) -> PackedScene:
	var scene: PackedScene = null
	match kind:
		&"caster":
			scene = _arena._caster_scene
		&"elite":
			scene = _arena._elite_scene
		_:
			var encounter: AshEncounterDef = _arena.encounter
			if encounter != null:
				scene = encounter.scenes.get(kind)
			var variety: EndlessVariety = _arena._variety
			if variety != null:
				scene = variety.scenes.get(kind, variety.endless_scenes.get(kind))
	return scene if scene != null else _arena._grunt_scene

## Early Elite Vow: the wave named by the Vow gets an elite unless the authored wave already has one.
func _spawn_vow_elite(index: int) -> void:
	if _arena._elite_scene == null or VowRun.first_elite_wave() != index + 1:
		return
	for group in _arena.encounter.waves[index].groups:
		if group.kind == &"elite":
			return
	_arena._spawn_grunt(_arena._elite_scene)

## Re-arms the once-per-wave skill rules, tells the enemy director the wave and shows the banner.
func _begin_wave(wave: int, banner: String) -> void:
	var player: Node = _arena.player
	if player != null and player.has_method("begin_wave"):
		player.begin_wave()
	if _arena.souls != null:
		_arena.souls.begin_wave()
	var director: Node = _arena.director
	if director != null and director.has_method("set_wave"):
		director.set_wave(wave)
	_flash(banner)

func _flash(text: String) -> void:
	var hud: Node = _arena.hud
	if hud != null and hud.has_method("flash"):
		hud.flash(text)
