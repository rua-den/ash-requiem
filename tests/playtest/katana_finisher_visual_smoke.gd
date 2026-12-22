extends SmokeBase
## Observe the production animator and equipped blade after normal physics/visual processing.

const EARLY := &"katana_heavy_sweep_spin"
const FOCUS := &"katana_heavy_focus"
const LEGACY := &"heavy_finish"
const SKINS: Array[StringName] = [&"kagari_hood", &"kagari_r34"]
const MAIN := "Motor/ArmRig/Forearm/Sword"
const BLADE_CLIP := "Sword_Attack"
const FINISH_CLIP := "Sword_Finishing_Cut"

var _arena: Node
var _player: Node3D
var _model: SuperheroCharacterModel
var _mesh: MeshInstance3D
var _tip: Node3D
var _skin: StringName


func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code as Key
	event.physical_keycode = code as Key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run() -> void:
	IsolatedUserConfig.begin("katana_finisher_visual")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.endless = true
	PlaytestSession.fixed_seed = 42
	var kagari: CharacterDef = CharacterRegistry.get_def(&"kagari")
	_check(CharacterRegistry.select(kagari.id), "select Kagari in isolated live config")
	for skin: StringName in SKINS:
		_skin = skin
		if skin != kagari.default_skin:
			_check(SkinRegistry.unlock(skin) and SkinRegistry.select(kagari, skin), "opt in to Crimson Shroud R34")
		_check(SkinRegistry.resolve(kagari).id == skin, "registry resolves %s through live skin settings" % skin)
		await _run_skin()
		_arena.queue_free()
		await _frames(6)
	IsolatedUserConfig.end()
	_finish("KATANA_FINISHER_VISUAL")


func _run_skin() -> void:
	_arena = (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false)
	_player = _arena.player
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"katana"])), "equip real Katana on %s" % _skin)
	_player.set_target_candidates([])
	_model = _player.get_node_or_null("Motor/Body/CharModel") as SuperheroCharacterModel
	var skin_def: SkinDef = SkinRegistry.get_skin(_skin)
	_check(_model != null and _model.animator is SuperheroAnimator and _model.scene_file_path == skin_def.model_scene.resource_path,
		"%s uses the expected real skeletal scene and runtime animator" % _skin)
	if _model == null:
		return
	var rig: KatanaRig = null
	for child: Node in _player.get_node(MAIN).get_children():
		if child is KatanaRig and child.is_visible_in_tree():
			rig = child as KatanaRig
			break
	_mesh = rig.get_node_or_null("Model/Mesh") as MeshInstance3D if rig != null else null
	_tip = rig.get_node_or_null("Model/Tip") as Node3D if rig != null else null
	_check(_mesh != null and _tip != null and _mesh.is_visible_in_tree(), "%s has the visible equipped Katana mesh/tip" % _skin)
	if _mesh == null or _tip == null:
		return
	_validate_tracks(BLADE_CLIP)
	_validate_tracks(FINISH_CLIP)
	await _frames(20)
	var early: Dictionary = await _two_routes(1, EARLY, BLADE_CLIP)
	await _frames(20)
	var focus: Dictionary = await _two_routes(2, FOCUS, FINISH_CLIP)
	if not early.is_empty() and not focus.is_empty():
		_compare(early, focus)
	await _frames(20)
	await _three_lights()
	await _frames(48)
	_tap(KEY_K)
	_check(await _wait_id(&"heavy_neutral"), "%s original neutral Heavy started" % _skin)
	await _frames(5)
	_check(_model.animator.current_clip == BLADE_CLIP, "%s original neutral Heavy keeps %s" % [_skin, BLADE_CLIP])


func _validate_tracks(clip_name: String) -> void:
	var player: AnimationPlayer = _model.animation_player
	_check(player.has_animation(clip_name), "%s installs existing %s" % [_skin, clip_name])
	if not player.has_animation(clip_name):
		return
	var clip: Animation = player.get_animation(clip_name)
	var target: Node = player.get_node(player.root_node)
	var bad: int = 0
	for i: int in range(clip.get_track_count()):
		var path: NodePath = clip.track_get_path(i)
		var node: Node = target.get_node_or_null(NodePath(path.get_concatenated_names()))
		if node == null or (node is Skeleton3D and path.get_subname_count() > 0
			and (node as Skeleton3D).find_bone(path.get_subname(0)) < 0):
			bad += 1
	_check(clip.get_track_count() > 0 and bad == 0, "%s %s resolves authored nodes/bones (%d invalid)" % [_skin, clip_name, bad])


func _wait_id(id: StringName) -> bool:
	for i: int in range(65):
		await physics_frame
		if _player.action_runner.current_action_id == id:
			return true
	return false


func _wait_tick(id: StringName, tick: int) -> bool:
	for i: int in range(55):
		if _player.action_runner.current_action_id != id:
			return false
		if _player.action_runner.elapsed_ticks >= tick:
			return true
		await physics_frame
	return false


func _after_render_tick() -> void:
	await create_timer(0.0).timeout # Normal pose evaluation, not AnimationPlayer.seek() or a manually imposed pose.


func _two_routes(lights: int, id: StringName, clip: String) -> Dictionary:
	var previous: StringName = &"light_opener"
	_tap(KEY_J)
	if not await _wait_id(previous):
		_check(false, "%s route %d did not start real Light" % [_skin, lights])
		return {}
	if lights == 2:
		await _frames(10)
		_tap(KEY_J)
		previous = &"light_follow"
		if not await _wait_id(previous):
			_check(false, "%s double Light route did not actually start the second Light" % _skin)
			return {}
	_check(await _wait_tick(previous, 9), "%s route %d reached the expected light buffer point" % [_skin, lights])
	_tap(KEY_K)
	return await _sample_heavy(previous, id, clip)


func _sample_heavy(previous: StringName, id: StringName, clip: String) -> Dictionary:
	var runner: ActionRunner = _player.action_runner
	var trace: Dictionary = {}
	var prev: Vector3 = Vector3.ZERO
	var started: bool = false
	var instance: int = -1
	var start_tick: int = -1
	var max_start_motion: float = 0.0
	var max_start_palm_motion: float = 0.0
	var min_blade_y: float = INF
	var max_grip_error: float = 0.0
	var finite: bool = true
	var actual_clip: String = ""
	var wrong_clip: int = 0
	var prev_palm: Vector3 = Vector3.ZERO
	var have_prev: bool = false
	for frame: int in range(80):
		await physics_frame
		await _after_render_tick()
		var running: StringName = runner.current_action_id
		var tick: int = runner.elapsed_ticks
		var tip: Vector3 = _player.motor.to_local(_tip.global_position)
		var palm: Vector3 = _player.motor.to_local(_model.palm_position(false))
		var grip: Vector3 = _mesh.global_transform * Vector3(0.0, float(KatanaRig.SPEC["grip_y"]), 0.0)
		if running == previous:
			prev = tip
			prev_palm = palm
			have_prev = true
		elif running == id:
			if not started:
				started = true
				instance = runner.instance_id
				start_tick = tick
				actual_clip = _model.animator.current_clip
			finite = finite and palm.is_finite() and tip.is_finite() and grip.is_finite()
			if have_prev and tick <= 10:
				max_start_motion = maxf(max_start_motion, tip.distance_to(prev))
				max_start_palm_motion = maxf(max_start_palm_motion, palm.distance_to(prev_palm))
			prev = tip
			prev_palm = palm
			have_prev = true
			min_blade_y = minf(min_blade_y, minf(grip.y, _tip.global_position.y))
			max_grip_error = maxf(max_grip_error, grip.distance_to(_model.palm_position(false)))
			wrong_clip += 0 if _model.animator.current_clip == clip and _model.animator.get("_instance_id") == instance else 1
			for bone: int in range(_model.skeleton.get_bone_count()):
				finite = finite and _model.skeleton.get_bone_global_pose(bone).is_finite()
			trace[tick] = tip
		elif started:
			break
	var required: Array[int] = [4, 19, 30, 38, 42] # Startup, active midpoint, and recovery through final ticks.
	var have_all: bool = true
	for tick: int in required:
		have_all = have_all and trace.has(tick)
	_check(started and start_tick == 0 and instance > 0 and have_all and trace.size() == 44,
		"%s %s sampled one real 44-tick action from startup through recovery" % [_skin, id])
	_check(finite and max_grip_error < 0.025, "%s %s finite bone/palm/blade poses; grip error %.4fm" % [_skin, id, max_grip_error])
	_check(wrong_clip == 0 and actual_clip == clip, "%s %s presents %s (got %s)" % [_skin, id, clip, actual_clip])
	print("KATANA_VISUAL skin=%s action=%s clip=%s instance=%d ticks=%d start=%d grip_error=%.4f min_blade_y=%.4f max_start_tip_delta=%.4f max_start_palm_delta=%.4f samples=%s"
		% [_skin, id, actual_clip, instance, trace.size(), start_tick, max_grip_error, min_blade_y, max_start_motion, max_start_palm_motion,
			[trace.get(4), trace.get(19), trace.get(30), trace.get(38), trace.get(42)]])
	return {"points": trace, "tip_start": max_start_motion, "palm_start": max_start_palm_motion, "min_blade_y": min_blade_y} if have_all else {}


func _compare(early: Dictionary, late: Dictionary) -> void:
	var e: Dictionary = early["points"]
	var f: Dictionary = late["points"]
	var early_recovery: Vector3 = e[42]
	var late_recovery: Vector3 = f[42]
	var late_active: Vector3 = f[19]
	var late_height_delta: float = early_recovery.y - late_recovery.y
	var recovery_drop: float = late_active.y - late_recovery.y
	_check(late_height_delta > 0.30 and recovery_drop > 0.35,
		"%s real late tip cuts lower than early and drops into recovery (%.3f, %.3fm)" % [_skin, late_height_delta, recovery_drop])
	# Broad guardrails for an adjacent sample pair, not a claim of camera-relative feel.
	_check(late["palm_start"] <= 0.45 and late["tip_start"] <= 1.10 and late["min_blade_y"] >= 0.0,
		"%s late clip does not introduce a large start snap or a blade below the floor" % _skin)


func _three_lights() -> void:
	for id: StringName in [&"light_opener", &"light_follow", &"light_finish"]:
		_tap(KEY_J)
		_check(await _wait_id(id), "%s light chain reaches %s" % [_skin, id])
		await _frames(10)
	var expected_clip: String = KagariR34Animator.VESPER_DOWN_CLIP if _model is KagariR34Model else FINISH_CLIP
	_check(_model.animator.current_clip == expected_clip, "%s third Light plays its intended finisher" % _skin)
	_tap(KEY_K)
	_check(await _wait_id(LEGACY), "%s third Light still reaches original legacy Heavy" % _skin)
	await _frames(5)
	_check(_model.animator.current_clip == BLADE_CLIP, "%s legacy Heavy remains on its original clip" % _skin)
