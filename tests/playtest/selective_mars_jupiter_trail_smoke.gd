extends SceneTree
## Real player, normal controls and projectile lifecycle; baseline legacy paths remain distinct.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
var _arena: Node
var _player: Node
var _checks: int = 0
var _failures: Array[String] = []

class EndFrame extends Node:
	signal done
	func _process(_delta: float) -> void:
		done.emit()
var _end: EndFrame

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, why: String) -> void:
	_checks += 1
	print(("PASS " if ok else "FAIL ") + why)
	if not ok:
		_failures.append(why)

func _tick() -> void:
	await physics_frame
	await _end.done

func _settle(n: int) -> void:
	for i: int in range(n):
		await _tick()

func _tap(code: int) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code as Key
		key.keycode = code as Key
		key.pressed = down
		_player.collector.accept_input_event(key)

func _weapon(id: StringName) -> void:
	_check(_player.set_loadout(WeaponRegistry.build_loadout([id])), "equip " + str(id))
	_player.reset_player()
	await _settle(12)

func _run() -> void:
	IsolatedUserConfig.begin("selective_mars_jupiter_trail")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_arena = ARENA.instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_arena.ready_ok = false # isolate weapon motion from the encounter, without skipping the player input path.
	_end = EndFrame.new()
	_end.process_priority = 100000
	root.add_child(_end)
	await _settle(12)
	_player = _arena.player
	var trail := _player.get_node("SwordTrail") as SwordTrail
	await _weapon(&"chain_whip")
	var mars := trail.get_node_or_null("MarsRibbon") as MeshInstance3D
	_check(mars != null and mars.material_override is ShaderMaterial, "Mars binds textured shader ribbon")
	if mars != null and mars.material_override is ShaderMaterial:
		var material := mars.material_override as ShaderMaterial
		_check(material.get_shader_parameter("strand_tex") is Texture2D and material.get_shader_parameter("noise_tex") is Texture2D,
			"both licensed strand and noise textures loaded into the real shader")
	_tap(KEY_J)
	var mars_seen := false
	var no_legacy := true
	var freeze_checked := false
	for i: int in range(70):
		await _tick()
		if mars != null and mars.is_visible_in_tree() and int(mars.get("count")) >= 2:
			mars_seen = true
			no_legacy = no_legacy and trail._mesh.get_surface_count() == 0
			if not freeze_checked:
				var before_count: int = int(mars.get("count"))
				var m := mars.material_override as ShaderMaterial
				var before_clock: Variant = m.get_shader_parameter("now")
				paused = true
				for j: int in range(8):
					await process_frame
				_check(mars.is_visible_in_tree() and int(mars.get("count")) == before_count and m.get_shader_parameter("now") == before_clock,
					"pause freezes sampled Mars ribbon")
				paused = false
				freeze_checked = true
	_check(mars_seen and no_legacy, "normal Mars light draws one textured ribbon, not duplicate additive fan")
	_check(mars_seen and freeze_checked and mars != null and not mars.visible, "Mars clears after its light attack")
	# Above 60 FPS some render frames carry no new physics pose; the lash must survive them.
	await _settle(40)
	_tap(KEY_J)
	var longest := 0
	for i: int in range(70):
		await _tick()
		if mars != null:
			longest = maxi(longest, int(mars.get("count")))
		for j: int in range(2):
			trail._advance_mars(1.0 / 180.0)
	_check(longest > 4, "Mars keeps its lash across render frames without a physics tick (longest=%d)" % longest)
	await _settle(40)
	await _weapon(&"katana")
	_tap(KEY_J)
	var legacy_seen := false
	for i: int in range(55):
		await _tick()
		legacy_seen = legacy_seen or trail.is_trail_visible() and trail._mesh.get_surface_count() > 0
	_check(legacy_seen and (mars == null or not mars.visible), "Vesper still draws its old ribbon after switching from Mars")
	for id: StringName in [&"gauntlets", &"twin_blades"]:
		await _weapon(id)
		_check(trail.material_override is StandardMaterial3D and (mars == null or not mars.visible),
			"%s remains on the old additive renderer" % id)
	await _weapon(&"bow")
	var base: Node3D = trail._base
	var tip: Node3D = trail._tip
	_check(is_instance_valid(base) and is_instance_valid(tip) and base.is_visible_in_tree() and tip.is_visible_in_tree(),
		"Jupiter keeps the actual bow rig's trail anchors bound")
	_tap(KEY_J)
	var arrow_seen := false
	var wake_seen := false
	var snap_seen := false
	var bow_swing_seen := false
	for i: int in range(240):
		await _tick()
		bow_swing_seen = bow_swing_seen or trail.is_trail_visible()
		for node: Node in get_nodes_in_group(BowArrow.GROUP):
			var arrow := node as BowArrow
			arrow_seen = true
			var wake := arrow.get_node_or_null("Trail/Wake") as MeshInstance3D
			var snap := arrow.get_node_or_null("Trail/Snap") as MeshInstance3D
			wake_seen = wake_seen or wake != null and wake.is_visible_in_tree() and wake.material_override is ShaderMaterial
			snap_seen = snap_seen or snap != null and snap.is_visible_in_tree()
	_check(arrow_seen and wake_seen and snap_seen, "normal Jupiter light releases actual projectile with textured wake and one release snap")
	_check(not bow_swing_seen, "Jupiter release does not double with the old bow swing ribbon")
	_check(get_nodes_in_group(BowArrow.GROUP).is_empty() and not trail.is_trail_visible(), "projectile and swing presentation clean up")
	IsolatedUserConfig.end()
	print("SELECTIVE_MARS_JUPITER_TRAIL checks=%d failures=%s" % [_checks, str(_failures)])
	quit(0 if _failures.is_empty() else 1)
