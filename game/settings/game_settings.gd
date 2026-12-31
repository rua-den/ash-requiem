class_name GameSettings
extends RefCounted
## Non-input player settings (display, screen shake) stored in the same config
## file as the key bindings (InputSettings.config_path), section [game].
##
## Display keys: window_mode (0 windowed, 1 borderless fullscreen, 2 exclusive
## fullscreen), resolution ("WxH" or "native", windowed only), render_scale
## (0 = Auto, the default; or 3D scale 1.0/0.85/0.7), vsync (bool), max_fps (0 = unlimited).
## render_scale_chosen (bool) marks a render_scale written since Auto exists: a 1.0 without it was the old
## default, which cannot be told apart from a picked 100%, and reads as Auto.

const SECTION := "game"
const MODE_WINDOWED := 0
const MODE_BORDERLESS := 1
const MODE_EXCLUSIVE := 2
const MODE_NAMES: Array[String] = ["Windowed", "Borderless fullscreen", "Exclusive fullscreen"]
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const RENDER_SCALES: Array[float] = [1.0, 0.85, 0.7]
## render_scale value for Auto: AshAutoRenderScale picks the step from RENDER_SCALES while the arena runs.
const SCALE_AUTO := 0.0
const SCALE_CHOSEN_KEY := "render_scale_chosen"
const FPS_OPTIONS: Array[int] = [30, 60, 120, 144, 0]  # 0 = unlimited
const NATIVE := "native"
const DEFAULT_FPS := 60
const FPS_COUNTER_GROUP := &"ash_fps_counter"

## Tests set this to fake the screen size (Vector2i.ZERO = ask DisplayServer).
static var screen_size_override := Vector2i.ZERO

## Disk reads of the config so far (tests: nothing may read the file per frame).
static var file_loads := 0

static func _load() -> ConfigFile:
	file_loads += 1
	var cfg := ConfigFile.new()
	cfg.load(InputSettings.config_path)
	return cfg

## The file is hand-editable: a value that is not a number (or a bool) reads as the default.
static func _num(value: Variant, default: float) -> float:
	match typeof(value):
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT:
			return float(value)
		TYPE_STRING:
			return (value as String).to_float() if (value as String).is_valid_float() else default
	return default

static func _flag(value: Variant, default: bool) -> bool:
	if typeof(value) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
		return bool(value)
	return default

static func _store(key: String, value: Variant) -> void:
	var cfg := _load()
	cfg.set_value(SECTION, key, value)
	UserConfig.save(cfg, InputSettings.config_path)
	reload()

static func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"

## Cached read of the [game] section for per-hit presentation lookups (invalidated on every write).
static var _cache: Dictionary = {}
static var _cache_path := ""

static func reload() -> void:
	_cache = {}
	_live_path = ""

static func _cached(key: String, default: Variant) -> Variant:
	if _cache_path != InputSettings.config_path:
		_cache_path = InputSettings.config_path
		_cache = {}
	if not _cache.has(key):
		_cache[key] = _load().get_value(SECTION, key, default)
	return _cache[key]

## Screen shake strength, 0..100 percent (legacy on/off bool maps to 100/0).
static func shake_percent() -> int:
	var legacy := 100 if _flag(_cached("screen_shake", true), true) else 0
	return clampi(int(_num(_cached("shake_percent", legacy), legacy)), 0, 100)

static func set_shake_percent(percent: int) -> void:
	_store("shake_percent", clampi(percent, 0, 100))

static func screen_shake_enabled() -> bool:
	return shake_percent() > 0

static func set_screen_shake_enabled(on: bool) -> void:
	_store("screen_shake", on)
	set_shake_percent(100 if on else 0)

## Combat camera zoom as an ortho size (clamped to AshCombatCamera.ZOOM_MIN..ZOOM_MAX).
static func camera_zoom() -> float:
	return clampf(_num(_cached("camera_zoom", AshCombatCamera.ZOOM_DEFAULT), AshCombatCamera.ZOOM_DEFAULT), AshCombatCamera.ZOOM_MIN, AshCombatCamera.ZOOM_MAX)

static func set_camera_zoom(size: float) -> void:
	_store("camera_zoom", clampf(size, AshCombatCamera.ZOOM_MIN, AshCombatCamera.ZOOM_MAX))

const EFFECTS_NAMES: Array[String] = ["Low", "Normal", "High"]
const EFFECTS_SCALES: Array[float] = [0.5, 1.0, 1.5]

## Effects intensity index: 0 Low, 1 Normal, 2 High. Scales hit-spark particle counts.
static func effects_level() -> int:
	return clampi(int(_num(_cached("effects_level", 1), 1)), 0, 2)

static func set_effects_level(level: int) -> void:
	_store("effects_level", clampi(level, 0, 2))

static func effects_scale() -> float:
	return EFFECTS_SCALES[effects_level()]

static func damage_numbers_enabled() -> bool:
	return _flag(_cached("damage_numbers", true), true)

static func set_damage_numbers_enabled(on: bool) -> void:
	_store("damage_numbers", on)

## An immediate HUD preference, independent of applying/confirming display-mode changes.
static func show_fps_enabled() -> bool:
	return _flag(_cached("show_fps", false), false)

static func set_show_fps_enabled(on: bool) -> void:
	_store("show_fps", on)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.call_group(FPS_COUNTER_GROUP, "set_fps_counter_enabled", show_fps_enabled())

## Gamepad rumble: on/off plus intensity 0..100 % (default on, 100 %).
static func rumble_enabled() -> bool:
	return _flag(_cached("rumble", true), true)

static func set_rumble_enabled(on: bool) -> void:
	_store("rumble", on)

static func rumble_percent() -> int:
	return clampi(int(_num(_cached("rumble_percent", 100), 100)), 0, 100)

static func set_rumble_percent(p: int) -> void:
	_store("rumble_percent", clampi(p, 0, 100))

## Difficulty level id; AshDifficulty owns the levels and reads an unknown id as Normal.
static func difficulty() -> StringName:
	return StringName(str(_cached("difficulty", "normal")))

static func set_difficulty(id: StringName) -> void:
	_store("difficulty", String(id))

## Set once the guided tutorial has been finished (drives the NEW tag on its menu button).
static func tutorial_completed() -> bool:
	return _flag(_cached("tutorial_completed", false), false)

static func set_tutorial_completed(on: bool) -> void:
	_store("tutorial_completed", on)

## The title screen offers the tutorial once, on the first Campaign start.
static func tutorial_offered() -> bool:
	return _flag(_cached("tutorial_offered", false), false)

static func set_tutorial_offered(on: bool) -> void:
	_store("tutorial_offered", on)

# --- screen / resolution helpers ------------------------------------------

static func screen_size() -> Vector2i:
	if screen_size_override != Vector2i.ZERO:
		return screen_size_override
	if _is_headless():
		return Vector2i(1920, 1080)
	return DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())

## Fixed resolutions that fit the screen (always at least 1280x720).
static func available_resolutions(screen: Vector2i = Vector2i.ZERO) -> Array[Vector2i]:
	if screen == Vector2i.ZERO:
		screen = screen_size()
	var out: Array[Vector2i] = []
	for r in RESOLUTIONS:
		if r.x <= screen.x and r.y <= screen.y:
			out.append(r)
	if out.is_empty():
		out.append(RESOLUTIONS[0])
	return out

static func default_resolution(screen: Vector2i = Vector2i.ZERO) -> Vector2i:
	if screen == Vector2i.ZERO:
		screen = screen_size()
	var pref := Vector2i(1600, 900)
	if pref.x <= screen.x and pref.y <= screen.y:
		return pref
	return RESOLUTIONS[0]

static func resolution_text(r: Vector2i) -> String:
	return "%dx%d" % [r.x, r.y]

# --- getters ---------------------------------------------------------------

## Display values applied but not kept yet (the Keep / Revert countdown): read over the file, never written to it.
static var _preview: Dictionary = {}

static func _display_cfg() -> ConfigFile:
	var cfg := _load()
	for k: String in _preview:
		cfg.set_value(SECTION, k, _preview[k])
	if _preview.has("render_scale"):
		cfg.set_value(SECTION, SCALE_CHOSEN_KEY, true)
	return cfg

static func window_mode() -> int:
	var cfg := _display_cfg()
	if cfg.has_section_key(SECTION, "window_mode"):
		return clampi(int(_num(cfg.get_value(SECTION, "window_mode"), MODE_WINDOWED)), 0, 2)
	# legacy bool
	return MODE_BORDERLESS if _flag(cfg.get_value(SECTION, "fullscreen", false), false) else MODE_WINDOWED

## "native" or a Vector2i (clamped to what fits the screen).
static func resolution() -> Variant:
	var v: Variant = _display_cfg().get_value(SECTION, "resolution", "")
	var s := str(v)
	if s == NATIVE:
		return NATIVE
	var parts := s.split("x")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		var r := Vector2i(int(parts[0]), int(parts[1]))
		if r in available_resolutions():
			return r
	return default_resolution()

## The player's choice: SCALE_AUTO or one of RENDER_SCALES.
static func render_scale() -> float:
	var cfg := _display_cfg()
	var f := _num(cfg.get_value(SECTION, "render_scale", SCALE_AUTO), SCALE_AUTO)
	for s in RENDER_SCALES:
		if is_equal_approx(s, f):
			if s == 1.0 and not _flag(cfg.get_value(SECTION, SCALE_CHOSEN_KEY, false), false):
				return SCALE_AUTO
			return s
	return SCALE_AUTO

# --- the step Auto found (kept for the session, never saved) -------------------

static var _auto_step := 0
static var _auto_key := ""

## A new window size or Effects level starts again from the top; returns the key for those two.
static func auto_key() -> String:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return _auto_key
	var minimized := not _is_headless() and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED
	if not minimized:
		var size: Vector2i = (loop as SceneTree).root.size if _is_headless() else DisplayServer.window_get_size()
		var key := "%s|%d" % [size, effects_level()]
		if key != _auto_key:
			_auto_key = key
			_auto_step = 0
	return _auto_key

static func auto_scale() -> float:
	auto_key()
	return RENDER_SCALES[_auto_step]

## One step down the list; false at the floor. There is no way up: only auto_key() or a new session restarts.
static func step_auto_down() -> bool:
	auto_key()
	if _auto_step >= RENDER_SCALES.size() - 1:
		return false
	_auto_step += 1
	return true

# --- per-frame reads ----------------------------------------------------------

static var _live_scale := SCALE_AUTO
static var _live_fps := DEFAULT_FPS
static var _live_path := ""  # the config path the two values came from; "" = stale

## render_scale() and max_fps() resolved once, for per-frame callers: the getters read the file. Stale after
## reload() (every save goes through it), preview_display() and a changed config path.
static func _refresh_live() -> void:
	if _live_path != InputSettings.config_path:
		_live_path = InputSettings.config_path
		_live_scale = render_scale()
		_live_fps = max_fps()

static func live_render_scale() -> float:
	_refresh_live()
	return _live_scale

static func live_max_fps() -> int:
	_refresh_live()
	return _live_fps

## The step the 3D buffer uses right now.
static func active_scale() -> float:
	var choice := render_scale()
	return auto_scale() if choice == SCALE_AUTO else choice

static func vsync_enabled() -> bool:
	return _flag(_display_cfg().get_value(SECTION, "vsync", true), true)

static func max_fps() -> int:
	var f := int(_num(_display_cfg().get_value(SECTION, "max_fps", DEFAULT_FPS), DEFAULT_FPS))
	return f if f in FPS_OPTIONS else DEFAULT_FPS

static func is_fullscreen() -> bool:
	return window_mode() != MODE_WINDOWED

static func get_display() -> Dictionary:
	var r: Variant = resolution()
	return {
		"window_mode": window_mode(),
		"resolution": NATIVE if r is String else resolution_text(r as Vector2i),
		"render_scale": render_scale(),
		"vsync": vsync_enabled(),
		"max_fps": max_fps(),
	}

# --- setters / apply -------------------------------------------------------

## Persist (and optionally apply) a display dictionary (same shape as get_display()).
static func set_display(d: Dictionary, apply_now: bool = true) -> void:
	var cfg := _load()
	for k in d:
		cfg.set_value(SECTION, k, d[k])
		_preview.erase(k)
	if d.has("render_scale"):
		cfg.set_value(SECTION, SCALE_CHOSEN_KEY, true)
	if cfg.has_section_key(SECTION, "fullscreen"):
		cfg.erase_section_key(SECTION, "fullscreen")
	UserConfig.save(cfg, InputSettings.config_path)
	reload()
	if apply_now:
		apply_display()

## Apply a display dictionary without saving it: a game killed now starts with the last kept settings.
static func preview_display(d: Dictionary) -> void:
	_preview.merge(d, true)
	_live_path = ""
	apply_display()

## Save what preview_display() applied (Keep).
static func keep_display() -> void:
	set_display(_preview.duplicate(), false)

static func set_fullscreen(on: bool) -> void:
	set_display({"window_mode": MODE_BORDERLESS if on else MODE_WINDOWED})

## Called at startup (and repeatedly by menus): applies saved display settings.
## Window mode/size are only touched when they differ from what is applied, so
## repeated calls do not re-center or flicker the window.
static func apply() -> void:
	apply_display()
	_install_hotkey()
	_install_auto_scale()

## True when the game runs inside the editor's Game tab (F5 with "Embed Game" on).
## Godot refuses window mode/size changes there ("Embedded window can't be resized").
static func is_embedded_in_editor() -> bool:
	return Engine.has_method("is_embedded_in_editor") and bool(Engine.call("is_embedded_in_editor"))

const EMBEDDED_NOTE := "Running inside the Godot editor's Game tab: fullscreen and resolution can't change there.\nIn the editor's Game tab, untick \"Embed Game on Next Play\", press F5 again, then F11."

## F11 / Alt+Enter toggles borderless fullscreen from anywhere; installed once.
static func _install_hotkey() -> void:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var root := (loop as SceneTree).root
	if root.has_meta("ar_fullscreen_hotkey"):
		return
	root.set_meta("ar_fullscreen_hotkey", true)
	var node := preload("res://game/settings/fullscreen_hotkey.gd").new()
	root.add_child.call_deferred(node)

static func toggle_fullscreen() -> void:
	var d := get_display()
	var mode := MODE_WINDOWED if int(d["window_mode"]) != MODE_WINDOWED else MODE_BORDERLESS
	set_display({"window_mode": mode})

static func _install_auto_scale() -> void:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var root := (loop as SceneTree).root
	if root.has_meta("ar_auto_render_scale"):
		return
	root.set_meta("ar_auto_render_scale", true)
	var node := preload("res://game/settings/auto_render_scale.gd").new()
	root.add_child.call_deferred(node)

static var _applied_window_sig := ""

static func apply_display(force: bool = false) -> void:
	var d := get_display()
	Engine.max_fps = int(d["max_fps"])
	apply_scale()
	if _is_headless():
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(d["vsync"]) else DisplayServer.VSYNC_DISABLED)
	var sig := "%s|%s" % [d["window_mode"], d["resolution"]]
	if sig == _applied_window_sig and not force:
		return
	_applied_window_sig = sig
	_apply_window(int(d["window_mode"]), resolution())

## The 3D buffer part of apply_display(): touches nothing but the root viewport's scaling.
static func apply_scale() -> void:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var vp := (loop as SceneTree).root
	# The scale is a fraction of the window: the root renders at the window's pixel size. (Do not correct it by
	# root.get_texture().get_size(): under canvas_items stretch that reports window x window/base, not pixels.)
	var scale := active_scale()
	vp.scaling_3d_scale = scale
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if is_equal_approx(scale, 1.0) else Viewport.SCALING_3D_MODE_FSR

## Pixels of the 3D buffer for a window of `window` pixels at `scale`. Godot truncates; the small addend absorbs
## the 32-bit scale read back as a double (1920 x 0.7 must give 1344).
static func render_size(window: Vector2i, scale: float) -> Vector2i:
	return Vector2i(int(window.x * scale + 0.001), int(window.y * scale + 0.001))

static func _apply_window(mode: int, res: Variant) -> void:
	if _is_headless() or is_embedded_in_editor():
		return
	match mode:
		MODE_BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		MODE_EXCLUSIVE:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var size: Vector2i = screen_size() if res is String else (res as Vector2i)
			DisplayServer.window_set_size(size)
			var screen := DisplayServer.window_get_current_screen()
			var origin := DisplayServer.screen_get_position(screen)
			DisplayServer.window_set_position(origin + (DisplayServer.screen_get_size(screen) - size) / 2)

## Text for the menu, e.g. "Rendering 1920x1080 (3D 85% = 1632x918)".
static func rendering_text() -> String:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return ""
	var vp := (loop as SceneTree).root
	var size := Vector2i(vp.get_visible_rect().size) if _is_headless() else DisplayServer.window_get_size()
	var t := "Rendering %d×%d" % [size.x, size.y]
	var s := vp.scaling_3d_scale
	if not is_equal_approx(s, 1.0):
		var buffer := render_size(size, s)
		t += " (3D %d%% = %d×%d)" % [roundi(s * 100.0), buffer.x, buffer.y]
	if is_embedded_in_editor():
		t += "\n" + EMBEDDED_NOTE
	return t
