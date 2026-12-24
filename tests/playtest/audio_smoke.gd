extends SceneTree
## Audio smoke: streams load, buses exist, director binds the arena player/enemies,
## gameplay events trigger sounds, settings persist, menu music starts. Headless (Dummy driver).

var fails := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if ok:
		print("AUDIO_SMOKE PASS %s" % label)
	else:
		fails += 1
		print("AUDIO_SMOKE FAIL %s" % label)

func _run() -> void:
	var saved_path := InputSettings.config_path
	InputSettings.config_path = "user://audio_smoke.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	var ad := root.get_node_or_null("AudioDirector")
	_check(ad != null, "autoload present")
	if ad == null:
		quit(1)
		return
	await process_frame
	_check(ad.missing_stream_count() == 0, "all streams load (loaded=%d missing=%d)" % [ad.loaded_stream_count(), ad.missing_stream_count()])
	for bus_name in ["Master", "Music", "SFX", "UI"]:
		_check(AudioServer.get_bus_index(bus_name) != -1, "bus " + bus_name)
	# every music track streams from Ogg and loops
	var looping := 0
	for track in ad.TRACKS:
		var ogg := load("res://game/audio/music/%s.ogg" % track) as AudioStreamOggVorbis
		if ogg != null and ogg.loop and ogg.get_length() > 60.0:
			looping += 1
	_check(looping == ad.TRACKS.size(), "music tracks loop (%d of %d)" % [looping, ad.TRACKS.size()])

	# settings
	AudioSettings.set_music(0.35)
	AudioSettings.set_sfx(0.5)
	_check(is_equal_approx(AudioSettings.get_music(), 0.35) and is_equal_approx(AudioSettings.get_sfx(), 0.5), "settings round-trip")
	_check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - linear_to_db(0.35)) < 0.01, "settings applied to bus")
	_check(is_equal_approx(AudioSettings.get_master(), 1.0), "master default")
	AudioSettings.reset_defaults()

	# direct play, variation, polyphony cap
	var p: AudioStreamPlayer = ad.play("hit_flesh_heavy")
	_check(p != null and p.playing and p.stream != null, "play() starts a voice")
	for i in 40:
		ad.play("footstep")
		await create_timer(0.0).timeout
	_check(ad.playing_voices() <= ad.POOL_SIZE, "pool bounded (%d voices)" % ad.playing_voices())
	var gapped: int = ad.play_counts.get("footstep", 0)
	_check(gapped < 40, "min-gap rate limit (%d of 40)" % gapped)

	# menu music
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 4:
		await process_frame
	_check(ad.theme == "menu", "menu theme starts (%s)" % ad.theme)
	_check(ad.current_track == "menu" and (ad._tracks["menu"] as AudioStreamPlayer).playing, "menu track playing")
	var hover_btn: Button = menu.play_button
	hover_btn.set_meta("_ad_born", 0)
	var hover_before: int = ad.play_counts.get("ui_hover", 0)
	hover_btn.focus_entered.emit()
	_check(int(ad.play_counts.get("ui_hover", 0)) == hover_before + 1, "ui hover sound")
	var conf_before: int = ad.play_counts.get("ui_confirm", 0)
	hover_btn.pressed.emit()
	_check(int(ad.play_counts.get("ui_confirm", 0)) == conf_before + 1, "ui confirm sound (button pressed)")
	menu.queue_free()
	current_scene = null
	await process_frame

	# The visible button above now opens Lab practice; this separate audio fixture needs a scored wave.
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.intro_seen = true
	var arena := (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 90:
		await physics_frame
		await process_frame
	_check(ad.arena_kind == "arena" and ad.theme == "combat", "combat theme in arena (%s/%s)" % [ad.arena_kind, ad.theme])
	_check(ad.bound_player == arena.player and arena.player != null, "director bound the player")
	_check(int(ad.play_counts.get("wave_start", 0)) >= 1, "wave_start fired")
	_check(ad.layer_mode == "battle", "battle layers during wave (%s)" % ad.layer_mode)
	_check(ad.current_track == "battle" and (ad._tracks["battle"] as AudioStreamPlayer).playing, "battle track playing (%s)" % ad.current_track)

	var player: Node = arena.player
	var n_hurt: int = ad.play_counts.get("player_hurt", 0)
	player.receive_enemy_attack({"damage": 1.0, "attacker_position": Vector3(5, 0, 5), "attacker_id": 1})
	_check(int(ad.play_counts.get("player_hurt", 0)) == n_hurt + 1, "player hurt on hit")
	# enemy signals
	OS.delay_msec(80)  # clear the per-sound retrigger gap (wall clock)
	var grunt: Node = arena.grunts[0]
	var n_hit: int = ad.play_counts.get("hit_flesh_light", 0)
	grunt.hit_taken.emit(grunt, {"style_event": "light_opener", "damage": 5.0})
	_check(int(ad.play_counts.get("hit_flesh_light", 0)) > n_hit, "enemy hit impact")
	var n_death: int = ad.play_counts.get("enemy_death", 0)
	grunt.died.emit(grunt)
	_check(int(ad.play_counts.get("enemy_death", 0)) == n_death + 1, "enemy death")
	var n_issen: int = ad.play_counts.get("issen_ring", 0)
	var previous_duck: Tween = ad._duck_tween
	player.issen_performed.emit("true", null)
	_check(int(ad.play_counts.get("issen_ring", 0)) == n_issen + 1, "issen ring")
	var duck: Tween = ad._duck_tween
	var fresh_duck := duck != null and duck != previous_duck and duck.is_valid()
	_check(fresh_duck, "issen starts a music duck")
	# Advance the real tween through its attack before reading the effect.
	if fresh_duck:
		duck.custom_step(0.04)
	var fx := AshAudioMixer.duck_effect()
	_check(fx != null and fx.volume_db < -0.5, "music duck engaged (%.1f dB)" % (fx.volume_db if fx else 0.0))
	# elite by label
	var elite_scene := load("res://game/enemy/elite.tscn") as PackedScene
	if elite_scene != null:
		var elite := elite_scene.instantiate()
		elite.position = Vector3(4, 0, 4)
		arena.add_child(elite)
		if elite.has_method("setup"):
			elite.setup(player, arena.director, 999, 11.0)
		arena.grunts.append(elite)
		await process_frame
		await process_frame
		_check(int(ad.play_counts.get("elite_arrival", 0)) >= 1, "elite arrival horn")
		elite.state = elite.State.WINDUP
		elite.set("_kind", "sweep")
		await process_frame
		await process_frame
		_check(int(ad.play_counts.get("unblockable_cue", 0)) >= 1, "unblockable cue on sweep windup")
		elite.state = elite.State.STAGGER
		await process_frame
		await process_frame
		_check(int(ad.play_counts.get("posture_break", 0)) >= 1, "posture break gong")
		_check(ad.layer_mode == "elite" and ad.current_track == "elite", "elite track takes over (%s)" % ad.layer_mode)
		# a quieter request waits out the hold, so the score does not flip-flop
		ad.request_layers("calm")
		_check(ad.layer_mode == "elite" and ad._pending_mode == "calm", "a drop in intensity is held")
		ad.request_layers("elite")
		_check(ad._pending_mode == "", "the hold is cancelled when the fight picks up again")
		ad.request_layers("calm")
		ad._pending_since -= ad.RELEASE_MS
		ad._tick_music()
		_check(ad.layer_mode == "calm" and ad.current_track == "calm", "after the hold the score settles (%s)" % ad.current_track)
		# a boss brings its own theme at once
		elite.set_meta(&"campaign_boss_id", &"varkhan")
		await process_frame
		await process_frame
		_check(ad.layer_mode == "boss" and ad.current_track == "boss_varkhan", "boss theme (%s)" % ad.current_track)
		for boss: Array in [["garden/boss/kagari_demon", "kagari"], ["morthis/boss/morthis", "morthis"]]:
			var body := (load("res://game/campaign/%s.tscn" % boss[0]) as PackedScene).instantiate()
			_check(ad._boss_of(body) == boss[1] and body.has_method("is_dead"), "%s is heard as a boss" % boss[1])
			body.free()
	# death
	player.set("_dead", true)
	player.died.emit()
	await process_frame
	_check(int(ad.play_counts.get("player_death", 0)) == 1 and int(ad.play_counts.get("sting_death", 0)) == 1, "player death + sting")
	_check(ad.theme == "", "music fades out on death")

	# The play log stays bounded, stings included.
	for i in 110:
		ad.play_sting("sting_death")
	_check(ad.play_log.size() == 96 and ad.play_log.back() == "sting_death", "play log capped through repeated stings (%d)" % ad.play_log.size())

	arena.queue_free()
	current_scene = null
	await process_frame
	# Quit: what the autoload does when it leaves the tree, so no stream is still held at exit.
	ad.set_theme("menu")
	ad.play("footstep")
	await process_frame
	ad._exit_tree()
	var held := 0
	for voice in ad.find_children("*", "AudioStreamPlayer", false, false):
		if (voice as AudioStreamPlayer).playing or (voice as AudioStreamPlayer).stream != null:
			held += 1
	_check(held == 0, "leaving the tree stops and releases every player (%d held)" % held)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://audio_smoke.cfg"))
	InputSettings.config_path = saved_path
	print("AUDIO_SMOKE %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(fails)
