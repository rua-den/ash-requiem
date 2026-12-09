class_name AshAudioMixer
extends RefCounted
## Bus layout built at runtime (idempotent): Master -> Music / SFX / UI.
## Master carries a limiter (no clipping). Music carries [0] Amplify (used for ducking)
## and [1] LowPass (closed during slow-mo).

const MASTER := &"Master"
const MUSIC := &"Music"
const SFX := &"SFX"
const UI := &"UI"
const LOWPASS_OPEN := 20500.0
const LOWPASS_SLOWMO := 1400.0

static func ensure_buses() -> void:
	for bus_name in [MUSIC, SFX, UI]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, MASTER)
	var master := AudioServer.get_bus_index(MASTER)
	if AudioServer.get_bus_effect_count(master) == 0:
		var limiter: AudioEffect
		if ClassDB.class_exists("AudioEffectHardLimiter"):
			var hard := AudioEffectHardLimiter.new()
			hard.ceiling_db = -1.0
			limiter = hard
		else:
			limiter = AudioEffectLimiter.new()
		AudioServer.add_bus_effect(master, limiter)
	var music := AudioServer.get_bus_index(MUSIC)
	if AudioServer.get_bus_effect_count(music) == 0:
		AudioServer.add_bus_effect(music, AudioEffectAmplify.new())
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = LOWPASS_OPEN
		AudioServer.add_bus_effect(music, low)
		AudioServer.set_bus_effect_enabled(music, 1, false)
	apply_volumes()

static func apply_volumes() -> void:
	_set_linear(MASTER, AudioSettings.get_master())
	_set_linear(MUSIC, AudioSettings.get_music())
	_set_linear(SFX, AudioSettings.get_sfx())
	_set_linear(UI, AudioSettings.get_sfx())

static func _set_linear(bus_name: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.0005)

static func duck_effect() -> AudioEffectAmplify:
	var idx := AudioServer.get_bus_index(MUSIC)
	if idx == -1 or AudioServer.get_bus_effect_count(idx) == 0:
		return null
	return AudioServer.get_bus_effect(idx, 0) as AudioEffectAmplify

static func set_music_lowpass(cutoff_hz: float) -> void:
	var idx := AudioServer.get_bus_index(MUSIC)
	if idx == -1 or AudioServer.get_bus_effect_count(idx) < 2:
		return
	var open := cutoff_hz >= LOWPASS_OPEN - 1.0
	AudioServer.set_bus_effect_enabled(idx, 1, not open)
	if not open:
		(AudioServer.get_bus_effect(idx, 1) as AudioEffectLowPassFilter).cutoff_hz = cutoff_hz
