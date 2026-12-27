extends Node
## AudioDirector (autoload "AudioDirector"): all sound effects + the requiem score.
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
##   AudioDirector.request_layers("calm"|"battle"|"elite"|"boss")  combat intensity: rises at once, falls after a hold
##   AudioDirector.play_counts / play_log          what was triggered (used by tests)

const SFX_DIR := "res://game/audio/sfx/"
const BossContact := preload("res://game/campaign/feedback/boss_contact.gd")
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
	"swing_light": {"bank": ["swing_light_1", "swing_light_2", "swing_light_3", "swing_light_4"], "db": -6.0, "pitch": 0.07, "voices": 2, "gap": 60},
	"swing_heavy": {"bank": ["swing_heavy_1", "swing_heavy_2", "swing_heavy_3"], "db": -3.0, "pitch": 0.05, "voices": 2, "gap": 80},
	"swing_finish": {"bank": ["swing_finish_1", "swing_finish_2"], "db": -2.0, "pitch": 0.04, "voices": 2, "gap": 80},
	"hit_flesh_light": {"bank": ["hit_flesh_light_1", "hit_flesh_light_2", "hit_flesh_light_3", "hit_flesh_light_4"], "db": -5.0, "pitch": 0.08, "voices": 3, "gap": 30},
	"hit_flesh_heavy": {"bank": ["hit_flesh_heavy_1", "hit_flesh_heavy_2", "hit_flesh_heavy_3"], "db": -2.0, "pitch": 0.06, "voices": 2, "gap": 50, "duck": [3.0, 0.12, 0.5]},
	"hit_armor": {"bank": ["hit_armor_1", "hit_armor_2", "hit_armor_3"], "db": -5.0, "pitch": 0.06, "voices": 2, "gap": 40},
	"hit_armor_heavy": {"bank": ["hit_armor_heavy_1", "hit_armor_heavy_2"], "db": -3.0, "pitch": 0.05, "voices": 2, "gap": 60},
	"hit_armored_clank": {"bank": ["hit_armored_clank_1", "hit_armored_clank_2"], "db": -4.0, "pitch": 0.05, "voices": 2, "gap": 40},
	"perfect_guard": {"bank": ["perfect_guard"], "db": -1.0, "pitch": 0.01, "voices": 1, "gap": 120, "duck": [6.0, 0.35, 1.0]},
	"guard_block": {"bank": ["guard_block_1", "guard_block_2", "guard_block_3"], "db": -3.0, "pitch": 0.06, "voices": 2, "gap": 60},
	"dodge": {"bank": ["dodge_1", "dodge_2", "dodge_3"], "db": -8.0, "pitch": 0.06, "voices": 2, "gap": 80},
	"bow_shot": {"bank": ["bow_shot_1", "bow_shot_2"], "db": -5.0, "pitch": 0.06, "voices": 2, "gap": 60},
	"bow_draw": {"bank": ["bow_draw"], "db": -7.0, "pitch": 0.05, "voices": 1, "gap": 150},
	"whip": {"bank": ["whip_1", "whip_2"], "db": -4.0, "pitch": 0.07, "voices": 2, "gap": 60},
	"dash": {"bank": ["dash"], "db": -5.0, "pitch": 0.05, "voices": 1, "gap": 100},
	"issen_draw": {"bank": ["issen_draw"], "db": -3.0, "pitch": 0.02, "voices": 1, "gap": 150, "duck": [4.0, 0.25, 0.6]},
	"issen_ring": {"bank": ["issen_ring"], "db": -1.0, "pitch": 0.01, "voices": 1, "gap": 150, "duck": [9.0, 0.5, 1.4]},
	"windup_cue": {"bank": ["windup_cue"], "db": -11.0, "pitch": 0.1, "voices": 2, "gap": 120},
	"unblockable_cue": {"bank": ["unblockable_cue"], "db": 0.0, "pitch": 0.0, "voices": 1, "gap": 300, "duck": [5.0, 0.9, 0.8]},
	"unblockable_ping": {"bank": ["unblockable_ping"], "db": -3.0, "pitch": 0.0, "voices": 1, "gap": 200},
	"posture_break": {"bank": ["posture_break"], "db": -1.0, "pitch": 0.02, "voices": 1, "gap": 300, "duck": [6.0, 0.4, 1.4]},
	"enemy_death": {"bank": ["enemy_death_1", "enemy_death_2", "enemy_death_3"], "db": -5.0, "pitch": 0.1, "voices": 3, "gap": 60},
	"player_hurt": {"bank": ["player_hurt_1", "player_hurt_2", "player_hurt_3"], "db": -3.0, "pitch": 0.04, "voices": 1, "gap": 150, "duck": [4.0, 0.2, 0.8]},
	"player_death": {"bank": ["player_death"], "db": -1.0, "pitch": 0.0, "voices": 1, "gap": 500},
	"footstep": {"bank": ["footstep_1", "footstep_2", "footstep_3", "footstep_4", "footstep_5", "footstep_6"], "db": -13.0, "pitch": 0.1, "voices": 3, "gap": 100},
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

## Whole tracks (music/<name>.ogg, all about the same loudness) and their level on the Music bus.
const TRACKS := {
	"menu": -6.0, "calm": -6.0, "battle": -7.0, "elite": -6.0,
	"boss_varkhan": -5.0, "boss_kagari": -6.0, "boss_morthis": -5.0,
}
const THEMES := {
	"menu": ["menu"],
	"combat": ["calm", "battle", "elite", "boss_varkhan", "boss_kagari", "boss_morthis"],
	"ending": ["calm"],
}
## Combat modes from quiet to loud. A louder one takes over at once, a quieter one only after it has held.
const LAYERS := ["calm", "battle", "elite", "boss"]
const SILENT_DB := -80.0
const RELEASE_MS := 6000
const RISE_FADE := 1.6
const FALL_FADE := 4.0
## Boss scripts that carry no campaign_boss_id meta -> the boss's track.
const BOSS_SCRIPTS := {"kagari_demon.gd": "kagari", "morthis.gd": "morthis"}
# Intentional aliases of existing credited game tracks, never new licensed music.
# A semantic late-region ID is not the claim of a separately composed soundtrack.
const BOSS_TRACKS := {
	"varkhan":"boss_varkhan","kagari":"boss_kagari","morthis":"boss_morthis",
	"bragor":"boss_varkhan","nerissa":"boss_kagari","gharoth":"boss_morthis",
	"nocthar":"boss_morthis","azrakar":"boss_varkhan","malachar":"boss_kagari",
}

var play_counts: Dictionary = {}
var play_log: Array[String] = []
const PLAY_LOG_LIMIT := 96
var theme := ""
var layer_mode := ""
## Semantic identity of the current authored enemy, not necessarily a unique asset.
var boss_id := "varkhan"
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
var _tracks: Dictionary = {}
var _track_tween: Dictionary = {}
## 0..1 fade position of each track, and where a faded-out track resumes.
var _track_level: Dictionary = {}
var _resume: Dictionary = {}
var current_track := ""
var _sting: AudioStreamPlayer
var _duck_tween: Tween
var _scene: Node
var _campaign_ending := false
var _pending_mode := ""
var _pending_since := 0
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
	players.append_array(_tracks.values())
	for player in players:
		player.stop()
		player.stream = null
	OS.delay_msec(EXIT_DRAIN_MS)

func _preload_all() -> void:
	for key in SFX:
		for base in SFX[key]["bank"]:
			_load_stream(SFX_DIR + String(base) + ".wav")
	for key in ["sting_death", "sting_clear"]:
		_load_stream(MUSIC_DIR + key + ".ogg")
	# Ogg streams keep the compressed file and decode while playing.
	for track in TRACKS:
		_load_stream(MUSIC_DIR + String(track) + ".ogg", true)

func _load_stream(path: String, looped: bool = false) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null:
		push_warning("AudioDirector: missing audio %s (run the Godot import)" % path)
	elif looped and stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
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
	if not opts.get("skip_gap", false) and now - int(_last_play.get(sfx_name, -100000)) < int(def["gap"]):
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
	if _campaign_ending: return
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
	current_track = ""
	_pending_mode = ""
	_resume.clear()
	var keep: Array = THEMES.get(new_theme, [])
	for track in _tracks:
		if not keep.has(track):
			_fade_track(track, 0.0, fade)
	if THEMES.has(new_theme):
		request_layers("menu" if new_theme == "menu" else "calm", true, fade)

## The shared earned-ending presentation enters the SAME music state on
## live combat completion and on cold resume from title. Reuse only game assets.
func begin_campaign_ending() -> void:
	if theme == "ending" and _campaign_ending: return
	_campaign_ending = true
	if _sting != null: _sting.stop()
	for voice: AudioStreamPlayer in _pool: voice.stop()
	if _duck_tween != null and _duck_tween.is_valid(): _duck_tween.kill()
	var effect := AshAudioMixer.duck_effect()
	if effect != null: effect.volume_db = 0.0
	_lowpass = AshAudioMixer.LOWPASS_OPEN
	AshAudioMixer.set_music_lowpass(_lowpass)
	_delayed.clear()
	set_theme("ending",0.65)
	var player: AudioStreamPlayer = _tracks.get("calm")
	if player != null:
		# Both paths begin at the same cue origin, not a menu/arena playhead.
		_set_track_level(0.0,"calm")
		player.play(0.0)
		_fade_track("calm",1.0,0.65)

## Quiet final apple plate: force silence even if a previous crossfade still
## has a fading track. This affects the ending only, never combat or Lab audio.
func quiet_campaign_ending(fade: float = 0.5) -> void:
	_campaign_ending = true
	if fade <= 0.0:
		for voice: AudioStreamPlayer in _pool: voice.stop()
	if _sting != null: _sting.stop()
	_delayed.clear()
	set_theme("",fade)
	if fade <= 0.0:
		for id: String in _tracks:
			var tween: Tween = _track_tween.get(id)
			if tween != null and tween.is_valid(): tween.kill()
			_set_track_level(0.0,id)
			(_tracks[id] as AudioStreamPlayer).stop()

## Combat intensity of the running theme. The same request every frame is fine.
func request_layers(mode: String, immediate: bool = false, fade: float = -1.0) -> void:
	if not THEMES.has(theme) or not (mode == "menu" or LAYERS.has(mode)) or (theme == "ending" and mode != "calm"):
		return
	if mode == layer_mode and not immediate:
		_pending_mode = ""
		if _track_of(mode) != current_track:  # another boss
			_apply_layers(mode)
		return
	if immediate or LAYERS.find(mode) > LAYERS.find(layer_mode):
		_apply_layers(mode, fade)
	elif mode != _pending_mode:
		_pending_mode = mode
		_pending_since = Time.get_ticks_msec()

func _track_of(mode: String) -> String:
	return String(BOSS_TRACKS.get(boss_id,"boss_varkhan")) if mode == "boss" else mode

func _apply_layers(mode: String, fade: float = -1.0) -> void:
	var rising := LAYERS.find(mode) > LAYERS.find(layer_mode)
	layer_mode = mode
	_pending_mode = ""
	var track := _track_of(mode)
	if track == current_track:
		return
	var duration := fade if fade >= 0.0 else (RISE_FADE if rising else FALL_FADE)
	if current_track != "":
		_fade_track(current_track, 0.0, duration)
	current_track = track
	var player := _track_player(track)
	if player == null:
		return
	if not player.playing:
		_set_track_level(0.0, track)
		# A boss theme starts from its opening; the others carry on where they were left.
		player.play(0.0 if mode == "boss" else float(_resume.get(track, 0.0)))
	_fade_track(track, 1.0, duration)

func _track_player(track: String) -> AudioStreamPlayer:
	if _tracks.has(track):
		return _tracks[track]
	var stream := _streams.get(MUSIC_DIR + track + ".ogg") as AudioStream
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = AshAudioMixer.MUSIC
	p.volume_db = SILENT_DB
	add_child(p)
	_tracks[track] = p
	return p

## Equal-power curve, so two tracks crossing keep about the same loudness.
func _set_track_level(level: float, track: String) -> void:
	_track_level[track] = level
	var player: AudioStreamPlayer = _tracks[track]
	player.volume_db = maxf(SILENT_DB, float(TRACKS[track]) + linear_to_db(sin(level * PI * 0.5)))

func _fade_track(track: String, to: float, duration: float) -> void:
	var player: AudioStreamPlayer = _tracks.get(track)
	if player == null or not player.playing:
		return
	var old: Tween = _track_tween.get(track)
	if old != null and old.is_valid():
		old.kill()
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(_set_track_level.bind(track), float(_track_level.get(track, 0.0)), to, maxf(duration, 0.01))
	if to <= 0.0:
		tw.tween_callback(func() -> void:
			_resume[track] = player.get_playback_position()
			player.stop())
	_track_tween[track] = tw

func _tick_music() -> void:
	if _pending_mode != "" and Time.get_ticks_msec() - _pending_since >= RELEASE_MS:
		_apply_layers(_pending_mode)

func play_sting(sting_name: String, db: float = -3.0) -> void:
	var stream := _streams.get(MUSIC_DIR + sting_name + ".ogg") as AudioStream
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
	if not _campaign_ending: _update_slowmo_filter(delta)
	_tick_music()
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
	if arena_kind == "arena" and not _campaign_ending:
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
		_campaign_ending = false
		arena = scene
		arena_kind = "arena"
		_last_wave = 0
		_prev_enemy_count = 0
		if layer_mode == "boss":
			request_layers("calm", true)
		set_theme("combat")
	elif script != null and script.resource_path.ends_with("main_menu.gd"):
		_campaign_ending = false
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
	var route: Variant = arena.get("_campaign_route")
	var campaign_boss := ""
	if route != null and route.has_method("music_boss_id"):
		campaign_boss = String(route.music_boss_id())
	if not campaign_boss.is_empty() and BOSS_TRACKS.has(campaign_boss):
		boss_id = campaign_boss
		mode = "boss"
	elif not enemies.is_empty():
		mode = "battle"
		for e in enemies:
			if not is_instance_valid(e) or not (e as Object).has_method("is_dead") or bool(e.is_dead()):
				continue
			var boss := _boss_of(e)
			if boss != "":
				boss_id = boss
				mode = "boss"
				break
			if (e as Object).has_method("is_broken"):
				mode = "elite"
	if mode != "boss" and enemies.is_empty() and _prev_enemy_count > 0 and not bool(arena.get("training")) and _scene_time > 1.0:
		play_sting("sting_clear")
		duck(5.0, 2.5, 1.5)
	_prev_enemy_count = enemies.size()
	request_layers(mode)

## "" for an ordinary enemy, else whose theme this enemy brings.
func _boss_of(e: Object) -> String:
	if e.has_meta(&"campaign_boss_id"):
		var id := String(e.get_meta(&"campaign_boss_id"))
		return id if TRACKS.has("boss_" + id) else "varkhan"
	var script := e.get_script() as Script
	return String(BOSS_SCRIPTS.get(script.resource_path.get_file(), "")) if script != null else ""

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
	elif action_id.begins_with("bow_"):
		if action_id.ends_with("_draw"):
			play("bow_draw")
		else:
			play_delayed("bow_shot", 0.08)
	elif action_id.begins_with("chain_whip_"):
		play_delayed("whip", 0.05)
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
	bind_hit_source(e)
	if e.has_signal("attack_telegraphed") and not e.is_connected("attack_telegraphed", _on_enemy_telegraph):
		e.connect("attack_telegraphed", _on_enemy_telegraph)
	if e.has_method("is_broken"):
		play("elite_arrival")

func bind_hit_source(source: Node) -> void:
	if source.has_signal("hit_taken") and not source.is_connected("hit_taken", _on_enemy_hit):
		source.connect("hit_taken", _on_enemy_hit)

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
	var heavy := style.contains("heavy") or style.contains("dash") or style.contains("issen") or style.contains("finish")
	if event is Dictionary and event.get(BossContact.MARKER, false):
		# Each marked receipt already represents one paid contact. Voice caps
		# still apply when several accepted hits are drained in the same frame.
		play("hit_armor_heavy" if heavy or style.contains("slam") else "hit_armor", {"skip_gap": true})
		return
	var elite := enemy is Node and (enemy as Node).has_method("is_broken")
	var armor_flash := 0.0
	if enemy is Object:
		var raw: Variant = (enemy as Object).get("_armor_flash")
		armor_flash = float(raw) if raw != null else 0.0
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
