extends SceneTree

# Arena look: the polished environment keeps gameplay readable and the quality tiers cheap.
#   godot --headless --path . --script res://tests/playtest/arena_look_smoke.gd

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _lum(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b

const STUB_SRC := "extends Node3D\nvar player: Node3D\nvar grunts: Array = []\n"

## The grounding node shadows the player and every live enemy and carries a light on the player.
func _grounding_check() -> void:
	AshEnvQuality.forced_level = 0
	var stub := GDScript.new()
	stub.source_code = STUB_SRC
	stub.reload()
	var arena := Node3D.new()
	arena.set_script(stub)
	root.add_child(arena)
	var player := Node3D.new()
	var motor := Node3D.new()
	motor.name = "Motor"
	player.add_child(motor)
	arena.add_child(player)
	arena.set("player", player)
	var foe := Node3D.new()
	arena.add_child(foe)
	arena.get("grunts").append(foe)
	foe.global_position = Vector3(3, 0, 2)
	motor.global_position = Vector3(-1, 0, 0)
	var g := AshActorGrounding.new()
	arena.add_child(g)
	await process_frame
	await process_frame
	var shown := 0
	for c in g.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible:
			shown += 1
	_check(shown == 2, "contact shadows under the player and one enemy (%d)" % shown)
	var light := g.get_node("EmberCarry") as OmniLight3D
	_check(absf(light.global_position.x + 1.0) < 0.01 and not light.shadow_enabled, "ember light follows the player without shadows")
	arena.queue_free()
	await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Floor: warm, mid-dark stone with mild tile variance; the ritual circle is the brightest floor element.
	var floor_mat := AshArenaEnvironment.make_stone("floor")
	var a: Color = floor_mat.get_shader_parameter("stone_a")
	var b: Color = floor_mat.get_shader_parameter("stone_b")
	_check(_lum(a) < 0.45 and _lum(b) > 0.12, "floor stone is mid-dark (%.2f / %.2f)" % [_lum(a), _lum(b)])
	_check(absf(_lum(a) - _lum(b)) < 0.12, "floor tile variance stays mild (no checkerboard)")
	_check(a.r > a.b and b.r > b.b, "floor stone is warm")
	_check(float(floor_mat.get_shader_parameter("glyph_emit")) > float(floor_mat.get_shader_parameter("seam_glow")) * 0.5, "ritual circle out-glows the seams")
	var wall_mat := AshArenaEnvironment.make_stone("wall")
	var prop_mat := AshArenaEnvironment.make_stone("prop")
	var wear := float(floor_mat.get_shader_parameter("polished_wear"))
	_check(wear > 0.85 and float(wall_mat.get_shader_parameter("polished_wear")) < wear
		and float(prop_mat.get_shader_parameter("polished_wear")) < wear,
		"play floor suppresses small marks more strongly than the surrounding masonry")
	_check(float(floor_mat.get_shader_parameter("puddle_amount")) < 0.2
		and float(floor_mat.get_shader_parameter("grid_strength")) < 0.65,
		"wet shine and tile seams remain subordinate to the actors")
	for lv in 3:
		AshEnvQuality.forced_level = lv
		var arena := Node3D.new()
		root.add_child(arena)
		AshArenaEnvironment.build(arena)
		var we := arena.get_node("ArenaEnvironment") as WorldEnvironment
		var env := we.environment
		_check(env.glow_hdr_threshold >= 1.0, "level %d bloom threshold keeps telegraphs and UI crisp (%.2f)" % [lv, env.glow_hdr_threshold])
		_check(env.tonemap_mode != Environment.TONE_MAPPER_LINEAR, "level %d filmic tonemap" % lv)
		_check(env.ambient_light_energy >= 0.3 and env.ambient_light_energy <= 0.7, "level %d ambient keeps shadows readable but moody" % lv)
		var moon := arena.get_node("Moonlight") as DirectionalLight3D
		_check(moon.shadow_enabled, "level %d key light casts grounding shadows" % lv)
		var grounding := arena.get_node_or_null("ActorGrounding") as AshActorGrounding
		_check(grounding != null, "level %d actor grounding present" % lv)
		var mat := AshArenaEnvironment.make_stone("floor")
		var relief := float(mat.get_shader_parameter("relief"))
		_check((lv == 0 and relief == 0.0) or (lv > 0 and relief > 0.0), "level %d floor relief %s" % [lv, "off on low" if lv == 0 else "on"])
		var shadows := 0
		for l in arena.find_children("*", "Light3D", true, false):
			if (l as Light3D).shadow_enabled:
				shadows += 1
		_check(shadows == 1, "level %d only the key light casts shadows (%d)" % [lv, shadows])
		arena.queue_free()
		await process_frame
	await _grounding_check()
	AshEnvQuality.forced_level = -1
	print("arena_look_smoke failures: ", _fail)
	quit(1 if _fail > 0 else 0)
