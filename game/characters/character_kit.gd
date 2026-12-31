class_name CharacterKit
extends Node
## Runtime ability + passive logic for a character. Child of the player. Uses only the
## player's public surface (signals, motor, health, get_state_label, action_runner) and the
## enemies found under the player's parent (AshTargetCandidate nodes with a HitReceiver).

signal ability_used(character_id: StringName)
signal ability_refused(reason: String)
signal passive_triggered(text: String)

const ACTION := &"character_ability"
const ENEMY_RESCAN_TICKS := 6

var def: CharacterDef
var player: Node
var cooldown_left := 0.0
var cooldown_total := 0.0
var times_used := 0
## A campaign companion owns the ability button: the kit's own ability is off and hidden from the HUD.
var ability_yielded := false
var _enemies: Array = []
var _scan_tick := 0
var _hit_counts: Dictionary = {}
var _alive: Dictionary = {}

## Registers the runtime InputMap action (key U, pad Y) when missing.
static func ensure_action() -> void:
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION, 0.5)
	var has_key := false
	var has_pad := false
	for ev in InputMap.action_get_events(ACTION):
		has_key = has_key or ev is InputEventKey
		has_pad = has_pad or ev is InputEventJoypadButton
	if not has_key:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_U
		InputMap.action_add_event(ACTION, key)
	if not has_pad:
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_Y
		InputMap.action_add_event(ACTION, pad)

func _ready() -> void:
	name = "CharacterKit"
	player = get_parent()
	ensure_action()
	cooldown_total = def.ability_cooldown if def != null else 0.0
	if player != null and player.has_signal("damaged"):
		player.connect("damaged", _on_player_damaged)
	if player != null and player.has_signal("issen_performed"):
		player.connect("issen_performed", _on_issen_performed)
	_rescan_enemies()
	_setup()

func _physics_process(delta: float) -> void:
	if cooldown_left > 0.0:
		cooldown_left = maxf(cooldown_left - delta, 0.0)
	_scan_tick += 1
	if _scan_tick % ENEMY_RESCAN_TICKS == 1:
		_rescan_enemies()
	_track_enemies()
	if def != null and def.has_ability() and not ability_yielded and not _input_gated() and Input.is_action_just_pressed(ACTION):
		trigger_ability()
	_tick(delta)

func _input_gated() -> bool:
	var collector: Variant = player.get("collector") if player != null else null
	return collector != null and bool(collector.get("input_gated"))

# ------------------------------------------------------------------ public API

## Attempts the ability. Returns true when it fired (cooldown then starts).
func trigger_ability() -> bool:
	if def == null or not def.has_ability() or ability_yielded:
		return false
	if player == null or bool(player.call("is_dead")):
		return false
	if cooldown_left > 0.0:
		ability_refused.emit("cooldown")
		return false
	var state := String(player.call("get_state_label"))
	if state == "hitstun" or state == "issen" or state == "dead":
		ability_refused.emit("busy")
		return false
	_rescan_enemies()
	if not _activate():
		ability_refused.emit("no_target")
		return false
	cooldown_left = cooldown_total
	times_used += 1
	ability_used.emit(def.id)
	return true

func is_ready() -> bool:
	return def != null and def.has_ability() and cooldown_left <= 0.0

## 0 = ready, 1 = just used. For the HUD.
func cooldown_ratio() -> float:
	return clampf(cooldown_left / cooldown_total, 0.0, 1.0) if cooldown_total > 0.0 else 0.0

func get_hud_data() -> Dictionary:
	return {
		"id": def.id if def != null else &"",
		"character": def.display_name if def != null else "",
		"has_ability": def != null and def.has_ability() and not ability_yielded,
		"ability_name": def.ability_name if def != null else "",
		"cooldown_ratio": cooldown_ratio(),
		"cooldown_left": cooldown_left,
		"cooldown_total": cooldown_total,
		"ready": is_ready(),
		"active_ratio": _active_ratio(),
		"passive_name": def.passive_name if def != null else "",
		"key_hint": ability_key_text(),
	}

static func ability_key_text() -> String:
	if not InputMap.has_action(ACTION):
		return "U"
	for ev in InputMap.action_get_events(ACTION):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
			return OS.get_keycode_string(code)
	return "U"

# ------------------------------------------------------------------ overridable

func _setup() -> void:
	pass

## Return false to refuse (no cooldown spent).
func _activate() -> bool:
	return false

func _tick(_delta: float) -> void:
	pass

func _active_ratio() -> float:
	return 0.0

func _on_player_damaged(_result: Dictionary) -> void:
	pass

func _on_issen_performed(_kind: String, _target: Node) -> void:
	pass

func _on_enemy_hit(_enemy: Node, _receiver: HitReceiver, _event: Dictionary) -> void:
	pass

func _on_enemy_killed(_enemy: Node) -> void:
	pass

# ------------------------------------------------------------------ helpers

func motor() -> Node3D:
	return player.get("motor") as Node3D

func fx_parent() -> Node:
	return player.get_parent() if player != null and player.get_parent() != null else self

func live_enemies() -> Array:
	var out: Array = []
	for e in _enemies:
		if is_instance_valid(e) and bool(e.get("alive")) and bool(e.get("enabled")):
			out.append(e)
	return out

func heal(amount: float) -> float:
	if player == null:
		return 0.0
	var before := float(player.get("health"))
	var max_hp := float(player.get("max_health"))
	var after := minf(before + amount, max_hp)
	player.set("health", after)
	return after - before

func _receiver_of(enemy: Node) -> HitReceiver:
	return enemy.get_node_or_null("HitReceiver") as HitReceiver

func _rescan_enemies() -> void:
	_enemies.clear()
	var parent := player.get_parent() if player != null else null
	if parent == null:
		return
	for child in parent.get_children():
		if child is AshTargetCandidate and _receiver_of(child) != null:
			_enemies.append(child)

func _track_enemies() -> void:
	for e in _enemies:
		if not is_instance_valid(e):
			continue
		var id := (e as Object).get_instance_id()
		var receiver := _receiver_of(e)
		if receiver == null:
			continue
		if not _hit_counts.has(id):
			_hit_counts[id] = receiver.hit_count
			_alive[id] = bool(e.get("alive"))
		if receiver.hit_count != int(_hit_counts[id]):
			_hit_counts[id] = receiver.hit_count
			_on_enemy_hit(e, receiver, receiver.last_event)
		var alive_now := bool(e.get("alive")) and receiver.health > 0.0
		if bool(_alive[id]) and not alive_now:
			_alive[id] = false
			# A burster's own burst is not the player's kill. The pool clears the mark only when it revives the body.
			if not (e as Node).has_meta(AshBurster.SELF_BURST):
				_on_enemy_killed(e)
		elif alive_now:
			_alive[id] = true

## Forgets the tracked hit counters (call after resets).
func reset_tracking() -> void:
	_hit_counts.clear()
	_alive.clear()
