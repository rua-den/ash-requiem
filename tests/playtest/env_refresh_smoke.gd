extends SceneTree

# Changing Effects in the pause menu updates the running arena at once, both ways, without rebuilding it.
# Campaign maps keep their authored lights and fog while viewport anti-aliasing follows the setting.
#   godot --headless --path . --script res://tests/playtest/env_refresh_smoke.gd

const CAMPAIGN_MAPS: Array[String] = [
	"res://game/campaign/maps/map_one.tscn",
	"res://game/campaign/maps/map_two.tscn",
	"res://game/campaign/garden/route/map_three.tscn",
	"res://game/campaign/garden/route/map_four.tscn",
	"res://game/campaign/morthis/route/map_five.tscn",
	"res://game/campaign/bragor/route/foundry.tscn",
	"res://game/campaign/nerissa/route/lake.tscn",
	"res://game/campaign/gharoth/route/grove.tscn",
	"res://game/campaign/nocthar/route/vault.tscn",
	"res://game/campaign/azrakar/route/abyss.tscn",
	"res://game/campaign/throne/route/throne.tscn",
]
const COMPATIBILITY_MSAA: Array[int] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
const FORWARD_MSAA: Array[int] = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_4X]

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	IsolatedUserConfig.begin("env_refresh_smoke")
	AshEnvQuality.forced_level = -1
	PlaytestSession.intro_seen = true
	print("env_refresh_smoke renderer: ", RenderingServer.get_current_rendering_method())
	for setup: Array in [["lab", PlaytestSession.Mode.LAB, false], ["endless", PlaytestSession.Mode.PLAY, true], ["training", PlaytestSession.Mode.TRAINING, false]]:
		await _arena_case(setup[0], setup[1], setup[2])
	for path in CAMPAIGN_MAPS:
		await _campaign_case(path)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	IsolatedUserConfig.end()
	print("env_refresh_smoke failures: ", _fail)
	quit(1 if _fail > 0 else 0)

func _open(path: String, mode: int, endless: bool) -> Node:
	PlaytestSession.mode = mode
	PlaytestSession.endless = endless
	var arena := (load(path) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 3:
		await process_frame
	return arena

func _close(arena: Node, menu: ControlsMenu) -> void:
	menu.queue_free()
	arena.queue_free()
	for i in 3:
		await process_frame

func _menu() -> ControlsMenu:
	var menu := ControlsMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open()
	await process_frame
	return menu

func _aa_matches(level: int) -> bool:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return root.msaa_3d == COMPATIBILITY_MSAA[level] and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED
	var expected_aa: int = Viewport.SCREEN_SPACE_AA_DISABLED if level == AshEnvQuality.HIGH else Viewport.SCREEN_SPACE_AA_FXAA
	return root.msaa_3d == FORWARD_MSAA[level] and root.screen_space_aa == expected_aa

func _node_ids(node: Node) -> Array[int]:
	var out: Array[int] = []
	for c in node.find_children("*", "", true, false):
		if c is WorldEnvironment or c is Light3D or c is GPUParticles3D or c is MeshInstance3D:
			out.append(c.get_instance_id())
	return out

func _arena_case(label: String, mode: int, endless: bool) -> void:
	GameSettings.set_effects_level(2)
	var arena := await _open(PlaytestSession.ARENA_SCENE, mode, endless)
	var menu := await _menu()
	var env := (arena.get_node("ArenaEnvironment") as WorldEnvironment).environment
	var moon := arena.get_node("Moonlight") as DirectionalLight3D
	var flakes := arena.get_node("Weather/AshFlakes") as GPUParticles3D
	var floor_mat := (AshArenaEnvironment._first_mesh(arena.get_node("Floor")).material_override) as ShaderMaterial
	var scenery := _node_ids(arena.get_node("GateRuin"))
	var environments := arena.find_children("*", "WorldEnvironment", true, false).size()
	for level: int in [0, 2, 1, 0, 1, 2]:
		menu._effects_buttons[level].pressed.emit()
		var p: Dictionary = AshEnvQuality.PRESETS[level]
		var tag := "%s level %d" % [label, level]
		_check(env.ssao_enabled == bool(p["ssao"]), tag + " SSAO applied")
		_check(env.volumetric_fog_enabled == bool(p["volumetric_fog"]), tag + " volumetric fog applied")
		_check(moon.shadow_contact_shadows_allow == bool(p["contact_shadows"]), tag + " contact shadows applied")
		_check(_aa_matches(level), tag + " anti-aliasing applied")
		_check(flakes.amount == AshEnvQuality.scaled(640), tag + " weather particle budget applied")
		_check(is_equal_approx(float(floor_mat.get_shader_parameter("relief")), float(p["relief"])), tag + " floor relief applied")
		_check(is_equal_approx(float(floor_mat.get_shader_parameter("crack_glow")), 0.55 * float(p["ember_cracks"])), tag + " floor cracks applied")
	_check(_node_ids(arena.get_node("GateRuin")) == scenery, label + " scenery is not rebuilt")
	_check(arena.find_children("*", "WorldEnvironment", true, false).size() == environments, label + " no extra environment")
	await _close(arena, menu)

func _look(arena: Node) -> Array:
	var out := []
	for node in arena.find_children("*", "WorldEnvironment", true, false):
		var env := (node as WorldEnvironment).environment
		out.append([node.name, env.get_instance_id(), env.fog_enabled, env.fog_density, env.ambient_light_energy])
		if not node.get_parent().is_in_group(AshArenaEnvironment.LIVE_GROUP):
			out.append([env.ssao_enabled, env.volumetric_fog_enabled, env.glow_enabled])
	for node in arena.find_children("*", "DirectionalLight3D", true, false):
		var light := node as DirectionalLight3D
		out.append([node.name, light.get_instance_id(), light.light_energy, light.shadow_enabled])
		if not node.get_parent().is_in_group(AshArenaEnvironment.LIVE_GROUP):
			out.append(light.shadow_contact_shadows_allow)
	return out

func _campaign_case(path: String) -> void:
	var label := path.get_file().get_basename()
	for level: int in [AshEnvQuality.HIGH, AshEnvQuality.LOW, AshEnvQuality.NORMAL]:
		GameSettings.set_effects_level(level)
		# Start each entry from a different sample count to detect a missed update.
		root.msaa_3d = Viewport.MSAA_DISABLED if level == AshEnvQuality.HIGH else Viewport.MSAA_4X
		var entered := await _open(path, PlaytestSession.Mode.CAMPAIGN, false)
		_check(_aa_matches(level), "%s entry applies the saved level %d anti-aliasing" % [label, level])
		entered.queue_free()
		for i in 3:
			await process_frame
	GameSettings.set_effects_level(2)
	var arena := await _open(path, PlaytestSession.Mode.CAMPAIGN, false)
	var menu := await _menu()
	var before := _look(arena)
	_check(not before.is_empty(), label + " has its own lights")
	for level: int in [0, 2, 1]:
		menu._effects_buttons[level].pressed.emit()
		_check(_aa_matches(level), "%s level %d anti-aliasing applied" % [label, level])
		_check(_look(arena) == before, "%s level %d map look preserved" % [label, level])
	await _close(arena, menu)
