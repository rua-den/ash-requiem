class_name AshRumblePresenter
extends Node
## Presentation only: gamepad rumble and camera impulses driven by existing signals
## (player damaged / issen_performed, enemy hit_taken, soul director absorbed).
## Never writes combat state. Usage: add as a child and call bind(player, souls).

## kind -> weak/strong motor 0..1, rumble seconds, camera shake amplitude (0 = none) and seconds.
const PROFILES := {
	&"hit_light": {"weak": 0.25, "strong": 0.1, "seconds": 0.08, "shake": 0.0, "shake_seconds": 0.0},
	&"hit_heavy": {"weak": 0.4, "strong": 0.7, "seconds": 0.18, "shake": 0.12, "shake_seconds": 0.14},
	&"damaged": {"weak": 0.5, "strong": 0.5, "seconds": 0.2, "shake": 0.1, "shake_seconds": 0.12},
	&"perfect_guard": {"weak": 0.6, "strong": 0.4, "seconds": 0.12, "shake": 0.14, "shake_seconds": 0.12},
	&"issen": {"weak": 0.8, "strong": 1.0, "seconds": 0.15, "shake": 0.22, "shake_seconds": 0.16},
	&"soul_absorbed": {"weak": 0.2, "strong": 0.0, "seconds": 0.12, "shake": 0.0, "shake_seconds": 0.0},
}

## Tests inject sinks. rumble_sink(device: int, weak: float, strong: float, seconds: float);
## shake_sink(amplitude: float, seconds: float). Empty = real hardware / combat camera.
var rumble_sink := Callable()
var shake_sink := Callable()
var camera: Node  # optional; defaults to the viewport camera's parent rig

func bind(player: Node, souls: Node) -> void:
	if player != null:
		_connect(player, "damaged", _on_damaged)
		_connect(player, "issen_performed", _on_issen)
		var tree := player.get_tree()
		if tree != null:
			_scan_for_enemies(tree.root)
			if not tree.node_added.is_connected(_on_node_added):
				tree.node_added.connect(_on_node_added)
	if souls != null:
		_connect(souls, "absorbed", _on_absorbed)

func bind_enemy(enemy: Node) -> void:
	_connect(enemy, "hit_taken", _on_hit_taken)

func _connect(node: Object, sig: String, cb: Callable) -> void:
	if node.has_signal(sig) and not node.is_connected(sig, cb):
		node.connect(sig, cb)

func _scan_for_enemies(n: Node) -> void:
	bind_enemy(n)
	for c in n.get_children():
		_scan_for_enemies(c)

func _on_node_added(n: Node) -> void:
	bind_enemy(n)

# --- event handlers ----------------------------------------------------------

func _on_damaged(result: Variant) -> void:
	if not (result is Dictionary):
		return
	match String((result as Dictionary).get("outcome", "")):
		"hit":
			play(&"damaged")
		"perfect_guard":
			play(&"perfect_guard")

func _on_issen(_kind: String, _target: Node) -> void:
	play(&"issen")

func _on_absorbed(_souls: int, _heal: float) -> void:
	play(&"soul_absorbed")

func _on_hit_taken(_enemy: Variant, event: Variant) -> void:
	var kind := hit_kind(event as Dictionary if event is Dictionary else {})
	if kind != &"":
		play(kind)

## Classify an enemy hit event: heavy/finisher, light, or &"" (Issen strikes and status
## ticks are covered by issen_performed / ignored).
static func hit_kind(event: Dictionary) -> StringName:
	var move := String(event.get("style_event", ""))
	if move.begins_with("issen") or EnemyStatus.is_status_damage(move):
		return &""
	if move.contains("heavy") or move.contains("finisher") or bool(event.get("finisher", false)):
		return &"hit_heavy"
	return &"hit_light"

## Emit the rumble (scaled by the setting) and camera impulse for an event.
func play(kind: StringName) -> void:
	var p: Dictionary = PROFILES.get(kind, {})
	if p.is_empty():
		return
	var rumble := rumble_request(kind)
	if not rumble.is_empty():
		_send_rumble(rumble)
	var amp := float(p["shake"])
	if amp > 0.0 and GameSettings.screen_shake_enabled():
		_send_shake(amp, float(p["shake_seconds"]))

## The rumble request for an event, or {} when rumble is off / zero intensity.
static func rumble_request(kind: StringName) -> Dictionary:
	var p: Dictionary = PROFILES.get(kind, {})
	if p.is_empty() or not GameSettings.rumble_enabled():
		return {}
	var k := float(GameSettings.rumble_percent()) / 100.0
	if k <= 0.0:
		return {}
	return {"weak": clampf(float(p["weak"]) * k, 0.0, 1.0), "strong": clampf(float(p["strong"]) * k, 0.0, 1.0), "seconds": float(p["seconds"])}

func _send_rumble(r: Dictionary) -> void:
	if rumble_sink.is_valid():
		rumble_sink.call(-1, r["weak"], r["strong"], r["seconds"])
		return
	for device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, r["weak"], r["strong"], r["seconds"])

func _send_shake(amplitude: float, seconds: float) -> void:
	if shake_sink.is_valid():
		shake_sink.call(amplitude, seconds)
		return
	var rig := camera
	if rig == null and is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		rig = cam.get_parent() if cam != null else null
	if rig != null and rig.has_method("request_shake"):
		rig.call("request_shake", amplitude, seconds)
