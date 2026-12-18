class_name AshWaveOneCoach
extends CanvasLayer
## First Combat Lab run only. Marks the three basics from resolved gameplay events.

const ACTIONS: Array[StringName] = [&"attack", &"dodge", &"target_lock"]
const PROMPTS: Dictionary = {
	&"attack": "Land an attack",
	&"dodge": "Roll out of the warning before the gold flash",
	&"target_lock": "Hold to lock onto an enemy",
}
const SUCCESSES: Dictionary = {
	&"attack": "Hit landed",
	&"dodge": "Strike dodged",
	&"target_lock": "Target locked",
}

var active: bool = false
var _done: Dictionary = {}
var _telegraphed: Dictionary = {}
var _practice_used: bool = false
var _counter_landed: bool = false
var _revision: int = -1
var _device_revision: int = -1
var _rows: Dictionary = {}
var _practice_note: Label
var _player: Node
var _motor: Node3D
var _prior_position: Vector3 = Vector3.INF
var _was_dodging: bool = false

func _ready() -> void:
	layer = 11
	hide()
	set_process(false)
	set_physics_process(false)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", AshUiTheme.panel_style())
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -342.0
	panel.offset_right = -20.0
	panel.offset_top = 46.0
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 5)
	panel.add_child(rows)
	_add_label(rows, "WAVE 1 · COMBAT BASICS", 14, AshUiTheme.EMBER)
	for action in ACTIONS:
		_rows[action] = _add_label(rows, "", 15, AshUiTheme.INK)
	_practice_note = _add_label(rows, "One more opponent to practice on. Defeat it to continue.", 14, AshUiTheme.MUTED)
	_practice_note.hide()
	if not Input.joy_connection_changed.is_connected(AshTutorialKeys.on_joy_connection_changed):
		Input.joy_connection_changed.connect(AshTutorialKeys.on_joy_connection_changed)
	_refresh()

func _add_label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func bind(player: Node, selector: AshTargetSelector) -> void:
	_player = player
	_motor = player.get_node("Motor") as Node3D
	player.connect("damaged", _on_damage)
	player.connect("issen_performed", _on_issen)
	selector.target_changed.connect(_on_target_changed)

func observe_enemy(enemy: Node) -> void:
	if not active:
		return
	if enemy.has_signal("hit_taken") and not enemy.is_connected("hit_taken", _on_hit):
		enemy.connect("hit_taken", _on_hit)
	if enemy.has_signal("attack_telegraphed") and not enemy.is_connected("attack_telegraphed", _on_telegraph):
		enemy.connect("attack_telegraphed", _on_telegraph)

func on_wave_started(index: int, _title: String) -> void:
	active = index == 0
	visible = active and not get_tree().paused
	set_process(active)
	set_physics_process(active and not completed(&"dodge"))
	_prior_position = _motor.global_position
	if not active:
		_telegraphed.clear()

func end() -> void:
	active = false
	hide()
	set_process(false)
	set_physics_process(false)
	_telegraphed.clear()

## The authored wave can always end by defeating its enemies. An incomplete lesson only adds
## one ordinary opponent during this first run, so a fast clear still leaves room to practice.
func extra_enemy(index: int) -> StringName:
	if not active or index != 0 or _practice_used or _done.size() == ACTIONS.size():
		return &""
	_practice_used = true
	_practice_note.show()
	return &"grunt"

func completed(action: StringName) -> bool:
	return _done.has(action)

func _mark(action: StringName) -> void:
	if active and not completed(action):
		_done[action] = true
		if action == &"dodge":
			set_physics_process(false)
			_telegraphed.clear()
		_refresh()

func _on_hit(_enemy: Node, event: Dictionary) -> void:
	var style := String(event.get("style_event", ""))
	if float(event.get("damage", 0.0)) > 0.0 and not style.begins_with("issen") and not EnemyStatus.is_status_damage(style):
		_mark(&"attack")

func _on_telegraph(enemy: Node, _windup_seconds: float) -> void:
	if active and not completed(&"dodge"):
		_telegraphed[int(enemy.get("stable_id"))] = {"enemy": enemy, "roll_from": Vector3.INF, "rolled_out": false}

func _on_damage(result: Dictionary) -> void:
	if result.get("outcome") == "dodge" and _telegraphed.has(int(result.get("attacker_id", 0))):
		_mark(&"dodge")

func _on_issen(kind: String, _target: Node) -> void:
	if active and kind == "true" and not completed(&"dodge"):
		_counter_landed = true
		_refresh()

func _on_target_changed(snapshot: Dictionary) -> void:
	if int(snapshot.get("locked_id", 0)) > 0:
		_mark(&"target_lock")

func _refresh() -> void:
	_revision = InputSettings.revision
	_device_revision = AshTutorialKeys.device_revision
	for action in ACTIONS:
		var label: Label = _rows[action]
		if completed(action):
			label.text = "✓  %s" % SUCCESSES[action]
			label.add_theme_color_override("font_color", AshUiTheme.GOLD)
		else:
			label.text = "%s  ·  %s" % [PROMPTS[action], AshTutorialKeys.both(String(action))]
			if action == &"dodge" and _counter_landed:
				label.text += "\nCounter landed. Roll out earlier to dodge."

func _input(event: InputEvent) -> void:
	AshTutorialKeys.note_event(event)

func _process(_delta: float) -> void:
	if _revision != InputSettings.revision or _device_revision != AshTutorialKeys.device_revision:
		_refresh()

## A roll that clears the warning completely never touches the hit receiver. Compare accepted
## movement against the same enemy's authoritative footprint and resolved miss instead.
func _physics_process(_delta: float) -> void:
	var position_now: Vector3 = _motor.global_position
	var dodging: bool = _player.is_dodging()
	for id: int in _telegraphed.keys():
		var warning: Dictionary = _telegraphed[id]
		var source: Variant = warning["enemy"]
		if not is_instance_valid(source) or not source is AshGrunt or source.stable_id != id:
			_telegraphed.erase(id)
			continue
		var enemy := source as AshGrunt
		if enemy.state == AshGrunt.State.WINDUP:
			if enemy is AshElite or not enemy.has_method("strike_contains"):
				continue
			if dodging and not _was_dodging and _prior_position.is_finite() and bool(enemy.call("strike_contains", _prior_position)):
				warning["roll_from"] = _prior_position
			var from: Vector3 = warning["roll_from"]
			if dodging and from.is_finite() and bool(enemy.call("strike_contains", from)) and not bool(enemy.call("strike_contains", position_now)):
				warning["rolled_out"] = true
		else:
			_telegraphed.erase(id)
			if warning["rolled_out"] and enemy.state == AshGrunt.State.ACTIVE and enemy.last_attack_result == "miss" and not bool(enemy.call("strike_contains", position_now)):
				_mark(&"dodge")
				break
	_prior_position = position_now
	_was_dodging = dodging

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		hide()
	elif what == NOTIFICATION_UNPAUSED and active:
		show()
