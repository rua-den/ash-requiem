class_name AshCombatFx
extends Node3D
## The spectacle of a fight: ink-and-light cuts, shock rings, cracked stone, embers and ash. It only listens to combat
## signals and reads positions; nothing here writes combat state, and no node here has gameplay.

const VEIL_SHADER := preload("res://game/vfx/combat/fx_veil.gdshader")
const FEET := 0.91 # the player motor's height above its floor
const IVORY := Color(1.0, 0.95, 0.82)
const GOLD := Color(1.0, 0.78, 0.32)
const EMBER := Color(1.0, 0.46, 0.14)
const BLOOD := Color(0.66, 0.04, 0.06)
const ASH := Color(0.07, 0.055, 0.06, 0.92)
const RANK_S := 4
const GROUP := &"combat_fx"

var pool: AshFxPool
var _player: Node
var _motor: Node3D
var _meter: StyleMeter
var _rank := 0
var _dodging := false
var _side := 1.0
var _veil: ColorRect
var _veil_mat: ShaderMaterial
var _veil_age := 0.0
var _veil_life := 0.0
var _veil_peak := 0.0

## The fight's effects, or null where a room has none (test rooms, menus).
static func find(from: Node) -> AshCombatFx:
	return from.get_tree().get_first_node_in_group(GROUP) as AshCombatFx if from != null and from.is_inside_tree() else null

func _ready() -> void:
	add_to_group(GROUP)
	pool = AshFxPool.new()
	add_child(pool)
	var layer := CanvasLayer.new()
	layer.layer = 0 # under the HUD: bars and prompts stay readable
	add_child(layer)
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil_mat = ShaderMaterial.new()
	_veil_mat.shader = VEIL_SHADER
	_veil.material = _veil_mat
	_veil.visible = false
	layer.add_child(_veil)

func bind_player(player: Node, meter: StyleMeter = null) -> void:
	_player = player
	_motor = player.get_node_or_null("Motor") as Node3D
	_meter = meter
	_rank = meter.rank_index if meter != null else 0
	if player.has_signal("issen_performed") and not player.is_connected("issen_performed", _on_issen):
		player.connect("issen_performed", _on_issen)
		player.connect("damaged", _on_damaged)
		player.connect("aerial_event", _on_aerial)

func bind_enemy(enemy: Node) -> void:
	if enemy.has_signal("hit_taken") and not enemy.is_connected("hit_taken", _on_hit):
		enemy.connect("hit_taken", _on_hit)
	if enemy.has_signal("died") and not enemy.is_connected("died", _on_died):
		enemy.connect("died", _on_died)

func _process(delta: float) -> void:
	_step_veil(delta)
	if _meter != null:
		var rank := _meter.rank_index
		if rank > _rank and rank >= RANK_S and _motor != null:
			rank_up(rank)
		_rank = rank
	if _player == null or not is_instance_valid(_player) or _motor == null:
		return
	var dodging: bool = _player.has_method("is_dodging") and bool(_player.call("is_dodging"))
	if dodging and not _dodging:
		dodge_smear()
	_dodging = dodging

# ---- events --------------------------------------------------------------

func _on_issen(kind: String, target: Node) -> void:
	if is_instance_valid(target) and target is Node3D:
		issen((target as Node3D).global_position, _away((target as Node3D).global_position), kind == "true")

func _on_damaged(result: Dictionary) -> void:
	var outcome := String(result.get("outcome", ""))
	if (outcome != "guard" and outcome != "perfect_guard") or _motor == null or not _motor.is_inside_tree():
		return
	var facing: Vector3 = _motor.get("facing") if _motor.get("facing") is Vector3 else -_motor.global_basis.z
	var at := _motor.global_position + facing.normalized() * 0.75 + Vector3(0.1, 0.25, 0.0)
	if outcome == "perfect_guard":
		perfect_guard(at, facing.normalized())
	else:
		pool.crown(at, 1.3, 0.16, Color(0.75, 0.85, 1.0), 9.0)

func _on_aerial(kind: StringName, data: Dictionary) -> void:
	if _motor == null or not _motor.is_inside_tree():
		return
	var ground := _motor.global_position - Vector3(0, FEET, 0)
	match kind:
		&"slam_land":
			slam(data.get("position", _motor.global_position) - Vector3(0, FEET, 0))
		&"launcher":
			var facing: Vector3 = _motor.get("facing") if _motor.get("facing") is Vector3 else Vector3.FORWARD
			launch(ground + facing.normalized() * 1.1)

func _on_hit(enemy: Variant, event: Dictionary) -> void:
	var move := String(event.get("style_event", ""))
	if move.begins_with("issen") or EnemyStatus.is_status_damage(move) or not (enemy is Node3D):
		return
	var at: Vector3 = (enemy as Node3D).global_position
	if move.contains("heavy") or move.contains("finish") or move.contains("dash_attack"):
		heavy_hit(at, _away(at), move.contains("finish") or move.contains("charge"))
	elif move.contains("launcher") or move.contains("rise") or move.contains("uppercut"):
		pool.stroke(at + Vector3(0, 1.6, 0), PI * 0.5 + 0.12, 3.6, 0.7, 0.28)
	else:
		light_hit(at, _away(at))

func _on_died(enemy: Node) -> void:
	if not (enemy is Node3D) or enemy.has_meta(AshBurster.SELF_BURST):
		return
	var at: Vector3 = (enemy as Node3D).global_position
	death(at, _away(at))

# ---- effects (also the staging entry points) ---------------------------------

## The signature cut: a long ink-and-light stroke through the body, the frame darkening, ash petals left behind.
func issen(at: Vector3, away: Vector3, true_cut: bool) -> void:
	var chest := at + Vector3(0, 1.2, 0)
	var angle := _screen_angle(chest, away)
	angle = clampf(wrapf(angle, -PI * 0.5, PI * 0.5), -0.6, 0.6)
	if absf(angle) < 0.28:
		angle = 0.42
	var edge := IVORY if true_cut else GOLD
	var along := Vector3(away.x, 0.0, away.z) * 0.6
	pool.stroke(chest + along, angle, 9.0 if true_cut else 6.5, 1.45 if true_cut else 1.0, 0.45, 0.0, {&"edge": edge, &"boost": 1.5})
	if true_cut:
		pool.stroke(chest, angle - signf(angle) * 1.25, 5.5, 0.85, 0.42, 0.07, {&"edge": edge})
		pool.ring(at + Vector3(0, 0.05, 0), 3.4, 0.45, false, {&"width": 0.1}, 0.05)
		pool.crown(chest, 3.2, 0.2, edge, 18.0)
	else:
		pool.crown(chest, 2.2, 0.18, edge, 12.0)
	pool.burst(&"petals", chest, Vector3.UP, 85.0, 6.0, Color(0.5, 0.02, 0.05, 0.95))
	pool.burst(&"petals", chest, away + Vector3.UP, 70.0, 7.5, Color(0.93, 0.88, 0.78, 0.9))
	pool.burst(&"needles", chest, away, 28.0, 17.0, edge)
	pool.crack(at, 1.7, 1.1)
	veil(0.78 if true_cut else 0.5, 0.5 if true_cut else 0.35, chest)

func light_hit(at: Vector3, away: Vector3) -> void:
	var chest := at + Vector3(0, 1.15, 0)
	_side = -_side
	pool.stroke(chest, _screen_angle(chest, away) + _side * 1.05, 2.2, 0.34, 0.2)
	pool.burst(&"needles", chest, away + Vector3(0, 0.3, 0), 30.0, 11.0, Color(1.0, 0.86, 0.55))

func heavy_hit(at: Vector3, away: Vector3, finisher: bool) -> void:
	var chest := at + Vector3(0, 1.15, 0)
	_side = -_side
	# The crescent's belly passes through the struck body, on the side the blow travels to.
	pool.arc(chest - away * 1.5, away, 2.2 if finisher else 1.9, 0.3)
	pool.stroke(chest, _screen_angle(chest, away) + _side * 0.85, 3.8 if finisher else 3.0, 0.75 if finisher else 0.6, 0.26)
	pool.ring(at + Vector3(0, 0.06, 0), 2.6 if finisher else 1.9, 0.34, false, {&"width": 0.1, &"strength": 0.75})
	pool.burst(&"needles", chest, away + Vector3(0, 0.25, 0), 38.0, 16.0, GOLD)
	pool.burst(&"debris", at + Vector3(0, 0.15, 0), away + Vector3.UP, 45.0, 6.5, Color(0.17, 0.12, 0.11))
	if finisher:
		pool.crack(at, 1.9, 1.5)
		pool.burst(&"motes", at + Vector3(0, 0.4, 0), Vector3.UP, 60.0, 2.6, EMBER)

func slam(floor_at: Vector3) -> void:
	pool.crack(floor_at, 2.9, 2.2)
	pool.ring(floor_at + Vector3(0, 0.08, 0), 4.2, 0.45, false, {&"width": 0.11, &"strength": 0.85})
	pool.ring(floor_at + Vector3(0, 0.1, 0), 2.4, 0.32, false, {&"edge": EMBER}, 0.05)
	pool.burst(&"debris", floor_at + Vector3(0, 0.15, 0), Vector3.UP, 55.0, 8.5, Color(0.17, 0.12, 0.11))
	pool.burst(&"motes", floor_at + Vector3(0, 0.3, 0), Vector3.UP, 80.0, 4.0, EMBER)
	pool.burst(&"ash", floor_at + Vector3(0, 0.3, 0), Vector3(1, 0.05, 0), 180.0, 11.0, ASH)

func launch(floor_at: Vector3) -> void:
	pool.ring(floor_at + Vector3(0, 0.07, 0), 1.7, 0.3)
	pool.stroke(floor_at + Vector3(0, 1.7, 0), PI * 0.5 - 0.1, 3.8, 0.8, 0.3)
	pool.burst(&"motes", floor_at + Vector3(0, 0.3, 0), Vector3.UP, 30.0, 6.0, EMBER)

## A crown of gold needles at the blade, then a ripple in the air and on the floor.
func perfect_guard(at: Vector3, facing: Vector3) -> void:
	pool.crown(at, 3.2, 0.3, GOLD, 16.0)
	pool.crown(at, 1.7, 0.2, IVORY, 9.0)
	pool.ring(at, 2.0, 0.34, true, {&"edge": GOLD, &"width": 0.11, &"boost": 1.6})
	pool.ring(Vector3(at.x, at.y - 1.1, at.z), 2.4, 0.4, false, {&"edge": GOLD, &"width": 0.07, &"strength": 0.8}, 0.05)
	pool.burst(&"needles", at, facing + Vector3(0, 0.3, 0), 75.0, 14.0, GOLD)

## The body goes to ash along the blow: dark streaks, live embers and one brush mark.
func death(at: Vector3, away: Vector3) -> void:
	var chest := at + Vector3(0, 1.0, 0)
	var angle := _screen_angle(chest, away)
	pool.stroke(chest + away * 0.9, angle, 4.2, 0.95, 0.42, 0.0, {&"edge": EMBER, &"boost": 1.15, &"ink_width": 1.4})
	pool.burst(&"ash", chest, away + Vector3(0, 0.18, 0), 24.0, 15.0, ASH)
	pool.burst(&"needles", chest, away + Vector3(0, 0.3, 0), 34.0, 12.0, EMBER)
	pool.burst(&"motes", chest, away + Vector3.UP, 45.0, 3.4, EMBER)

func rank_up(rank: int) -> void:
	var ground := _motor.global_position - Vector3(0, FEET, 0)
	var colour := IVORY if rank > RANK_S else GOLD
	pool.ring(ground + Vector3(0, 0.07, 0), 3.0, 0.6, false, {&"edge": colour, &"width": 0.09, &"ink": Color(0.3, 0.17, 0.04)})
	pool.ring(ground + Vector3(0, 0.09, 0), 1.8, 0.45, false, {&"edge": colour, &"width": 0.07}, 0.1)
	pool.burst(&"motes", ground + Vector3(0, 0.3, 0), Vector3.UP, 20.0, 4.2, colour)
	pool.burst(&"needles", ground + Vector3(0, 0.4, 0), Vector3.UP, 30.0, 9.0, colour)

## The dodge leaves a dry ink smear and a few flakes behind Kane.
func dodge_smear() -> void:
	var facing: Vector3 = _player.get("_dodge_dir") if _player.get("_dodge_dir") is Vector3 else _motor.get("facing")
	var chest := _motor.global_position + Vector3(0, -0.15, 0)
	var back := chest - facing * 1.2
	pool.stroke(back, _screen_angle(chest, facing), 2.4, 0.55, 0.26, 0.0, {&"edge": Color(0.6, 0.55, 0.52), &"bleed": Color(0.1, 0.07, 0.07), &"boost": 1.0, &"ink_width": 1.4, &"opacity": 0.55})
	pool.burst(&"petals", back, -facing, 40.0, 3.0, Color(0.16, 0.12, 0.12, 0.85))

# ---- chapter III and Kagari's time ---------------------------------------

## A string parts: a white-gold glint where it breaks and threads of light thrown off both ends.
func string_snap(at: Vector3, top: Vector3) -> void:
	var up := (top - at).normalized()
	pool.crown(at, 2.0, 0.22, GOLD, 8.0)
	pool.stroke(at, _screen_angle(at, up) + 1.35, 2.4, 0.2, 0.24, 0.0, {&"edge": IVORY, &"bleed": Color(0.7, 0.45, 0.1), &"boost": 1.7})
	pool.burst(&"needles", at, up, 35.0, 10.0, IVORY)
	pool.burst(&"petals", at, Vector3.UP, 90.0, 3.5, Color(1.0, 0.85, 0.5, 0.9))

## A puppet is drawn upright: threads of light run up as they tighten.
func puppet_rise(floor_at: Vector3) -> void:
	pool.ring(floor_at + Vector3(0, 0.06, 0), 1.3, 0.45, false, {&"edge": IVORY, &"width": 0.12})
	for k in 3:
		pool.stroke(floor_at + Vector3((k - 1) * 0.5, 2.2 + 0.25 * k, 0), PI * 0.5, 4.4, 0.34, 0.45, 0.05 * k, {&"edge": IVORY, &"bleed": Color(0.6, 0.42, 0.12), &"boost": 1.7, &"ink_width": 0.7})
	pool.burst(&"motes", floor_at + Vector3(0, 0.2, 0), Vector3.UP, 25.0, 5.5, GOLD)
	pool.burst(&"needles", floor_at + Vector3(0, 0.3, 0), Vector3.UP, 20.0, 10.0, IVORY)

## The bell speaks: ivory waves roll out over the floor he struck.
func toll(floor_at: Vector3, radius: float, bell: Vector3) -> void:
	for k in 3:
		pool.ring(floor_at + Vector3(0, 0.1 + 0.01 * k, 0), radius * (1.15 - 0.22 * k), 0.55, false, {&"edge": IVORY if k < 2 else GOLD, &"width": 0.075 - 0.015 * k, &"strength": 0.9}, 0.09 * k)
	pool.ring(bell, radius * 0.7, 0.45, true, {&"edge": GOLD, &"width": 0.05, &"strength": 0.55})
	pool.crack(floor_at, radius * 0.6, 1.4)
	pool.burst(&"debris", floor_at + Vector3(0, 0.15, 0), Vector3.UP, 70.0, 7.0, Color(0.17, 0.12, 0.11))
	pool.burst(&"ash", floor_at + Vector3(0, 0.3, 0), Vector3(1, 0.05, 0), 180.0, radius * 3.0, ASH)

## He kneels for good: the last strings fall as light.
func subdual(floor_at: Vector3) -> void:
	var chest := floor_at + Vector3(0, 1.4, 0)
	pool.ring(floor_at + Vector3(0, 0.08, 0), 5.0, 0.9, false, {&"edge": IVORY, &"width": 0.07})
	pool.crown(chest, 4.5, 0.35, IVORY, 20.0)
	pool.burst(&"petals", chest + Vector3.UP, Vector3.UP, 90.0, 6.5, Color(0.93, 0.88, 0.78, 0.9))
	pool.burst(&"motes", floor_at + Vector3(0, 0.5, 0), Vector3.UP, 45.0, 4.0, GOLD)
	veil(0.45, 0.8, chest)

func time_stops(floor_at: Vector3, radius: float) -> void:
	pool.ring(floor_at + Vector3(0, 0.07, 0), radius, 0.4, false, {&"edge": GOLD, &"width": 0.06, &"ink": Color(0.3, 0.17, 0.04)})

## The held hour breaks like a pane.
func time_shatters(floor_at: Vector3, radius: float) -> void:
	for k in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 5.0 + 0.4) * radius * 0.55
		var at := floor_at + ray + Vector3(0, 0.9, 0)
		pool.stroke(at, TAU * k / 5.0 * 2.3, radius * 0.75, 0.16, 0.28, 0.02 * k, {&"edge": IVORY, &"bleed": Color(0.75, 0.52, 0.14), &"boost": 1.6})
		pool.crown(at, 1.5, 0.24, GOLD, 7.0)
	pool.ring(floor_at + Vector3(0, 0.09, 0), radius * 1.1, 0.35, false, {&"edge": IVORY, &"width": 0.05})
	pool.burst(&"petals", floor_at + Vector3(0, 1.2, 0), Vector3.UP, 120.0, radius * 1.3, Color(1.0, 0.87, 0.55, 0.9))
	pool.burst(&"needles", floor_at + Vector3(0, 1.0, 0), Vector3.UP, 100.0, radius * 2.2, GOLD)

## Her whip of light from a dragged foe back to the heart of the zone.
func pull(from: Vector3, to: Vector3) -> void:
	var a := from + Vector3(0, 1.0, 0)
	var b := to + Vector3(0, 1.0, 0)
	var length := a.distance_to(b)
	if length > 0.3:
		pool.stroke(a.lerp(b, 0.5), _screen_angle(a, b - a), length * 1.15, 0.45, 0.3, 0.0, {&"edge": GOLD, &"bleed": Color(0.6, 0.35, 0.05), &"boost": 1.6})
	pool.ring(to + Vector3(0, 0.07, 0), 1.6, 0.35, false, {&"edge": GOLD, &"width": 0.09})
	pool.burst(&"motes", a, (b - a).normalized(), 20.0, 7.0, GOLD)

func arrow_lands(at: Vector3, from: Vector3) -> void:
	pool.stroke(at, _screen_angle(at, at - from), 4.0, 0.3, 0.26, 0.0, {&"edge": IVORY, &"bleed": Color(0.75, 0.52, 0.14), &"boost": 1.8})
	pool.crown(at, 2.8, 0.26, GOLD, 16.0)
	pool.ring(at, 1.6, 0.3, true, {&"edge": GOLD, &"width": 0.08})
	pool.burst(&"needles", at, at - from, 60.0, 11.0, GOLD)

# ---- screen ------------------------------------------------------------------

## A short dimming toward the frame's edges. Off at Low effects, never a white flash, never repeated as a strobe.
func veil(peak: float, seconds: float, focus: Vector3) -> void:
	if GameSettings.effects_level() == 0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_veil_mat.set_shader_parameter(&"centre", cam.unproject_position(focus) / get_viewport().get_visible_rect().size)
	_veil_peak = maxf(peak, _veil_peak * (1.0 - _veil_age / maxf(_veil_life, 0.001)))
	_veil_life = seconds
	_veil_age = 0.0
	_veil_mat.set_shader_parameter(&"amount", _veil_peak)
	_veil.visible = true

func _step_veil(delta: float) -> void:
	if not _veil.visible:
		return
	_veil_age += delta
	var k := _veil_age / _veil_life
	if k >= 1.0:
		_veil.visible = false
		_veil_peak = 0.0
		return
	_veil_mat.set_shader_parameter(&"amount", _veil_peak * (1.0 - k * k))

# ---- helpers -------------------------------------------------------------

## The blow's level direction: from the player to the struck body.
func _away(at: Vector3) -> Vector3:
	var d := at - (_motor.global_position if _motor != null else at + Vector3.BACK)
	d.y = 0.0
	return d.normalized() if d.length_squared() > 0.0001 else Vector3.RIGHT

## The angle a world direction from `at` makes on screen, radians from screen-right.
func _screen_angle(at: Vector3, dir: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var d := cam.unproject_position(at + dir) - cam.unproject_position(at)
	return atan2(-d.y, d.x)
