extends "res://tests/tools/part1_journey/veyr_from_zero.gd"
## Native observation of fresh keyboard runs. Set ASH_VEYR_CAPTURE to an empty
## output directory and ASH_PART1_TEST_HOME to a separate marked test profile.
## Arguments: mode=fresh seed=1 [reverse=1|control=1] [height=720|1080] [zoom=5|24].
## Create .ash-part1-test in a new profile directory for each run. On Windows,
## set the Godot process APPDATA to that directory. On Linux, use the marked
## test profile setup from tests/tools/part1_journey/README.md.
## From the repo root after import, run Godot with these arguments (one line):
## --path . --fixed-fps 60 --single-threaded-scene --rendering-method gl_compatibility
## --audio-driver Dummy --log-file <capture directory>/run.log
## --script res://tests/tools/capture/veyr_sprint1_capture.gd -- mode=fresh seed=1 height=720
## Add control=1 to stop the forward run at A4, or reverse=1 to take the Weir
## through court and back to A4 then A3. Optional zoom=5 or zoom=24 uses the wheel.

const CASTER_IDS: Array[String] = ["Veyr.A1.01", "Veyr.A2.03", "Veyr.A4.02",
	"Veyr.05a.01", "Veyr.05c.03", "Veyr.05e.02", "Veyr.K.03"]
const A3_ASSASSIN := "Veyr.A3.02"
const A4_CASTER := "Veyr.A4.02"
const RED_DOOR_CASTER := "Veyr.05e.02"
const A4_COVER := Vector3(-18.97, -2, -85.34)
const A4_OPEN := Vector3(-13.5, -2, -81.0)
const A3_LIMIT := 1100

var _capture_dir: String
var _frame_size := Vector2i(1280, 720)
var _reverse := false
var _forward_control := false
var _zoom := 0
var _zoom_sent := false
var _shots: Dictionary[String, bool] = {}
var _actor_spawns: Dictionary[String, bool] = {}
var _casters: Dictionary[String, bool] = {}
var _releases: Dictionary[String, int] = {}
var _bolts: Dictionary[int, String] = {}
var _colliders: Dictionary[int, String] = {}
var _assassin_damage: Dictionary[String, bool] = {}
var _a3_hit := false
var _a3_dodge_active := false
var _a3_dodge_evaded := false
var _a3_phase := -1
var _a3_wait := -1
var _a3_dodged_attack := -1
var _a4_cover := false
var _a4_open := false
var _open_hit_tick := -1
var _a4_wait := -1
var _wait_for_release: Dictionary[String, int] = {}
var _failures := 0
var _finished := false

func _is_journey_home() -> bool:
	if OS.get_name() != "Windows":
		return super._is_journey_home()
	var home := OS.get_environment("ASH_PART1_TEST_HOME").replace("\\", "/").simplify_path()
	return home.is_absolute_path() and home.length() > 10 \
		and OS.get_environment("APPDATA").replace("\\", "/").simplify_path() == home \
		and OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(home + "/") \
		and FileAccess.file_exists(home.path_join(".ash-part1-test"))

func _run() -> void:
	_capture_dir = OS.get_environment("ASH_VEYR_CAPTURE").replace("\\", "/").simplify_path()
	if not _is_journey_home() or DisplayServer.get_name() == "headless" or not _capture_dir.is_absolute_path() \
		or not DirAccess.dir_exists_absolute(_capture_dir):
		_stop("native capture needs the marked test profile and an existing absolute output directory")
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg == "height=1080":
			_frame_size = Vector2i(1920, 1080)
		elif arg == "reverse=1":
			_reverse = true
		elif arg == "control=1":
			_forward_control = true
		elif arg in ["zoom=5", "zoom=24"]:
			_zoom = int(arg.get_slice("=", 1))
	IsolatedUserConfig.begin("veyr_sprint1_capture")
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED,
		"resolution": "%dx%d" % [_frame_size.x, _frame_size.y], "render_scale": 1.0, "vsync": false})
	RenderingServer.render_loop_enabled = false
	print("VEYR_VIEW_RUN engine=", Engine.get_version_info().string, " os=", OS.get_name(),
		" renderer=", RenderingServer.get_video_adapter_name(), " reverse=", _reverse, " zoom=", _zoom)
	await super._run()

func _attach_map(s: Node) -> void:
	super._attach_map(s)
	_player.damaged.connect(_on_capture_damage)

func _plan(stage: int) -> void:
	if stage == 1 and not _reverse:
		super._plan(stage)
		return
	_tasks.clear()
	var layout: Node3D = _route.layout
	var paths: Array = ["approach", "B"] if stage == 1 else ["forge"]
	var triggers: Array[String] = ["01a", "01b", "02a", "02b", "B1", "B2", "B3", "B4", "04a", "04b", "04c",
		"05a", "05b", "05c", "05d", "05e"]
	for path: String in paths:
		for p: Vector3 in layout.path(path):
			if p == layout.point("04c"):
				_tasks.append({"use": "court_winch"})
			elif p == layout.point("B4"):
				_tasks.append({"use": "bridge_winch_forward"})
			elif p == layout.point("05c"):
				_tasks.append({"use": "machine_stop"})
			elif p == layout.point("05e"):
				_tasks.append({"use": "vault_winch"})
				for v: Vector3 in [Vector3(8.5, 8, -42), layout.point("K") + Vector3.RIGHT, Vector3(8.5, 8, -42), Vector3(0, 8, -46)]:
					_tasks.append({"walk": v})
			for group: String in triggers:
				if p == layout.point(group):
					p.z -= 1.0
					break
			_tasks.append({"walk": p})
	if stage == 1:
		for p: Vector3 in [Vector3(0, 5, -104), Vector3(-16, 5, -104), layout.point("court_a"),
			layout.point("A4_reverse") + Vector3.BACK, layout.point("A3_reverse") + Vector3.BACK]:
			_tasks.append({"walk": p})

func _use(id: String) -> void:
	if (id == "bridge_winch_forward" and _route.run.bridge_open) or (id == "vault_winch" and _route.run.vault_open):
		_task += 1
		return
	super._use(id)

func _note_run() -> void:
	super._note_run()
	if _finished:
		return
	for actor: Node3D in _arena.grunts:
		if actor.is_dead():
			continue
		var id: String = actor.get_meta(&"veyr_actor", "")
		if actor is AshCaster and id in CASTER_IDS:
			_note_caster(actor, id)
		elif actor is AshAssassin and id == A3_ASSASSIN:
			_note_assassin(actor)
	for node: Node in _arena.get_children():
		if node is AshCasterBolt and _bolts.has(node.get_instance_id()):
			_note_bolt(node)
	if last_room == "A3" and _route._labels["T04"].visible:
		_stop("Memory label visible during A3")
	if last_room == "A4" and _open_hit_tick >= 0 and _tick == _open_hit_tick + 2:
		_picture_once("A4_reverse_open_after_hit", _target())
	if last_room == "A4" and _zoom > 0 and not _zoom_sent:
		_zoom_sent = true
		_wheel(MOUSE_BUTTON_WHEEL_UP if _zoom == 5 else MOUSE_BUTTON_WHEEL_DOWN)
	if _reverse and _route.run.cleared_groups.has("A3"):
		_complete()
	elif _forward_control and _route.run.cleared_groups.has("A4"):
		_complete()
	elif not _reverse and _route.run.cleared_groups.has("05e"):
		_complete()

func _note_caster(caster: AshCaster, id: String) -> void:
	var key := "%s:%d" % [id, _route.run.active_attempt]
	if not _actor_spawns.has(key):
		_actor_spawns[key] = true
		_casters[id] = true
		if caster.scene_file_path != "res://game/campaign/veyr/art/ash_caster.tscn" or not is_equal_approx(caster.model.head_scale, 0.62):
			_failures += 1
		print("VEYR_ROLE tick=", _tick, " actor=", id, " reverse=", _route.field.is_reverse(),
			" hp=", caster.receiver.health, " head=", caster.model.head_scale, " scene=", caster.scene_file_path,
			" model=", caster.model.model.resource_path, " staff=", caster.model.main_hand.resource_path,
			" teaching_cover=", caster.get_meta(&"teaching_cover", Vector3.INF))
		_picture_once(id + "_spawn", caster)
	if caster.state == AshCaster.State.WINDUP and caster.get_threat().in_cue:
		_picture_once(id + "_warning", caster)
	var bolt := caster.last_bolt
	if is_instance_valid(bolt) and not _bolts.has(bolt.get_instance_id()):
		_bolts[bolt.get_instance_id()] = id
		_releases[id] = _releases.get(id, 0) + 1
		bolt.tree_exiting.connect(_bolt_exit.bind(bolt, id), CONNECT_ONE_SHOT)
		print("VEYR_RELEASE tick=", _tick, " actor=", id, " count=", _releases[id],
			" speed=", bolt.velocity.length(), " damage=", bolt.damage, " radius=", bolt.hit_radius,
			" at=", bolt.global_position, " toward=", bolt.velocity.normalized(),
			" clip=", caster.model.animation_player.current_animation)
		_picture_once(id + "_release", caster)
	if id == A4_CASTER and _zoom > 0 and is_equal_approx(_arena.camera_rig.camera.size, float(_zoom)):
		_picture_once("A4_zoom_%d" % _zoom, caster)

func _note_bolt(bolt: AshCasterBolt) -> void:
	var query := PhysicsRayQueryParameters3D.create(bolt.global_position, bolt.global_position + bolt.velocity / 60.0, 1)
	var hit := bolt.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var id := bolt.get_instance_id()
	var collider: Node = hit.collider
	_colliders[id] = String(collider.name)
	if _reverse and _bolts[id] == A4_CASTER and collider.name == &"A4Cover" and bolt.last_result.is_empty():
		_picture_once("A4_reverse_bolt_at_pillar", bolt)
	elif _bolts[id] == "Veyr.A1.01" and collider.name == &"A1Cover" and bolt.last_result.is_empty():
		_picture_once("A1_bolt_at_pillar", bolt)

func _bolt_exit(bolt: AshCasterBolt, actor: String) -> void:
	var collider: String = _colliders.get(bolt.get_instance_id(), "")
	print("VEYR_BOLT_END tick=", _tick, " actor=", actor, " result=", bolt.last_result, " collider=", collider)
	if _reverse and actor == A4_CASTER and collider == "A4Cover" and bolt.last_result == "cover":
		_a4_cover = true

func _note_assassin(assassin: AshAssassin) -> void:
	var key := "%s:%d" % [A3_ASSASSIN, _route.run.active_attempt]
	if not _actor_spawns.has(key):
		_actor_spawns[key] = true
		if assassin.scene_file_path != "res://game/enemy/assassin/assassin.tscn" or not is_equal_approx(assassin.model.head_scale, 0.62):
			_failures += 1
		print("VEYR_ROLE tick=", _tick, " actor=", A3_ASSASSIN, " reverse=", _route.field.is_reverse(),
			" hp=", assassin.receiver.health, " head=", assassin.model.head_scale, " scene=", assassin.scene_file_path)
		_picture_once("A3_mixed_watch", assassin)
	if assassin.state != _a3_phase:
		_a3_phase = assassin.state
		print("VEYR_ASSASSIN_PHASE tick=", _tick, " phase=", assassin.get_state_label(),
			" attacks=", assassin.attacks_started, " locked=", assassin.get("_locked"), " result=", assassin.last_attack_result)
		if assassin.state == AshAssassin.State.ACTIVE:
			_picture_once("A3_lunge", assassin)
		elif assassin.state == AshAssassin.State.RECOVERY:
			_picture_once("A3_recovery", assassin)
			if _a3_dodge_active and _a3_dodged_attack == assassin.attacks_started and assassin.last_attack_result == "miss":
				_a3_dodge_evaded = true
				print("VEYR_ASSASSIN_EVADED tick=", _tick, " attacks=", assassin.attacks_started, " result=miss")
	if assassin.state == AshAssassin.State.ACTIVE and _a3_dodged_attack == assassin.attacks_started and _player.get("_dodge_left") > 0:
		_a3_dodge_active = true
		_picture_once("A3_dodge_active", assassin)
	if assassin.state == AshAssassin.State.WINDUP and assassin.get_threat().in_cue:
		_picture_once("A3_warning", assassin)

func _on_capture_damage(result: Dictionary) -> void:
	var outcome: String = result.outcome
	if last_room == "A3" and result.attack == "assassin_lunge":
		_assassin_damage[outcome] = true
		print("VEYR_ASSASSIN_CONTACT tick=", _tick, " outcome=", outcome, " hp=", result.health)
		_picture_once("A3_" + outcome, _target())
	elif last_room == "A4" and _reverse and result.attack == "caster_bolt" and outcome == "hit":
		_a4_open = true
		_open_hit_tick = _tick
		print("VEYR_OPEN_CONTACT tick=", _tick, " outcome=", outcome, " hp=", result.health)
		_picture_once("A4_reverse_open_hit", _target())

func _see_hit(body: Node, event: Dictionary) -> void:
	super._see_hit(body, event)
	if last_room == "A3" and body.get_meta(&"veyr_actor", "") == A3_ASSASSIN and float(event.get("damage", 0.0)) > 0.0:
		_a3_hit = true
		print("VEYR_ASSASSIN_COUNTER tick=", _tick, " damage=", event.damage, " style=", event.style_event)
		_picture_once("A3_player_hit", body as Node3D)

func _think() -> void:
	if _finished:
		return
	if last_room == "05e" and _releases.get(RED_DOOR_CASTER, 0) == 1 and _player.health > 30:
		for node: Node in _arena.get_children():
			if not node is AshCasterBolt or _bolts.get(node.get_instance_id(), "") != RED_DOOR_CASTER:
				continue
			var bolt := node as AshCasterBolt
			var axis := bolt.velocity.normalized()
			var offset := _flat(bolt.global_position)
			if bolt.last_result.is_empty() and axis.dot(offset) < 0.0 and not bolt.is_queued_for_deletion():
				var aim_line := offset - axis * axis.dot(offset)
				_steer(aim_line if aim_line.length() > bolt.hit_radius * 0.5 else Vector3.ZERO)
				_hold(KEY_L, true)
				_run_queue()
				return
	var target := _target()
	if last_room == "A3" and not _assassin_damage.has("dodge") and not _a3_dodge_evaded and target != null:
		if _a3_wait < 0:
			_a3_wait = _tick
			_release_all()
		if _tick - _a3_wait < A3_LIMIT and _player.health > 25:
			_wait_assassin()
			return
	if _reverse and last_room == "A4" and target is AshCaster and not (_a4_open and _a4_cover):
		if _a4_wait < 0:
			_a4_wait = _tick
			_release_all()
		if _tick - _a4_wait < 420 and _player.health > 25:
			var off := _flat(A4_OPEN if _a4_cover else A4_COVER)
			if off.length() > 0.2:
				_walk_toward(off)
			else:
				_steer(Vector3.ZERO)
			_run_queue()
			return
	if not _reverse and target is AshCaster and last_room in ["A1", "A2", "A4", "05a", "05c", "05e", "K"]:
		var id: String = target.get_meta(&"veyr_actor")
		if not _releases.has(id) and not _wait_for_release.has(id):
			_wait_for_release[id] = _tick
			_release_all()
		if not _releases.has(id) and _tick - int(_wait_for_release[id]) < 240 and _player.health > 30:
			_steer(Vector3.ZERO)
			_hold(KEY_L, true)
			_run_queue()
			return
	super._think()

func _wait_assassin() -> void:
	_run_queue()
	for actor: Node3D in _arena.grunts:
		if not actor is AshAssassin or actor.is_dead():
			continue
		var assassin := actor as AshAssassin
		var off := _flat(assassin.global_position)
		var threat: Dictionary = assassin.get_threat()
		var recovered := _shots.has("A3_recovery")
		var seconds: float = threat.seconds_to_strike
		var preparing_dodge: bool = recovered and bool(threat.threatening) and seconds < 0.4
		if not _reverse:
			_hold(KEY_L, recovered and not preparing_dodge)
		var timing := 0.245 if _reverse else 0.29
		if preparing_dodge and seconds > 0.21 and seconds <= timing and _player.get("_hitstun_left") == 0 \
			and _a3_dodged_attack != assassin.attacks_started:
			_a3_dodged_attack = assassin.attacks_started
			_a3_dodge_active = false
			var side := off.cross(Vector3.UP)
			if _reverse:
				_steer(off)
			else:
				_steer(side if side.x * (_player.motor.global_position.x + 16.0) < 0.0 else -side)
			_press(KEY_F)
			_run_queue()
			print("VEYR_ASSASSIN_DODGE_KEY tick=", _tick, " sec=", threat.seconds_to_strike)
		elif not threat.threatening and off.length() > 2.3:
			_walk_toward(off)
		else:
			_steer(Vector3.ZERO)
		return

func _wheel(button: MouseButton) -> void:
	for i in 24:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = true
		event.position = root.get_visible_rect().size * 0.5
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func _picture_once(label: String, subject: Node3D) -> void:
	if _shots.has(label):
		return
	_shots[label] = true
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var name := "%05d-%s.png" % [_tick, label]
	var rig: AshCombatCamera = _arena.camera_rig
	var window := DisplayServer.window_get_size()
	if image == null or image.get_size() != _frame_size or window != _frame_size \
		or not is_equal_approx(root.scaling_3d_scale, 1.0) or image.save_png(_capture_dir.path_join(name)) != OK:
		_failures += 1
		printerr("VEYR_IMAGE_FAIL ", label, " window=", window, " scale=", root.scaling_3d_scale)
		return
	var camera: Camera3D = rig.camera
	var to_pixels := Vector2(window) / root.get_visible_rect().size
	var hero_px := camera.unproject_position(_player.motor.global_position) * to_pixels
	var subject_px := camera.unproject_position(subject.global_position) * to_pixels if is_instance_valid(subject) else Vector2.INF
	print("VEYR_IMAGE tick=", _tick, " file=", name, " group=", last_room, " zoom=", camera.size,
		" boom=", rig.get_camera_snapshot().actual_boom, " window=", window, " image=", image.get_size(),
		" scale=", root.scaling_3d_scale, " hero_px=", hero_px, " subject_px=", subject_px,
		" hero=", _player.motor.global_position, " hp=", _player.health, " objective=", _route._hint.text)

func _complete() -> void:
	_finished = true
	_release_all()
	var expected: Array = [A4_CASTER] if _reverse else (CASTER_IDS.slice(0, 3) if _forward_control else CASTER_IDS)
	var no_missing_roles := expected.all(func(id: String) -> bool: return _casters.has(id))
	var no_missing_releases := expected.all(func(id: String) -> bool: return _releases.has(id))
	var route_ok: bool = _route.run.cleared_groups.has("A3") and _route.run.cleared_groups.has("A4")
	if not _reverse and not _forward_control:
		route_ok = route_ok and _route.run.cleared_groups.has("K") and not _route.run.opened_chests.has("T03")
	var limits_ok := _zoom == 0 or _shots.has("A4_zoom_%d" % _zoom)
	var a3_response := _assassin_damage.has("dodge") or _a3_dodge_evaded
	var observation_ok := _shots.has("A3_warning") and _shots.has("A3_lunge") and _shots.has("A3_recovery") and _a3_hit \
		and (a3_response and _a4_cover and _a4_open if _reverse else a3_response or _assassin_damage.has("hit"))
	print("VEYR_CAPTURE_RESULT reverse=", _reverse, " route=", route_ok, " roles=", no_missing_roles, " zoom=", limits_ok,
		" observations=", observation_ok, " assassin=", _assassin_damage, " assassin_counter=", _a3_hit, " evaded=", _a3_dodge_evaded,
		" covered=", _a4_cover, " open_hit=", _a4_open, " releases=", _releases,
		" shots=", _shots.size(), " tick=", _tick, " deaths=", _deaths, " hits=", hits, " keys=", keys_sent)
	quit(0 if _failures == 0 and route_ok and no_missing_roles and no_missing_releases and limits_ok and observation_ok else 1)
