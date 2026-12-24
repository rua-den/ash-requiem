extends Node
## AudioDirector (autoload "AudioDirector"): all sound effects + the generative requiem score.
##
## It touches no gameplay file. It watches the running scene from outside: connects to the
## player/enemy signals that exist and polls cheap state labels where no signal exists.
## Every hook is optional (has_signal / has_method / get checks), so a missing hook only
## means a missing sound, never an error.
##
## Public API (for other code / UI):
##   AudioDirector.play("hit_flesh_heavy")        one-shot SFX by logical name (see SFX table)
##   AudioDirector.duck(6.0, 0.4, 1.0)            dip the music (db, hold s, release s)
##   AudioDirector.set_theme("menu"|"combat"|"") music theme (crossfades)
##   AudioDirector.request_layers("calm"|"battle"|"elite")  combat intensity (beat-quantised)
##   AudioDirector.play_counts / play_log          what was triggered (used by tests)

const SFX_DIR := "res://game/audio/sfx/"
const MUSIC_DIR := "res://game/audio/music/"
const POOL_SIZE := 20
const FOOTSTEP_STRIDE := 1.25
const FOOTSTEP_MIN_SPEED := 0.6
const HOVER_QUIET_MS := 450
## Long enough for the mix thread to drop the stopped voices before the engine counts live resources.
const EXIT_DRAIN_MS := 100

## bank: wav basenames; db: base volume; pitch: random +-fraction; voices: max concurrent;
## gap: min ms between triggers; bus; duck: [db, hold_s, release_s]
const SFX := {
	"swing_light": {"bank": ["swing_light_1", "swing_light_2", "swing_light_3"], "db": -6.0, "pitch": 0.07, "voices": 2, "gap": 60},
	"swing_heavy": {"bank": ["swing_heavy"], "db": -3.0, "pitch": 0.05, "voices": 2, "gap": 80},
	"swing_finish": {"bank": ["swing_finish"], "db": -2.0, "pitch": 0.04, "voices": 2, "gap": 80},
	"hit_flesh_light": {"bank": ["hit_flesh_light_1", "hit_flesh_light_2", "hit_flesh_light_3"], "db": -5.0, "pitch": 0.08, "voices": 3, "gap": 30},
	"hit_flesh_heavy": {"bank": ["hit_flesh_heavy_1", "hit_flesh_heavy_2"], "db": -2.0, "pitch": 0.06, "voices": 2, "gap": 50, "duck": [3.0, 0.12, 0.5]},
	"hit_armor": {"bank": ["hit_armor_1", "hit_armor_2"], "db": -5.0, "pitch": 0.06, "voices": 2, "gap": 40},
	"hit_armor_heavy": {"bank": ["hit_armor_heavy"], "db": -3.0, "pitch": 0.05, "voices": 2, "gap": 60},
	"hit_armored_clank": {"bank": ["hit_armored_clank"], "db": -4.0, "pitch": 0.05, "voices": 2, "gap": 40},
	"perfect_guard": {"bank": ["perfect_guard"], "db": -1.0, "pitch": 0.01, "voices": 1, "gap": 120, "duck": [6.0, 0.35, 1.0]},
	"guard_block": {"bank": ["guard_block_1", "guard_block_2"], "db": -3.0, "pitch": 0.06, "voices": 2, "gap": 60},
	"dodge": {"bank": ["dodge"], "db": -8.0, "pitch": 0.06, "voices": 2, "gap": 80},
	"dash": {"bank": ["dash"], "db": -5.0, "pitch": 0.05, "voices": 1, "gap": 100},
	"issen_draw": {"bank": ["issen_draw"], "db": -3.0, "pitch": 0.02, "voices": 1, "gap": 150, "duck": [4.0, 0.25, 0.6]},
	"issen_ring": {"bank": ["issen_ring"], "db": -1.0, "pitch": 0.01, "voices": 1, "gap": 150, "duck": [9.0, 0.5, 1.4]},
	"windup_cue": {"bank": ["windup_cue"], "db": -11.0, "pitch": 0.1, "voices": 2, "gap": 120},
	"unblockable_cue": {"bank": ["unblockable_cue"], "db": 0.0, "pitch": 0.0, "voices": 1, "gap": 300, "duck": [5.0, 0.9, 0.8]},
	"unblockable_ping": {"bank": ["unblockable_ping"], "db": -3.0, "pitch": 0.0, "voices": 1, "gap": 200},
	"posture_break": {"bank": ["posture_break"], "db": -1.0, "pitch": 0.02, "voices": 1, "gap": 300, "duck": [6.0, 0.4, 1.4]},
	"enemy_death": {"bank": ["enemy_death_1", "enemy_death_2"], "db": -5.0, "pitch": 0.1, "voices": 3, "gap": 60},
	"player_hurt": {"bank": ["player_hurt"], "db": -3.0, "pitch": 0.04, "voices": 1, "gap": 150, "duck": [4.0, 0.2, 0.8]},
	"player_death": {"bank": ["player_death"], "db": -1.0, "pitch": 0.0, "voices": 1, "gap": 500},
	"footstep": {"bank": ["footstep_1", "footstep_2", "footstep_3", "footstep_4"], "db": -13.0, "pitch": 0.1, "voices": 3, "gap": 100},
	"wave_start": {"bank": ["wave_start"], "db": -2.0, "pitch": 0.02, "voices": 1, "gap": 400, "duck": [4.0, 0.5, 1.0]},
	"elite_arrival": {"bank": ["elite_arrival"], "db": -1.0, "pitch": 0.0, "voices": 1, "gap": 500, "duck": [6.0, 1.2, 1.5]},
	"thread_cut": {"bank": ["thread_cut"], "db": -3.0, "pitch": 0.06, "voices": 3, "gap": 60},
	"thread_rise": {"bank": ["thread_rise"], "db": -7.0, "pitch": 0.08, "voices": 2, "gap": 150},
	"morthis_tell": {"bank": ["morthis_tell"], "db": -3.0, "pitch": 0.0, "voices": 1, "gap": 200, "duck": [4.0, 0.4, 0.6]},
	"morthis_toll": {"bank": ["morthis_toll"], "db": -1.0, "pitch": 0.0, "voices": 1, "gap": 400, "duck": [6.0, 0.5, 1.2]},
	"kagari_still": {"bank": ["kagari_still"], "db": -4.0, "pitch": 0.0, "voices": 1, "gap": 200, "duck": [3.0, 0.3, 0.8]},
	"ui_hover": {"bank": ["ui_hover"], "db": -9.0, "pitch": 0.05, "voices": 2, "gap": 45, "bus": "UI"},
	"ui_confirm": {"bank": ["ui_confirm"], "db": -6.0, "pitch": 0.03, "voices": 2, "gap": 80, "bus": "UI"},
	"ui_back": {"bank": ["ui_back"], "db": -7.0, "pitch": 0.03, "voices": 2, "gap": 80, "bus": "UI"},
	"dodge_empty": {"bank": ["dodge_empty"], "db": -9.0, "pitch": 0.03, "voices": 1, "gap": 120, "bus": "UI"},
}

## theme -> beat length + stems (name -> base db). All stems of a theme share one length.
const THEMES := {
	"menu": {"beat": 60.0 / 54.0, "stems": {"menu_ambience": -8.0, "menu_melody": -4.0}},
	"combat": {"beat": 0.6, "stems": {"combat_drone": -8.0, "combat_taiko": -7.0, "combat_shamisen": -9.0, "combat_elite": -8.0}},
}
const LAYERS := {
	"menu": {"menu_ambience": 1.0, "menu_melody": 1.0},
	"calm": {"combat_drone": 1.0, "combat_shamisen": 0.3, "combat_taiko": 0.0, "combat_elite": 0.0},
	"battle": {"combat_drone": 0.8, "combat_shamisen": 1.0, "combat_taiko": 1.0, "combat_elite": 0.0},
	"elite": {"combat_drone": 0.8, "combat_shamisen": 1.0, "combat_taiko": 1.0, "combat_elite": 1.0},
}
const SILENT_DB := -80.0

var play_counts: Dictionary = {}
var play_log: Array[String] = []
const PLAY_LOG_LIMIT := 96
var theme := ""
var layer_mode := ""
var bound_player: Node = null
var arena: Node = null
var arena_kind := ""

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_name: Dictionary = {}
var _pool_start: Dictionary = {}
var _last_play: Dictionary = {}
var _last_bank: Dictionary = {}
var _delayed: Array = []
var _stems: Dictionary = {}
var _stem_tween: Dictionary = {}
var _sting: AudioStreamPlayer
var _duck_tween: Tween
var _scene: Node
var _pending_mode := ""
var _pending_since := 0
var _last_beat := -1
var _lowpass := AshAudioMixer.LOWPASS_OPEN
var _enemies: Dictionary = {}
var _last_wave := 0
var _prev_label := ""
var _prev_runner_instance := -1
var _step_dist := 0.0
var _prev_enemy_count := 0
var _scene_time := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AshAudioMixer.ensure_buses()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = AshAudioMixer.SFX
		add_child(p)
		_pool.append(p)
	_sting = AudioStreamPlayer.new()
	_sting.bus = AshAudioMixer.MUSIC
	add_child(_sting)
	_preload_all()
	get_tree().node_added.connect(_on_node_added)

## Autoloads leave the tree only at quit. Leaving it merely pauses a player, so the playing streams would
## still be held by the audio server when the engine checks for resources in use.
func _exit_tree() -> void:
	var players: Array[AudioStreamPlayer] = _pool.duplicate()
	players.append(_sting)
	players.append_array(_stems.values())
	for player in players:
		player.stop()
		player.stream = null
	OS.delay_msec(EXIT_DRAIN_MS)

func _preload_all() -> void:
	for key in SFX:
		for base in SFX[key]["bank"]:
			_load_stream(SFX_DIR + String(base) + ".wav")
	for key in ["sting_death", "sting_clear"]:
		_load_stream(MUSIC_DIR + key + ".wav")
	for th in THEMES:
		for stem in THEMES[th]["stems"]:
			_load_stream(MUSIC_DIR + String(stem) + ".wav", true)

func _load_stream(path: String, looped: bool = false) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null:
		push_warning("AudioDirector: missing audio %s (run the Godot import)" % path)
	elif looped and stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var frames := int(round(wav.get_length() * float(wav.mix_rate)))
		if wav.format == AudioStreamWAV.FORMAT_16_BITS:
			frames = wav.data.size() / (4 if wav.stereo else 2)
		wav.loop_end = frames
	_streams[path] = stream
	return stream

func loaded_stream_count() -> int:
	var n := 0
	for k in _streams:
		if _streams[k] != null:
			n += 1
	return n

func missing_stream_count() -> int:
	return _streams.size() - loaded_stream_count()

# ------------------------------------------------------------------ SFX

func play(sfx_name: String, opts: Dictionary = {}) -> AudioStreamPlayer:
	var def: Variant = SFX.get(sfx_name)
	if def == null:
		return null
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(sfx_name, -100000)) < int(def["gap"]):
		return null
	var bank: Array = def["bank"]
	var pick := String(bank[randi() % bank.size()])
	if bank.size() > 1 and pick == _last_bank.get(sfx_name, ""):
		pick = String(bank[(bank.find(pick) + 1) % bank.size()])
	var stream := _streams.get(SFX_DIR + pick + ".wav") as AudioStream
	if stream == null:
		return null
	var player := _acquire(sfx_name, int(def["voices"]))
	if player == null:
		return null
	_last_play[sfx_name] = now
	_last_bank[sfx_name] = pick
	player.stream = stream
	player.bus = StringName(def.get("bus", "SFX"))
	var var_pitch := float(def["pitch"])
	player.pitch_scale = float(opts.get("pitch", 1.0)) * randf_range(1.0 - var_pitch, 1.0 + var_pitch)
	player.volume_db = float(def["db"]) + float(opts.get("db", 0.0)) + randf_range(-1.0, 1.0)
	player.play()
	_pool_name[player] = sfx_name
	_pool_start[player] = now
	play_counts[sfx_name] = int(play_counts.get(sfx_name, 0)) + 1
	_log_play(sfx_name)
	if def.has("duck") and not opts.get("no_duck", false):
		var d: Array = def["duck"]
		duck(float(d[0]), float(d[1]), float(d[2]))
	return player

func play_delayed(sfx_name: String, delay: float, opts: Dictionary = {}) -> void:
	if delay <= 0.0:
		play(sfx_name, opts)
		return
	_delayed.append({"at": Time.get_ticks_msec() + int(delay * 1000.0), "name": sfx_name, "opts": opts})

## Free player, else steal: oldest of the same sound when it is at its voice cap, else oldest overall.
func _acquire(sfx_name: String, max_voices: int) -> AudioStreamPlayer:
	var same: Array[AudioStreamPlayer] = []
	var free: AudioStreamPlayer = null
	var oldest: AudioStreamPlayer = null
	for p in _pool:
		if not p.playing:
			if free == null:
				free = p
			continue
		if _pool_name.get(p) == sfx_name:
			same.append(p)
		if oldest == null or int(_pool_start.get(p, 0)) < int(_pool_start.get(oldest, 0)):
			oldest = p
	if same.size() >= max_voices:
		var victim := same[0]
		for p in same:
			if int(_pool_start.get(p, 0)) < int(_pool_start.get(victim, 0)):
				victim = p
		victim.stop()
		return victim
	return free if free != null else oldest

func playing_voices() -> int:
	var n := 0
	for p in _pool:
		if p.playing:
			n += 1
	return n

# ------------------------------------------------------------------ mix

func duck(amount_db: float, hold: float, release: float) -> void:
	var fx := AshAudioMixer.duck_effect()
	if fx == null:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween().set_ignore_time_scale(true)
	var target := -absf(amount_db)
	var attack := 0.04
	_duck_tween.tween_property(fx, "volume_db", minf(target, fx.volume_db), attack)
	_duck_tween.tween_interval(hold)
	_duck_tween.tween_property(fx, "volume_db", 0.0, release).set_trans(Tween.TRANS_SINE)

func _update_slowmo_filter(delta: float) -> void:
	var target := AshAudioMixer.LOWPASS_SLOWMO if Engine.time_scale < 0.9 else AshAudioMixer.LOWPASS_OPEN
	if is_equal_approx(target, _lowpass):
		return
	var real_delta := delta / maxf(Engine.time_scale, 0.05)
	var k := clampf(real_delta * 12.0, 0.0, 1.0)
	_lowpass = exp(lerpf(log(_lowpass), log(target), k))
	if absf(log(_lowpass) - log(target)) < 0.02:
		_lowpass = target
	AshAudioMixer.set_music_lowpass(_lowpass)

# ------------------------------------------------------------------ music

func set_theme(new_theme: String, fade: float = 1.6) -> void:
	if new_theme == theme:
		return
	theme = new_theme
	layer_mode = ""
	_pending_mode = ""
	var keep: Dictionary = THEMES[new_theme]["stems"] if THEMES.has(new_theme) else {}
	for stem in _stems.keys():
		if not keep.has(stem):
			_fade_stem(stem, SILENT_DB, fade, true)
	if not THEMES.has(new_theme):
		return
	for stem in keep:
		var player := _stem_player(stem)
		if player == null:
			continue
		_kill_stem_tween(stem)
		player.volume_db = SILENT_DB
		if not player.playing:
			player.play()
	# Start every stem in the same frame so the loops stay phase-locked.
	_last_beat = -1
	request_layers("menu" if new_theme == "menu" else "calm", true, fade)

func _stem_player(stem: String) -> AudioStreamPlayer:
	if _stems.has(stem):
		return _stems[stem]
	var stream := _streams.get(MUSIC_DIR + stem + ".wav") as AudioStream
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = AshAudioMixer.MUSIC
	p.volume_db = SILENT_DB
	add_child(p)
	_stems[stem] = p
	return p

func _kill_stem_tween(stem: String) -> void:
	var tw: Tween = _stem_tween.get(stem)
	if tw != null and tw.is_valid():
		tw.kill()

func _fade_stem(stem: String, to_db: float, duration: float, stop_after: bool) -> void:
	var player: AudioStreamPlayer = _stems.get(stem)
	if player == null:
		return
	_kill_stem_tween(stem)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(player, "volume_db", to_db, maxf(duration, 0.01)).set_trans(Tween.TRANS_SINE)
	if stop_after:
		tw.tween_callback(func() -> void:
			if player.volume_db <= SILENT_DB + 1.0 and not _theme_has_stem(stem):
				player.stop())
	_stem_tween[stem] = tw

func _theme_has_stem(stem: String) -> bool:
	return THEMES.has(theme) and THEMES[theme]["stems"].has(stem)

## Combat intensity. Changes land on the next beat of the running score and fade over two beats.
func request_layers(mode: String, immediate: bool = false, fade: float = -1.0) -> void:
	if not LAYERS.has(mode) or (mode == layer_mode and not immediate):
		return
	if immediate or not _any_stem_playing():
		_apply_layers(mode, fade)
		return
	_pending_mode = mode
	_pending_since = Time.get_ticks_msec()

func _any_stem_playing() -> bool:
	for stem in _stems:
		if (_stems[stem] as AudioStreamPlayer).playing and _theme_has_stem(stem):
			return true
	return false

func _apply_layers(mode: String, fade: float = -1.0) -> void:
	layer_mode = mode
	_pending_mode = ""
	if not THEMES.has(theme):
		return
	var beat := float(THEMES[theme]["beat"])
	var duration := fade if fade >= 0.0 else beat * 2.0
	var levels: Dictionary = LAYERS[mode]
	for stem in THEMES[theme]["stems"]:
		var level := float(levels.get(stem, 0.0))
		var db := SILENT_DB if level <= 0.001 else float(THEMES[theme]["stems"][stem]) + linear_to_db(level)
		_fade_stem(stem, db, duration, false)

func _tick_beats() -> void:
	if _pending_mode == "" or not THEMES.has(theme):
		return
	var ref: AudioStreamPlayer = null
	for stem in THEMES[theme]["stems"]:
		var p: AudioStreamPlayer = _stems.get(stem)
		if p != null and p.playing:
			ref = p
			break
	var failsafe := Time.get_ticks_msec() - _pending_since > 2500
	if ref == null or failsafe:
		_apply_layers(_pending_mode)
		return
	var beat := float(THEMES[theme]["beat"])
	var pos := ref.get_playback_position() + AudioServer.get_time_since_last_mix()
	var idx := int(pos / beat)
	if _last_beat != -1 and idx != _last_beat:
		_apply_layers(_pending_mode)
	_last_beat = idx

func play_sting(sting_name: String, db: float = -3.0) -> void:
	var stream := _streams.get(MUSIC_DIR + sting_name + ".wav") as AudioStream
	if stream == null:
		return
	_sting.stream = stream
	_sting.volume_db = db
	_sting.play()
	play_counts[sting_name] = int(play_counts.get(sting_name, 0)) + 1
	_log_play(sting_name)

## `play_log` keeps only the newest entries: it lives as long as the application.
func _log_play(entry: String) -> void:
	play_log.append(entry)
	while play_log.size() > PLAY_LOG_LIMIT:
		play_log.remove_at(0)

# ------------------------------------------------------------------ frame loop

func _process(delta: float) -> void:
	_update_slowmo_filter(delta)
	_tick_beats()
	if not _delayed.is_empty():
		var now := Time.get_ticks_msec()
		for i in range(_delayed.size() - 1, -1, -1):
			if now >= int(_delayed[i]["at"]):
				var item: Dictionary = _delayed[i]
				_delayed.remove_at(i)
				play(String(item["name"]), item["opts"])
	var scene := get_tree().current_scene
	if scene != _scene:
		_on_scene_changed(scene)
	if scene == null:
		return
	_scene_time += delta
	if arena_kind == "arena":
		_poll_arena(delta)

func _on_scene_changed(scene: Node) -> void:
	_scene = scene
	_scene_time = 0.0
	_unbind_all()
	arena = null
	arena_kind = ""
	if scene == null:
		return
	var script := scene.get_script() as Script
	if scene.get("grunts") is Array and scene.has_method("_start_next_wave"):
		arena = scene
		arena_kind = "arena"
		_last_wave = 0
		_prev_enemy_count = 0
		set_theme("combat")
	elif script != null and script.resource_path.ends_with("main_menu.gd"):
		arena_kind = "menu"
		set_theme("menu")

func _unbind_all() -> void:
	bound_player = null
	_enemies.clear()
	_prev_label = ""
	_prev_runner_instance = -1
	_step_dist = 0.0

# ------------------------------------------------------------------ arena hooks

func _poll_arena(delta: float) -> void:
	var player: Variant = arena.get("player")
	if player is Node and is_instance_valid(player) and player != bound_player:
		_bind_player(player)
	var wave := int(arena.get("wave"))
	if wave > _last_wave:
		_last_wave = wave
		play("wave_start")
	var dead := bool(arena.get("dead"))
	var grunts: Variant = arena.get("grunts")
	var enemies: Array = grunts if grunts is Array else []
	_poll_enemies(enemies)
	if bound_player != null and not dead:
		_poll_player(delta)
	_update_music_mode(enemies, dead)

func _update_music_mode(enemies: Array, dead: bool) -> void:
	if dead:
		return
	var mode := "calm"
	if not enemies.is_empty():
		mode = "battle"
		for e in enemies:
			if is_instance_valid(e) and (e as Object).has_method("is_broken") and not bool(e.is_dead()):
				mode = "elite"
				break
	if enemies.is_empty() and _prev_enemy_count > 0 and not bool(arena.get("training")) and _scene_time > 1.0:
		play_sting("sting_clear")
	_prev_enemy_count = enemies.size()
	request_layers(mode)

func _bind_player(player: Node) -> void:
	bound_player = player
	_prev_label = ""
	_prev_runner_instance = -1
	if player.has_signal("damaged") and not player.is_connected("damaged", _on_player_damaged):
		player.connect("damaged", _on_player_damaged)
	if player.has_signal("died") and not player.is_connected("died", _on_player_died):
		player.connect("died", _on_player_died)
	if player.has_signal("issen_performed") and not player.is_connected("issen_performed", _on_issen_performed):
		player.connect("issen_performed", _on_issen_performed)

func _on_player_damaged(result: Variant = null) -> void:
	if not (result is Dictionary):
		return
	match String(result.get("outcome", "")):
		"hit":
			play("player_hurt")
			play("hit_flesh_light", {"db": -2.0})
		"perfect_guard":
			play("perfect_guard")
		"guard":
			play("guard_block")

func _on_player_died() -> void:
	play("player_death")
	play_sting("sting_death")
	set_theme("", 1.4)
	layer_mode = "dead"

func _on_issen_performed(_kind: Variant = null, _target: Variant = null) -> void:
	play("issen_ring")

func _poll_player(delta: float) -> void:
	var p := bound_player
	if not is_instance_valid(p) or not p.has_method("get_state_label"):
		return
	var label := String(p.get_state_label())
	if label != _prev_label:
		match label:
			"dodge":
				play("dodge")
			"issen":
				play("issen_draw")
		_prev_label = label
	var runner: Variant = p.get("action_runner")
	if runner != null and runner.get("current_action") != null:
		var instance := int(runner.get("instance_id"))
		if instance != _prev_runner_instance:
			_prev_runner_instance = instance
			_on_player_action(String(runner.get("current_action_id")))
	_poll_footsteps(p, label, delta)
	if Input.is_action_just_pressed("dodge") and not get_tree().paused and p.has_method("get_feedback_state"):
		var fb: Variant = p.get_feedback_state()
		if fb is Dictionary and int(fb.get("dodge_charges", 1)) <= 0 and label != "dodge":
			play("dodge_empty")

func _on_player_action(action_id: String) -> void:
	if action_id.contains("dash"):
		play("dash")
	elif action_id.contains("finish"):
		play_delayed("swing_finish", 0.08)
	elif action_id.contains("heavy"):
		play_delayed("swing_heavy", 0.1)
	else:
		play_delayed("swing_light", 0.05)

func _poll_footsteps(p: Node, label: String, delta: float) -> void:
	var motor: Variant = p.get("motor")
	if not (motor is CharacterBody3D) or label != "move":
		_step_dist = minf(_step_dist, FOOTSTEP_STRIDE * 0.5)
		return
	var body := motor as CharacterBody3D
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	if speed < FOOTSTEP_MIN_SPEED or not body.is_on_floor():
		return
	_step_dist += speed * delta
	if _step_dist >= FOOTSTEP_STRIDE:
		_step_dist = fmod(_step_dist, FOOTSTEP_STRIDE)
		play("footstep", {"db": clampf((speed - 5.0) * 0.6, -3.0, 3.0), "pitch": 1.0 + clampf((speed - 5.0) * 0.015, -0.05, 0.08)})

# ------------------------------------------------------------------ enemies

func _poll_enemies(enemies: Array) -> void:
	var alive_ids: Dictionary = {}
	for e in enemies:
		if not is_instance_valid(e):
			continue
		var id: int = (e as Object).get_instance_id()
		alive_ids[id] = true
		if not _enemies.has(id):
			_enemies[id] = {"label": "", "in_cue": false}
			_bind_enemy(e)
		_poll_enemy_state(e, _enemies[id])
	for id in _enemies.keys():
		if not alive_ids.has(id):
			_enemies.erase(id)

func _bind_enemy(e: Node) -> void:
	if e.has_signal("died") and not e.is_connected("died", _on_enemy_died):
		e.connect("died", _on_enemy_died)
	if e.has_signal("hit_taken") and not e.is_connected("hit_taken", _on_enemy_hit):
		e.connect("hit_taken", _on_enemy_hit)
	if e.has_signal("attack_telegraphed") and not e.is_connected("attack_telegraphed", _on_enemy_telegraph):
		e.connect("attack_telegraphed", _on_enemy_telegraph)
	if e.has_method("is_broken"):
		play("elite_arrival")

func _poll_enemy_state(e: Node, st: Dictionary) -> void:
	if not e.has_method("get_state_label"):
		return
	var label := String(e.get_state_label())
	if label != st["label"]:
		if label == "sweep":
			play("unblockable_cue")
		elif label == "broken":
			play("posture_break")
		st["label"] = label
	if label == "sweep" and e.has_method("get_threat"):
		var threat: Variant = e.get_threat()
		var in_cue: bool = threat is Dictionary and bool(threat.get("in_cue", false)) and bool(threat.get("unblockable", false))
		if in_cue and not st["in_cue"]:
			play("unblockable_ping")
		st["in_cue"] = in_cue
	else:
		st["in_cue"] = false

func _on_enemy_died(_enemy: Variant = null) -> void:
	play("enemy_death")

func _on_enemy_telegraph(enemy: Variant = null, _seconds: Variant = null) -> void:
	if enemy is Node and (enemy as Node).has_method("get_state_label") and String(enemy.get_state_label()) == "sweep":
		return  # the unblockable sting owns this one
	play("windup_cue")

func _on_enemy_hit(enemy: Variant = null, event: Variant = null) -> void:
	var style := ""
	if event is Dictionary:
		style = String(event.get("style_event", ""))
	var elite := enemy is Node and (enemy as Node).has_method("is_broken")
	var armor_flash := 0.0
	if enemy is Object:
		var raw: Variant = (enemy as Object).get("_armor_flash")
		armor_flash = float(raw) if raw != null else 0.0
	var heavy := style.contains("heavy") or style.contains("dash") or style.contains("issen") or style.contains("finish")
	if armor_flash > 0.2:
		play("hit_armored_clank")
		return
	play("hit_flesh_heavy" if heavy else "hit_flesh_light")
	if elite:
		play("hit_armor_heavy" if heavy else "hit_armor")

# ------------------------------------------------------------------ UI

func _on_node_added(node: Node) -> void:
	if not (node is BaseButton) or node.has_meta("_ad_bound"):
		return
	node.set_meta("_ad_bound", true)
	node.set_meta("_ad_born", Time.get_ticks_msec())
	var button := node as BaseButton
	button.mouse_entered.connect(_on_button_hover.bind(button))
	button.focus_entered.connect(_on_button_hover.bind(button))
	button.pressed.connect(_on_button_pressed.bind(button))

func _on_button_hover(button: BaseButton) -> void:
	if Time.get_ticks_msec() - int(button.get_meta("_ad_born", 0)) < HOVER_QUIET_MS or button.disabled:
		return
	play("ui_hover")

func _on_button_pressed(button: BaseButton) -> void:
	var text := ""
	if button is Button:
		text = (button as Button).text.to_lower()
	if text.contains("back") or text.contains("close") or text.contains("resume") or text.contains("cancel"):
		play("ui_back")
	else:
		play("ui_confirm")
