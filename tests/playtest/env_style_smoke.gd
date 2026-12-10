extends SceneTree

# Environment style: the arena is a gothic burned capital. New props exist at every effects level and no
# samurai-flavoured node (pagoda, torii, lantern, katana, maple, sakura, shrine) is left in the tree.

var _fail := 0

const BANNED := ["pagoda", "torii", "lantern", "katana", "maple", "sakura", "shrine", "shimenawa", "leaf", "leaves"]
const PROPS := {"GateRuin": 1, "IronBrazier": 8, "Buttress": 6, "Spire": 5, "Gallows": 3, "BrokenSword": 9, "DeadTree": 6, "BurntTimber": 8}

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for lv in 3:
		AshEnvQuality.forced_level = lv
		var arena := Node3D.new()
		root.add_child(arena)
		AshArenaEnvironment.build(arena)
		for prop in PROPS:
			var n := 0
			for c in arena.get_children():
				if String(c.name).begins_with(prop):
					n += 1
			_check(n >= int(PROPS[prop]), "level %d has %s x%d (%d)" % [lv, prop, PROPS[prop], n])
		_check(arena.get_node_or_null("AshDrifts") != null, "level %d ash drifts" % lv)
		_check(arena.find_child("CharScraps", true, false) != null, "level %d char scraps replace leaves" % lv)
		var bad := 0
		for node in arena.find_children("*", "", true, false):
			var low := String(node.name).to_lower()
			for b in BANNED:
				if low.contains(b):
					bad += 1
					print("  banned node name: ", node.name)
		_check(bad == 0, "level %d no samurai node names" % lv)
		var lights := 0
		var braziers := 0
		for c in arena.get_children():
			if String(c.name).begins_with("IronBrazier"):
				braziers += 1
				lights += c.find_children("*", "OmniLight3D", false, false).size()
		_check(lights == braziers and lights > 0, "level %d each brazier carries a flicker light" % lv)
		# crenellated walls: restyle a wall and expect chunks
		var wall := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(24, 1.6, 0.2)
		mi.mesh = bm
		wall.add_child(mi)
		wall.position = Vector3(0, 0, -12)
		arena.add_child(wall)
		AshArenaEnvironment.restyle_wall(wall)
		_check(wall.get_child_count() > 6, "level %d wall restyled into chunks (%d)" % [lv, wall.get_child_count()])
		arena.queue_free()
		await process_frame
	for path in ["sky_backdrop", "banner_sway", "flame_glow"]:
		var sh := load("res://game/vfx/shaders/%s.gdshader" % path) as Shader
		_check(sh != null, "shader %s loads" % path)
	var sky := load("res://game/vfx/shaders/sky_backdrop.gdshader") as Shader
	_check(sky != null and sky.code.contains("veiled"), "sky shader describes the veiled ember moon")
	var banner := load("res://game/vfx/shaders/banner_sway.gdshader") as Shader
	_check(banner != null and banner.code.contains("sigil"), "banner shader carries an ember sigil")
	AshEnvQuality.forced_level = -1
	print("env_style_smoke failures: ", _fail)
	quit(1 if _fail > 0 else 0)
