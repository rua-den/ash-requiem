extends Node2D

const Rules = preload("res://spikes/issen/issen_rules.gd")
var rules: P1F04IssenRules
var _attack_edge := false
var _guard_edge := false
var _guard_release := false
var _attack_down := false
var _guard_down := false
var _probe_mode := false
var _hud: Label
var _message: String = "Press T to telegraph one overhead"
var _feedback: String = "READY — neutral reset pose"
var _attack_reason: String = ""

func _ready() -> void:
	rules = Rules.new()
	_build_scene()
	_update_hud()

func set_probe_mode(enabled: bool) -> void:
	_probe_mode = enabled
	if _hud:
		_hud.visible = not enabled

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	if key.is_action_pressed("attack", false, true):
		if not _attack_down:
			_attack_edge = true
		_attack_down = true
		return
	if key.is_action_released("attack", true):
		_attack_down = false
		return
	if key.is_action_pressed("guard", false, true):
		if not _guard_down:
			_guard_edge = true
		_guard_down = true
		return
	if key.is_action_released("guard", true):
		_guard_down = false
		_guard_release = true
		return
	if not key.pressed:
		return
	match key.physical_keycode:
		KEY_T:
			if not rules.round_active:
				rules.begin_round()
				_attack_reason = ""
				_message = "Overhead started; contact at action tick 36"
		KEY_R:
			rules.reset()
			_attack_edge = false
			_guard_edge = false
			_guard_release = false
			_attack_down = false
			_guard_down = false
			_attack_reason = ""
			_message = "Reset"
			_feedback = "READY — neutral reset pose; press T to telegraph"
		KEY_X:
			rules.invalidate_target()
			_message = "Target invalidated"
		KEY_1:
			if not rules.round_active:
				rules.select_width(80)
				_message = "Selected 80 ms"
		KEY_2:
			if not rules.round_active:
				rules.select_width(120)
				_message = "Selected 120 ms"
		KEY_3:
			if not rules.round_active:
				rules.select_width(160)
				_message = "Selected 160 ms"

func _physics_process(_delta: float) -> void:
	if _guard_release and _guard_edge:
		# A completed same-tick tap is never held through contact.
		rules.press_guard()
		rules.release_guard()
	elif _guard_release:
		rules.release_guard()
	if _guard_edge and not _guard_release:
		rules.press_guard()
	if _attack_edge:
		rules.press_attack()
		# Capture the commitment reason before contact resolution can append RECEIVED_HIT.
		_update_feedback()
	_attack_edge = false
	_guard_edge = false
	_guard_release = false
	rules.step()
	_update_feedback()
	_update_hud()
	queue_redraw()

func _draw() -> void:
	var center := Vector2(640, 390)
	draw_rect(Rect2(0, 0, 1280, 720), Color("101827"))
	draw_line(Vector2(160, 500), Vector2(1120, 500), Color("30445b"), 3.0)
	draw_circle(center + Vector2(-270, 0), 44.0, Color("49a7d9"))
	draw_string(ThemeDB.fallback_font, center + Vector2(-330, 90), "PLAYER", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("b9eaff"))
	var enemy_origin := Vector2(640, 150)
	var enemy_color := Color("c96d6d") if rules.target_valid else Color("555d6b")
	if rules.result == "TRUE_ISSEN":
		enemy_color = Color("ffd34e")
	elif rules.result == "DEFLECT_ISSEN":
		enemy_color = Color("8ee8ff")
	elif rules.result == "PERFECT_GUARD":
		enemy_color = Color("a5f28f")
	elif rules.result == "RECEIVED_HIT":
		enemy_color = Color("ef6f6f")
	if rules.result == "IDLE":
		draw_circle(enemy_origin + Vector2(80, 45), 30.0, Color("4b5668"))
		draw_string(ThemeDB.fallback_font, enemy_origin + Vector2(135, 52), "READY", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("aab6c8"))
		return
	var windup := clampf(float(rules.action_tick) / 36.0, 0.0, 1.0)
	var blade_tip := enemy_origin + Vector2(80.0 - 210.0 * windup, 40.0 + 280.0 * windup)
	draw_circle(enemy_origin, 38.0, enemy_color)
	draw_line(enemy_origin + Vector2(0, 38), blade_tip, Color("e9a65a"), 9.0)
	draw_line(blade_tip, Vector2(370, 500), Color("e9a65a", 0.32), 3.0)
	draw_string(ThemeDB.fallback_font, enemy_origin + Vector2(55, 10), "OVERHEAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffca83"))
	if rules.result in ["PERFECT_GUARD", "DEFLECT_ISSEN"]:
		draw_arc(Vector2(370, 450), 72.0, -2.8, 0.2, 24, Color("83eaff"), 10.0)
	if rules.result == "ORDINARY_GUARD":
		draw_arc(Vector2(370, 450), 64.0, -2.8, 0.2, 24, Color("e9a65a"), 8.0)
		draw_string(ThemeDB.fallback_font, Vector2(300, 420), "GUARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffca83"))
	if rules.result == "TRUE_ISSEN":
		draw_circle(Vector2(370, 450), 78.0, Color("ffd34e", 0.22))
	if rules.result == "RECEIVED_HIT":
		draw_line(Vector2(330, 420), Vector2(410, 480), Color("ef6f6f"), 8.0)

func _build_scene() -> void:
	_hud = Label.new()
	_hud.position = Vector2(32, 26)
	_hud.add_theme_font_size_override("font_size", 20)
	_hud.add_theme_color_override("font_color", Color("e5edf6"))
	add_child(_hud)

func _update_hud() -> void:
	if _hud == null:
		return
	var s := rules.snapshot()
	_hud.text = "ASH REQUIEM — P1-F04 ISSEN SPIKE\n" \
		+ "[T] overhead  [J] attack  [L] guard  [1/2/3] 80/120/160ms  [X] invalidate  [R] reset\n" \
		+ "width=%dms  input_tick=%d  action_tick=%d  contact=36\n" % [rules.width_ms, s.input_tick, s.action_tick] \
		+ "guard=%s  commitment=%d  freeze=%d  token=%s\n" % [str(s.guard_held), s.commitment_remaining, s.freeze_remaining, str(s.token_open_tick >= 0)] \
		+ "RESULT: %s\n%s\n%s" % [s.result, _feedback, _message]

func _update_feedback() -> void:
	if rules.events.is_empty():
		return
	var event_record: Dictionary = rules.events.back()
	var kind := String(event_record.get("kind", ""))
	match kind:
		"ATTACK_COMMITMENT":
			var remaining := P1F04IssenRules.CONTACT_TICK - int(event_record.get("action_tick", rules.action_tick))
			if rules.guard_held:
				_attack_reason = "ORDINARY ATTACK — guard was held; Issen requires a neutral attack"
			elif remaining <= 0:
				_attack_reason = "LATE ATTACK — contact already passed (remaining %d)" % remaining
			elif remaining * 1000 > rules.width_ms * 60:
				_attack_reason = "EARLY ATTACK — %d ticks before contact exceeds %d ms window" % [remaining, rules.width_ms]
			else:
				_attack_reason = "ORDINARY ATTACK — committed for %d action ticks" % rules.COMMITMENT_TICKS
			_feedback = _attack_reason
		"TRUE_ISSEN":
			_feedback = "TRUE ISSEN — neutral precision counter"
		"PERFECT_GUARD":
			_feedback = "PERFECT GUARD — token armed; press J after contact"
		"DEFLECT_ISSEN":
			_feedback = "DEFLECT ISSEN — follow-up token consumed"
		"ORDINARY_GUARD":
			_feedback = "ORDINARY GUARD — held shield absorbed the overhead"
		"RECEIVED_HIT":
			_feedback = "RECEIVED HIT — %s" % _attack_reason if _attack_reason != "" else "RECEIVED HIT — no valid guard or Issen at contact"
		"TARGET_INVALIDATED":
			_feedback = "INVALIDATED — target cleared; press R for a new round"

func get_rules() -> P1F04IssenRules:
	return rules
