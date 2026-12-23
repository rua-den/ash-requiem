extends "res://tests/playtest/support/smoke_base.gd"

# R-3-03: real bound camera and real chain actions, with controllable eligible cue stubs.
const PLAYER := preload("res://game/player/player_combat.tscn")
const CAMERA := preload("res://game/camera/combat_camera.tscn")
const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const BACK := Vector3(0.7071068, 0.0, 0.7071068)
const SIDE := Vector3(0.7071068, 0.0, -0.7071068)
const LOW_ID := 712
const HIGH_ID := 723

var _host: Node3D
var _player: Node3D
var _rig: AshCombatCamera
var _performed: Array[int] = []
var _links: Array[int] = []

func _run() -> void:
	IsolatedUserConfig.begin("chain_issen_targeting_smoke")
	await _trial("equal high first", LOW_ID)
	await _trial("equal low first", LOW_ID)
	# Tight but strictly unequal: approximation must not turn an earlier cue into a tie.
	await _trial("unequal high earlier", HIGH_ID)
	await _trial("visible fallback", LOW_ID)
	await _trial("all offscreen", 0)
	await _trial("unbound camera", HIGH_ID)
	await _trial("wall-blocked fallback", LOW_ID)
	await _trial("wall-blocked only", 0)
	await _shake_edge(0, true)
	await _shake_edge(100, true)
	await _shake_edge(0, false)
	await _shake_edge(100, false)
	await _projection_parity()
	await _first_strike("first equal high first", LOW_ID)
	await _first_strike("first equal low first", LOW_ID)
	await _first_strike("first unequal high earlier", HIGH_ID)
	await _first_strike("first visible fallback", LOW_ID)
	await _first_strike("first all offscreen", 0)
	await _first_strike("first unbound camera", HIGH_ID)
	await _first_strike("first feet below view", HIGH_ID)
	IsolatedUserConfig.end()
	_finish("CHAIN_ISSEN_TARGETING_SMOKE")

func _setup(zoom: float, use_camera: bool, open_chain: bool = true) -> void:
	_host = Node3D.new()
	root.add_child(_host)
	_add_box(Vector3(0, -0.5, 0), Vector3(22, 1, 22))
	_player = PLAYER.instantiate() as Node3D
	_host.add_child(_player)
	input_target = _player
	_rig = CAMERA.instantiate() as AshCombatCamera
	_host.add_child(_rig)
	_rig.bind_anchors(_player.motor, null, 0.0)
	# Inspect an allowed zoom immediately; don't write settings or disable camera physics.
	_rig.set_process(false)
	_rig.camera.size = zoom
	if use_camera:
		var selector := AshTargetSelector.new()
		_host.add_child(selector)
		_player.configure_targeting(selector, _rig, [])
	_performed.clear()
	_links.clear()
	_player.issen_performed.connect(func(_kind: String, target: Node) -> void: _performed.append(target.stable_id))
	_player.issen_chain.connect(func(count: int, _kind: String, target: Node) -> void:
		if count == 2:
			_links.append(target.stable_id)
	)
	await _frames(12)
	if not open_chain:
		return
	var first := _spawn(601, SIDE * 2.3, 0.2)
	_player.set_target_candidates([first])
	await _open_cues([first])
	_tap(KEY_F)
	await _frames(15)
	first.threatening = false
	first.in_cue = false
	await _frames(14)
	_check(_performed == [601] and _player.chain_count() == 1 and _player._chain_open(), "real initial Issen opens chain")

func _add_box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_host.add_child(body)
	return body

func _spawn(id: int, offset: Vector3, seconds: float) -> Node3D:
	var stub := STUB.new() as Node3D
	stub.stable_id = id
	stub.seconds_to_strike = seconds
	_host.add_child(stub)
	var origin: Vector3 = _player.motor.global_position
	stub.global_position = Vector3(origin.x, 0.0, origin.z) + offset
	return stub

func _open_cues(roster: Array) -> void:
	for stub: Node3D in roster:
		stub.threatening = true
	await _frames(3)
	for stub: Node3D in roster:
		stub.in_cue = true
	await _frames(2)

func _trial(label: String, expected: int) -> void:
	var offscreen := label in ["visible fallback", "all offscreen", "unbound camera"]
	var blocked := label.begins_with("wall-blocked")
	var earlier := label == "unequal high earlier" or offscreen or blocked
	await _setup(AshCombatCamera.ZOOM_MIN if offscreen else AshCombatCamera.ZOOM_DEFAULT, label != "unbound camera")
	var hi_seconds := 0.15 if offscreen or blocked else (0.1999999 if earlier else 0.2)
	var hi := _spawn(HIGH_ID, BACK * (3.45 if offscreen else 2.2), hi_seconds)
	var lo := _spawn(LOW_ID, -BACK * (1.75 if offscreen else 2.2), 0.2)
	var roster: Array[Node3D] = [hi, lo]
	if label in ["equal low first", "unequal high earlier"]:
		roster.reverse()
	if label in ["all offscreen", "wall-blocked only"]:
		roster = [hi]
	if blocked:
		var origin: Vector3 = _player.motor.global_position
		var wall := _add_box(origin + BACK * 1.1, Vector3(0.25, 3.0, 0.25))
		_rig.occlusion_excludes.append(wall.get_rid())  # sweep/LOS blocker, not camera occlusion
	_player.set_target_candidates(roster)
	await _open_cues(roster)
	var hi_obs := _rig.get_viewport_observation(hi.global_position)
	var lo_obs := _rig.get_viewport_observation(lo.global_position)
	_check(bool(hi_obs.on_screen) == not offscreen and bool(lo_obs.on_screen), "%s: actual camera projection" % label)
	var hi_path: bool = _player._issen_path_clear("true", hi.global_position)
	var lo_path: bool = _player._issen_path_clear("true", lo.global_position)
	_check(hi_path == not blocked and lo_path, "%s: actual traversal query" % label)
	var before: Vector3 = _player.motor.global_position
	var view_before := _rig.get_camera_snapshot()
	var picked: Node = _player._issen_candidate()
	var picked_id: int = picked.stable_id if picked != null else 0
	_check(picked_id == expected, "%s: selected stable ID %d (expected %d)" % [label, picked_id, expected])
	_check(_player.motor.global_position == before and _rig.get_camera_snapshot() == view_before, "%s: query is non-mutating" % label)
	_tap(KEY_F)
	await _frames(2)
	var transitioned: String = _player.get_state_label()
	if expected == 0:
		_check(transitioned == "dodge" and _player._issen_left == 0, "%s: ordinary dodge, no Issen travel" % label)
	await _frames(16)
	var expected_links: Array[int] = []
	if expected != 0:
		expected_links.append(expected)
	var target_calls: Array[int] = [hi.issen_calls.size(), lo.issen_calls.size()]
	var expected_calls: Array[int] = [int(expected == HIGH_ID), int(expected == LOW_ID)]
	var after: Vector3 = _player.motor.global_position
	print("CHAIN_TARGET %s high_t=%.7f low_t=%.7f on_screen=%s/%s path=%s/%s pick=%d hits=%s links=%s state=%s travel=%.3f" % [
		label, hi.seconds_to_strike, lo.seconds_to_strike, hi_obs.on_screen, lo_obs.on_screen, hi_path, lo_path,
		picked_id, target_calls, _links, transitioned, Vector2(after.x - before.x, after.z - before.z).length()
	])
	_check(_links == expected_links and _performed.size() == 1 + expected_links.size() and target_calls == expected_calls,
		"%s: damage and chain credit only to expected visible eligible target" % label)
	_host.queue_free()
	await _frames(3)


func _shake_edge(percent: int, inside: bool) -> void:
	await _setup(AshCombatCamera.ZOOM_MIN, true)
	var target := _spawn(HIGH_ID, BACK * 2.0, 0.15)
	_player.set_target_candidates([target])
	await _open_cues([target])
	# Hold the verified logical rig pose; only the real presentation shake is allowed to change.
	_rig.set_physics_process(false)
	GameSettings.set_shake_percent(0)
	_rig.apply_shake(1.0 / 60.0)
	var origin: Vector3 = _player.motor.global_position
	origin.y = 0.0
	var lo := 1.5
	var hi := 3.49
	var wanted := 0.990 if inside else 1.010
	for i in 16:
		var mid := (lo + hi) * 0.5
		var probe := _rig.get_viewport_observation(origin + BACK * mid)
		if float(probe.normalized.y) > wanted:
			hi = mid
		else:
			lo = mid
	target.global_position = origin + BACK * lo
	var initial := _rig.get_viewport_observation(target.global_position)
	var tag := "shake=%d inside=%s" % [percent, inside]
	_check(absf(float(initial.normalized.y) - wanted) < 0.001 and lo < _player._issen_range()
		and _player._issen_path_clear("true", target.global_position), "%s: near-edge target is physically reachable" % tag)
	_check((_player._issen_candidate() == target) == inside, "%s: unshaken query" % tag)
	GameSettings.set_shake_percent(percent)
	var shifted := initial
	for i in 24:
		AshCombatCamera.request_shake(1.0)
		_rig.apply_shake(1.0 / 60.0)
		shifted = _rig.get_viewport_observation(target.global_position)
		if bool(shifted.on_screen) != inside or percent == 0:
			break
	var offset := Vector2(_rig.camera.h_offset, _rig.camera.v_offset)
	var display_crossed := bool(shifted.on_screen) != inside
	_check(display_crossed == (percent == 100), "%s: actual presentation crosses edge only for the active shake test" % tag)
	var unchanged := _rig.get_camera_snapshot()
	_check((_player._issen_candidate() == target) == inside and _rig.get_camera_snapshot() == unchanged
		and Vector2(_rig.camera.h_offset, _rig.camera.v_offset) == offset, "%s: logical query ignores shake and preserves display" % tag)
	_tap(KEY_F)
	await _frames(2)
	var action: String = _player.get_state_label()
	await _frames(16)
	var expected_action := "issen" if inside else "dodge"
	var expected_links: Array[int] = []
	if inside:
		expected_links.append(HIGH_ID)
	_check(action == expected_action and target.issen_calls.size() == int(inside) and _links == expected_links,
		"%s: key action, damage and link credit independent of camera shake" % tag)
	GameSettings.set_shake_percent(0)
	_rig.apply_shake(1.0 / 60.0)
	_check(is_zero_approx(_rig.camera.h_offset) and is_zero_approx(_rig.camera.v_offset)
		and bool(_rig.get_viewport_observation(target.global_position).on_screen) == inside,
		"%s: visual projection recovers without a permanent camera shift" % tag)
	print("CHAIN_SHAKE %s offsets=%s rendered_v=%.5f changed_to=%.5f action=%s hits=%d links=%s" % [
		tag, offset, initial.normalized.y, shifted.normalized.y, action, target.issen_calls.size(), _links
	])
	_host.queue_free()
	await _frames(3)

func _projection_parity() -> void:
	await _setup(AshCombatCamera.ZOOM_MIN, true)
	_rig.set_physics_process(false)
	var camera := _rig.camera
	var viewport := root.get_visible_rect().size
	# Points on both sides of all four edges, plus one in view and one closer than the near plane.
	# World anchor points come from the engine's unshaken camera, not copied combat projection math.
	var screen: Array[Vector2] = [Vector2(0.01, 0.5), Vector2(-0.01, 0.5), Vector2(0.99, 0.5),
		Vector2(1.01, 0.5), Vector2(0.5, 0.01), Vector2(0.5, -0.01), Vector2(0.5, 0.99),
		Vector2(0.5, 1.01), Vector2(0.5, 0.5)]
	for keep: Camera3D.KeepAspect in [Camera3D.KEEP_HEIGHT, Camera3D.KEEP_WIDTH]:
		camera.keep_aspect = keep
		GameSettings.set_shake_percent(0)
		_rig.apply_shake(1.0 / 60.0)
		var points: Array[Vector3] = []
		for p: Vector2 in screen:
			points.append(camera.project_position(p * viewport, 10.0))
		points.append(camera.project_position(viewport * 0.5, camera.near * 0.5))
		var expected: Array[bool] = []
		for i in points.size():
			var p := points[i]
			var oracle := bool(_rig.get_viewport_observation(p).on_screen)
			_check(oracle == (i % 2 == 0), "camera engine oracle fixture case %d/%d" % [keep, i])
			expected.append(oracle)
			_check(_rig.is_in_logical_viewport(p) == oracle, "unshaken projection agrees with engine case %d/%d" % [keep, i])
		var edge_flips: Dictionary = {}
		GameSettings.set_shake_percent(100)
		for pulse in 10:
			AshCombatCamera.request_shake(1.0)
			_rig.apply_shake(1.0 / 60.0)
			var h := camera.h_offset
			var v := camera.v_offset
			for i in points.size():
				var p := points[i]
				if bool(_rig.get_viewport_observation(p).on_screen) != expected[i]:
					edge_flips[i] = true
				_check(_rig.is_in_logical_viewport(p) == expected[i], "logical edge ignores asymmetric offsets %d/%d/%d" % [keep, pulse, i])
			_check(camera.h_offset == h and camera.v_offset == v, "projection leaves actual h/v offsets intact")
		var edges: Array = edge_flips.keys()
		edges.sort()
		_check(edges == [0, 1, 2, 3, 4, 5, 6, 7], "real h/v shake crosses both directions at each edge (keep=%d): %s" % [keep, edges])
		GameSettings.set_shake_percent(0)
		_rig.apply_shake(1.0 / 60.0)
		for i in points.size():
			_check(_rig.is_in_logical_viewport(points[i]) == expected[i]
				and bool(_rig.get_viewport_observation(points[i]).on_screen) == expected[i], "visual and logical projection recover %d/%d" % [keep, i])
		print("CHAIN_PROJECTION viewport=%s keep_aspect=%d edge_flips=%s near_reject=%s" % [
			viewport, keep, edges, not _rig.is_in_logical_viewport(points[-1])
		])
	_host.queue_free()
	await _frames(3)

## R-3-03: the first Issen (no chain yet) ties by stable ID and ignores threats the player cannot see.
func _first_strike(label: String, expected: int) -> void:
	var offscreen := label.ends_with("offscreen") or label.ends_with("visible fallback") or label.ends_with("unbound camera")
	var edge := label.ends_with("feet below view")
	await _setup(AshCombatCamera.ZOOM_MIN if offscreen or edge else AshCombatCamera.ZOOM_DEFAULT, not label.ends_with("unbound camera"), false)
	var earlier := offscreen or label.ends_with("high earlier")
	var hi := _spawn(HIGH_ID, BACK * (3.45 if offscreen else 2.2), 0.15 if earlier else 0.2)
	var lo := _spawn(LOW_ID, -BACK * (1.75 if offscreen else 2.2), 0.2)
	var roster: Array[Node3D] = [hi, lo]
	if label.ends_with("low first") or label.ends_with("high earlier"):
		roster.reverse()
	if label.ends_with("all offscreen") or edge:
		roster = [hi]
	if edge:
		# Feet just under the bottom edge, body still in view: the player sees it, so it must answer.
		_rig.set_physics_process(false)
		var origin: Vector3 = _player.motor.global_position
		origin.y = 0.0
		var near := 1.0
		var far := 3.49
		for i in 20:
			var mid := (near + far) * 0.5
			if float(_rig.get_viewport_observation(origin + BACK * mid).normalized.y) > 1.01:
				far = mid
			else:
				near = mid
		hi.global_position = origin + BACK * far
		_check(not _rig.is_in_logical_viewport(hi.global_position) and _rig.is_in_logical_viewport(hi.global_position + Vector3.UP)
			and far < _player._issen_range(), "%s: fixture straddles the view edge" % label)
	if offscreen:
		# A tighter view than the game allows, so the far threat is out of sight from feet to head.
		_rig.camera.size = 3.5
		for height: float in [0.0, 1.0, 1.7]:
			_check(not bool(_rig.get_viewport_observation(hi.global_position + Vector3.UP * height).on_screen),
				"%s: far threat hidden at %.1f m" % [label, height])
		_check(bool(_rig.get_viewport_observation(lo.global_position).on_screen), "%s: near threat stays visible" % label)
	_player.set_target_candidates(roster)
	await _open_cues(roster)
	var picked: Node = _player._issen_candidate()
	var picked_id: int = picked.stable_id if picked != null else 0
	_check(picked_id == expected, "%s: selected stable ID %d (expected %d)" % [label, picked_id, expected])
	_tap(KEY_F)
	await _frames(18)
	var expected_performed: Array[int] = []
	if expected != 0:
		expected_performed.append(expected)
	_check(_performed == expected_performed, "%s: the Issen lands on the expected target %s" % [label, _performed])
	_host.queue_free()
	await _frames(3)
