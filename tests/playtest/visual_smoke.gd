extends SceneTree

# Visual quality: the arena builds at every effects level, heavy features and particle counts follow the
# level, grading LUT exists, and the shaders load. Headless: no GPU compile, so shader checks are code-level.

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _particle_total(n: Node) -> int:
	var total := 0
	for p in n.find_children("*", "GPUParticles3D", true, false):
		total += (p as GPUParticles3D).amount
	return total

func _run() -> void:
	var totals: Array[int] = []
	for lv in 3:
		AshEnvQuality.forced_level = lv
		var arena := Node3D.new()
		root.add_child(arena)
		AshArenaEnvironment.build(arena)
		var we := arena.get_node("ArenaEnvironment") as WorldEnvironment
		var env := we.environment
		var q := AshEnvQuality.preset()
		_check(env.ssao_enabled == bool(q["ssao"]), "level %d ssao follows preset" % lv)
		_check(env.volumetric_fog_enabled == bool(q["volumetric_fog"]), "level %d volumetric fog follows preset" % lv)
		_check(env.adjustment_enabled and env.adjustment_color_correction != null, "level %d colour grade set" % lv)
		_check(arena.get_node_or_null("RimLight") != null and arena.get_node_or_null("Moonlight") != null, "level %d key and rim lights" % lv)
		var n := _particle_total(arena)
		totals.append(n)
		_check(n > 0 and n <= int(1000.0 * float(q["particle_scale"])) + 20, "level %d particle budget (%d)" % [lv, n])
		for p in arena.find_children("*", "GPUParticles3D", true, false):
			_check((p as GPUParticles3D).amount >= 1, "%s amount >= 1" % p.name)
		arena.queue_free()
		await process_frame
	_check(totals[0] < totals[1] and totals[1] < totals[2], "particles scale Low < Normal < High %s" % [totals])
	_check(AshEnvQuality.PRESETS[0]["msaa"] == Viewport.MSAA_DISABLED and AshEnvQuality.PRESETS[2]["msaa"] == Viewport.MSAA_4X, "AA preset ladder")
	for path in ["stone_floor", "sky_backdrop", "mist", "vignette_grain", "flame_glow"]:
		var sh := load("res://game/vfx/shaders/%s.gdshader" % path) as Shader
		_check(sh != null and sh.code.length() > 100, "shader %s loads" % path)
	for kind in ["floor", "ground", "wall", "prop"]:
		var m := AshArenaEnvironment.make_stone(kind)
		_check(m.shader != null, "stone material %s" % kind)
	AshEnvQuality.forced_level = -1
	var settings_level := AshEnvQuality.level()
	_check(settings_level >= 0 and settings_level <= 2, "level() reads setting (%d)" % settings_level)
	print("visual_smoke failures: ", _fail)
	quit(1 if _fail > 0 else 0)
