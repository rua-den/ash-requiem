class_name AudioSettings
extends RefCounted
## Volume settings (linear 0..1) persisted in the same config file as GameSettings
## (InputSettings.config_path) under their own [audio] section.
##
## Static API for a settings UI:
##   AudioSettings.get_master() / set_master(v)
##   AudioSettings.get_music()  / set_music(v)
##   AudioSettings.get_sfx()    / set_sfx(v)
##   AudioSettings.get_volume(&"music") / set_volume(&"music", v)
## set_* saves immediately and applies to the live audio buses (if the mixer exists).

const SECTION := "audio"
const MASTER := &"master"
const MUSIC := &"music"
const SFX := &"sfx"
const KEYS: Array[StringName] = [MASTER, MUSIC, SFX]
const DEFAULTS := {&"master": 1.0, &"music": 0.8, &"sfx": 1.0}

## Emitted-free by design (RefCounted/static); the mixer is re-applied on every set.
static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(InputSettings.config_path)
	return cfg

static func get_volume(key: StringName) -> float:
	var fallback: float = float(DEFAULTS.get(key, 1.0))
	var v: Variant = _load().get_value(SECTION, String(key), fallback)
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		return fallback
	return clampf(float(v), 0.0, 1.0)

static func set_volume(key: StringName, value: float) -> void:
	if not KEYS.has(key):
		return
	var cfg := _load()
	cfg.set_value(SECTION, String(key), clampf(value, 0.0, 1.0))
	UserConfig.save(cfg, InputSettings.config_path)
	AshAudioMixer.apply_volumes()

static func get_master() -> float:
	return get_volume(MASTER)

static func get_music() -> float:
	return get_volume(MUSIC)

static func get_sfx() -> float:
	return get_volume(SFX)

static func set_master(value: float) -> void:
	set_volume(MASTER, value)

static func set_music(value: float) -> void:
	set_volume(MUSIC, value)

static func set_sfx(value: float) -> void:
	set_volume(SFX, value)

static func reset_defaults() -> void:
	var cfg := _load()
	for key in KEYS:
		cfg.set_value(SECTION, String(key), float(DEFAULTS[key]))
	UserConfig.save(cfg, InputSettings.config_path)
	AshAudioMixer.apply_volumes()
