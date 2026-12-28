class_name AshEnvQuality
extends RefCounted
## Environment quality presets, tied to the effects level (0 Low, 1 Normal, 2 High).
## The level is read only through GameSettings.effects_level(); tests may force one.

## -1 = read the setting. Tests set 0..2.
static var forced_level := -1

const LOW := 0
const NORMAL := 1
const HIGH := 2

## Per level: heavy features and the particle budget multiplier. `contact_shadows` is the Godot 4.8 screen-space
## contact shadow on the moon (needs the project setting rendering/lights_and_shadows/contact_shadow/enabled).
const PRESETS: Array[Dictionary] = [
	{"ssao": false, "volumetric_fog": false, "glow": true, "particle_scale": 0.4, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "ember_cracks": 0.6, "relief": 0.0, "contact_shadows": false},
	{"ssao": true, "volumetric_fog": false, "glow": true, "particle_scale": 1.0, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "ember_cracks": 1.0, "relief": 1.0, "contact_shadows": false},
	{"ssao": true, "volumetric_fog": true, "glow": true, "particle_scale": 1.4, "msaa": Viewport.MSAA_4X, "fxaa": false, "ember_cracks": 1.0, "relief": 1.0, "contact_shadows": true},
]

static func level() -> int:
	if forced_level >= 0:
		return clampi(forced_level, 0, 2)
	var script := load("res://game/settings/game_settings.gd") as GDScript
	if script != null and script.has_method(&"effects_level"):
		return clampi(int(script.call(&"effects_level")), 0, 2)
	return NORMAL

static func preset() -> Dictionary:
	return PRESETS[level()]

static func particle_scale() -> float:
	return float(preset()["particle_scale"])

static func scaled(amount: int) -> int:
	return maxi(1, roundi(float(amount) * particle_scale()))

## Applies the anti-aliasing part of the preset to the viewport that shows the arena.
static func apply_aa(vp: Viewport) -> void:
	if vp == null:
		return
	var effects: int = level()
	var p: Dictionary = PRESETS[effects]
	# Compatibility uses geometry AA. Keep Low at zero samples and High at 4x.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.msaa_3d = Viewport.MSAA_2X if effects == NORMAL else p["msaa"]
		return
	vp.msaa_3d = p["msaa"]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(p["fxaa"]) else Viewport.SCREEN_SPACE_AA_DISABLED
