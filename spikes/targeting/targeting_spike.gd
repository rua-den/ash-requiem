extends Node3D

const RULES = preload("res://spikes/targeting/targeting_rules.gd")
const MODES := ["MANUAL", "SOFT", "LOCK"]
var rules = RULES.new()
var fixture := 1
var tick := 0
var raw_aim := Vector2.UP
var _stick := Vector2.ZERO
var _stick_suppressed := false
var candidates: Array = []
var sample := {}
var sample_count := 0
var sample_device := "NONE"
var ray_count := 0
var _probe_mode := false
var _held := {}
var _suppressed := {}
var _edges := {}
var _pending_fixture := -1
var _pending_mode := -1
var _reset_pending := false
var _player: Node3D
var _camera: Camera3D
var _hud: Label
var _targets: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _wall: StaticBody3D
var _arrow: MeshInstance3D
var _raw_arrow: MeshInstance3D
var _crossing_tick := 0
var _fixture5_offscreen := false
var _fixture6_disabled := false
var _focus_lost_feedback := false

func _ready() -> void:
	_build_scene(); reset_fixture()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for key in _held:
			_suppressed[key] = true
		_held.clear()
		_edges.clear()
		_pending_mode = -1
		_pending_fixture = -1
		_reset_pending = false
		_focus_lost_feedback = true
		_stick = Vector2.ZERO
		_stick_suppressed = true
		raw_aim = Vector2.UP
		rules.reset()
		sample.clear()
		sample["reason"] = "FOCUS_LOST"
		print("AR_P1_F02_FOCUS_LOST tick=%d fixture=F%d mode=%s" % [tick, fixture, rules.mode])

func _physics_process(_delta: float) -> void:
	if not _probe_mode: _advance_tick()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var e := event as InputEventKey
		if e.echo: return
		var key := e.physical_keycode; var name := str(key)
		if e.pressed:
			if _suppressed.has(name): return
			var fresh := not _held.has(name)
			_held[name] = true
			if not fresh: return
			_edges[name] = true
			if key >= KEY_F1 and key <= KEY_F6: set_fixture(int(key - KEY_F1) + 1)
			elif key >= KEY_1 and key <= KEY_3: set_mode(int(key - KEY_1))
			elif key == KEY_R: _reset_pending = true
			elif key == KEY_X: _edges["DIAG_X"] = true
			elif key == KEY_C: _edges["DIAG_C"] = true
		else: _held.erase(name); _suppressed.erase(name)
	elif event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if m.axis == JOY_AXIS_LEFT_X: _stick.x = m.axis_value
		if m.axis == JOY_AXIS_LEFT_Y: _stick.y = m.axis_value
		if _stick.length() < 0.25:
			_stick_suppressed = false
		elif not _stick_suppressed:
			raw_aim = _stick.normalized()
	elif event is InputEventJoypadButton:
		var b := event as InputEventJoypadButton
		var button_name := "JOY_%d" % b.button_index
		if b.pressed:
			if _suppressed.has(button_name) or _held.has(button_name): return
			_held[button_name] = true; _edges[button_name] = true
		else:
			_held.erase(button_name); _suppressed.erase(button_name)

func set_probe_mode(enabled: bool) -> void:
	_probe_mode = enabled; set_physics_process(not enabled)
func get_rules(): return rules
func get_snapshot() -> Dictionary: return sample.duplicate(true)
func step_probe() -> void: _advance_tick()
func set_fixture(index: int) -> void: _pending_fixture = clampi(index, 1, 6); _edges.clear()
func set_mode(index: int) -> void: _pending_mode = clampi(index, 0, 2); _edges.clear()
func reset_fixture() -> void: _reset_pending = true

func _advance_tick() -> void:
	tick += 1
	if _reset_pending:
		_reset_pending = false
		_pending_fixture = -1
		_pending_mode = -1
		for key in _held:
			_suppressed[key] = true
		_held.clear()
		_edges.clear()
		raw_aim = Vector2.UP
		_stick_suppressed = _stick.length() >= 0.25
		_stick = Vector2.ZERO
		rules.set_mode("MANUAL")
		rules.reset()
		sample.clear()
		sample_device = "NONE"
		_fixture5_offscreen = false
		_fixture6_disabled = false
		_crossing_tick = 0
		fixture = 1
		_apply_fixture(1)
	if _pending_fixture >= 0:
		fixture = _pending_fixture; _pending_fixture = -1; rules.reset(); _apply_fixture(fixture)
	if _pending_mode >= 0: rules.set_mode(MODES[_pending_mode]); _pending_mode = -1
	if bool(_edges.get("DIAG_X", false)):
		if fixture == 4:
			_wall.visible = not _wall.visible
			(_wall.get_child(0) as CollisionShape3D).disabled = not _wall.visible
		elif fixture == 5:
			_fixture5_offscreen = not _fixture5_offscreen
		elif fixture == 3:
			_crossing_tick = 0
	if bool(_edges.get("DIAG_C", false)) and fixture == 6: _fixture6_disabled = not _fixture6_disabled
	if fixture == 3: _crossing_tick += 1
	var keyboard := Vector2(float(bool(_held.get(str(KEY_D), false))) - float(bool(_held.get(str(KEY_A), false))), float(bool(_held.get(str(KEY_S), false))) - float(bool(_held.get(str(KEY_W), false))))
	if keyboard.length() > 0.0: raw_aim = keyboard.normalized()
	var sample_edge := bool(_edges.get(str(KEY_J), false)) or bool(_edges.get("JOY_%d" % JOY_BUTTON_A, false))
	if sample_edge: sample_device = "JOYPAD" if bool(_edges.get("JOY_%d" % JOY_BUTTON_A, false)) else "KEYBOARD"
	var lock_edge := bool(_edges.get(str(KEY_Q), false)) or bool(_edges.get("JOY_%d" % JOY_BUTTON_RIGHT_SHOULDER, false))
	var cycle_edge := bool(_edges.get(str(KEY_E), false)) or bool(_edges.get("JOY_%d" % JOY_BUTTON_LEFT_SHOULDER, false))
	_update_candidates()
	var lock_invalidated := rules.invalidate_lock(candidates)
	if not lock_invalidated and lock_edge and rules.mode == "LOCK":
		if rules.locked_id == "": rules.acquire(candidates, raw_aim, tick)
		else: rules.release()
	if not lock_invalidated and cycle_edge and rules.mode == "LOCK": rules.cycle(candidates, tick)
	var result: Dictionary = rules.evaluate(candidates, raw_aim, tick)
	if sample_edge: sample_count += 1
	sample = _snapshot(result); _edges.clear(); _update_visuals(); _update_hud()
	if _focus_lost_feedback:
		sample["reason"] = "FOCUS_LOST"
		_focus_lost_feedback = false
	if sample_edge: print("AR_P1_F02_SAMPLE tick=%d scenario=F%d expected=DECLARED actual=%s mode=%s device=%s latency=%d score=%0.6f ray=%d correction=%0.3f" % [tick, fixture, sample.current_id, sample.mode, sample_device, sample.latency_ticks, sample.score, sample.ray_count, sample.correction_deg])

func _snapshot(result: Dictionary) -> Dictionary:
	var score := 0.0
	for c in result.get("soft", []):
		if String(c.id) == String(result.current_id): score = float(c.score)
	var listed: Array = []
	for item in result.get("candidates", []):
		var copy: Dictionary = item.duplicate(true)
		for soft_item in result.get("soft", []):
			if String(soft_item.id) == String(copy.id): copy["score"] = soft_item.score
		listed.append(copy)
	return {"tick": tick, "fixture": fixture, "mode": result.mode, "current_id": result.current_id, "locked_id": result.locked_id, "challenger_id": result.challenger_id, "challenger_ticks": result.challenger_ticks, "raw": result.raw, "resolved": result.resolved, "reason": result.reason, "lost_reason": result.get("lost_reason", ""), "latency_ticks": result.get("latency_ticks", 0), "correction_deg": rad_to_deg(result.raw.angle_to(result.resolved)), "ray_count": ray_count, "score": score, "candidates": listed, "sample_count": sample_count, "sample_device": sample_device}

func _apply_fixture(index: int) -> void:
	var positions := {1: [Vector3(0, 0, -4)], 2: [Vector3(-2, 0, -4), Vector3(2, 0, -4)], 3: [Vector3(-2, 0, -4), Vector3(0, 0, -5), Vector3(2, 0, -4)], 4: [Vector3(0, 0, -4), Vector3(3, 0, -4)], 5: [Vector3(0, 0, -4), Vector3(5.5, 0, -2), Vector3(0, 0, 3)], 6: [Vector3(0, -2.0, -4), Vector3(0, 2.1, -2.0), Vector3(2, 0, -4)]}
	for i in _targets.size():
		_targets[i].visible = i < positions[index].size(); _labels[i].visible = _targets[i].visible
		if _targets[i].visible: _targets[i].position = positions[index][i]
	_crossing_tick = 0
	_fixture5_offscreen = false
	_fixture6_disabled = false
	_wall.visible = index == 4; (_wall.get_child(0) as CollisionShape3D).disabled = index != 4

func _update_candidates() -> void:
	candidates.clear()
	ray_count = 0
	for i in _targets.size():
		if not _targets[i].visible: continue
		if fixture == 3 and i == 1:
			_targets[i].position.x = -2.0 + float(_crossing_tick % 120) * 4.0 / 119.0
		if fixture == 5 and i == 1: _targets[i].position = Vector3(7.9, 0.0, 0.0) if _fixture5_offscreen else Vector3(5.5, 0.0, -2.0)
		var p := _targets[i].global_position; var delta := p - _player.global_position; var screen := _camera.unproject_position(p); var size := get_viewport().get_visible_rect().size
		var behind := _camera.is_position_behind(p); var on_screen := not behind and screen.x >= 0.0 and screen.x <= size.x and screen.y >= 0.0 and screen.y <= size.y
		var horizontal := Vector2(delta.x, delta.z).length(); var valid_for_ray := not behind and on_screen and horizontal > 0.000001 and horizontal <= 8.0 and absf(delta.y) <= 2.0
		var los := true
		var alive := not (fixture == 6 and i == 2 and _fixture6_disabled)
		if valid_for_ray and alive:
			var query := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP, p); query.collision_mask = 1; var hit := get_world_3d().direct_space_state.intersect_ray(query); los = hit.is_empty(); ray_count += 1
		var enabled := not (fixture == 6 and i == 2 and _fixture6_disabled)
		candidates.append({"id": char(65 + i), "alive": true, "enabled": enabled, "on_screen": on_screen, "in_front": not behind, "los": los, "distance": horizontal, "height": delta.y, "bearing": Vector2(delta.x, delta.z).normalized()})

func _build_scene() -> void:
	_player = Node3D.new(); add_child(_player); _player.add_child(_mesh(Color(0.2, 0.8, 1.0)))
	for i in 3:
		var t := _mesh(Color(1.0, 0.4, 0.2)); _targets.append(t); add_child(t); var label := Label3D.new(); label.text = char(65 + i); label.position.y = 1.2; label.font_size = 32; t.add_child(label); _labels.append(label)
	_wall = StaticBody3D.new(); _wall.collision_layer = 1; var shape := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.8, 3.0, 4.0); shape.shape = box; _wall.add_child(shape); _wall.position = Vector3(1.5, 1.0, -2.0); var wall_mesh := _mesh(Color(0.35, 0.35, 0.4)); wall_mesh.scale = Vector3(1.0, 1.667, 5.0); _wall.add_child(wall_mesh); add_child(_wall)
	_camera = Camera3D.new(); _camera.projection = Camera3D.PROJECTION_ORTHOGONAL; _camera.size = 8.0; _camera.position = Vector3(0, 8, 10); add_child(_camera); _camera.look_at(Vector3.ZERO); _camera.current = true
	_arrow = _mesh(Color(0.2, 1.0, 0.4)); _arrow.scale = Vector3(0.12, 0.12, 2.0); add_child(_arrow)
	_raw_arrow = _mesh(Color(1.0, 0.8, 0.1)); _raw_arrow.scale = Vector3(0.07, 0.07, 1.7); add_child(_raw_arrow)
	var canvas := CanvasLayer.new(); _hud = Label.new(); _hud.position = Vector2(16, 440); _hud.add_theme_font_size_override("font_size", 16); canvas.add_child(_hud); add_child(canvas)

func _mesh(color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(0.8, 1.8, 0.8); m.mesh = box; var mat := StandardMaterial3D.new(); mat.albedo_color = color; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.material_override = mat; return m

func _update_visuals() -> void:
	for i in _targets.size():
		if not _targets[i].visible: continue
		var mat := _targets[i].material_override as StandardMaterial3D; mat.albedo_color = Color(0.2, 1.0, 0.3) if String(sample.get("current_id", "")) == char(65 + i) else Color(1.0, 0.4, 0.2)
	_arrow.position = _player.position + Vector3(sample.get("resolved", Vector2.UP).x, 0.25, sample.get("resolved", Vector2.UP).y) * 1.5; _arrow.look_at(_arrow.position + Vector3(sample.get("resolved", Vector2.UP).x, 0.0, sample.get("resolved", Vector2.UP).y), Vector3.UP)
	_raw_arrow.position = _player.position + Vector3(sample.get("raw", Vector2.UP).x, 0.42, sample.get("raw", Vector2.UP).y) * 1.25; _raw_arrow.look_at(_raw_arrow.position + Vector3(sample.get("raw", Vector2.UP).x, 0.0, sample.get("raw", Vector2.UP).y), Vector3.UP)

func _update_hud() -> void:
	if _hud:
		var rows := ""
		for c in sample.get("candidates", []): rows += "\n%s: %s score=%s" % [c.get("id", "?"), c.get("reason", "eligible"), str(snappedf(float(c.get("score", 0.0)), 0.001))]
		_hud.text = "P1-F02 TARGETING SPIKE\nMode %s  F%d  Tick %d  Device %s\nRaw %s  Resolved %s  Current %s  Lock %s\nReason %s  Challenger %s (%d)  Rays %d%s\nYELLOW = RAW AIM   GREEN = RESOLVED AIM\nWASD aim  J/A sample  Q/RSh lock  E/LSh cycle  R reset\n1-3 modes  F1-F6 fixtures  X diagnostic  C disable" % [sample.get("mode", "MANUAL"), fixture, tick, sample_device, str(sample.get("raw", Vector2.UP)), str(sample.get("resolved", Vector2.UP)), sample.get("current_id", "-"), sample.get("locked_id", "-"), sample.get("reason", ""), sample.get("challenger_id", "-"), sample.get("challenger_ticks", 0), sample.get("ray_count", 0), rows]
