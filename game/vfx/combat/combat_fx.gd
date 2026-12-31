class_name AshCombatFx
extends Node3D
## The spectacle of a fight: ink, ash, struck sparks, dust and cracked stone. It only listens to combat signals and
## reads positions; nothing here writes combat state, and no node here has gameplay.

const VEIL_SHADER := preload("res://game/vfx/combat/fx_veil.gdshader")
const FEET := 0.91 # the player motor's height above its floor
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
		block(at, facing.normalized())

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
		pool.begin()
		var chest := at + Vector3(0, 1.15, 0)
		pool.glint(chest, 1.3, 0.08, AshFxPool.GOLD, PI * 0.5)
		pool.sparks(chest, Vector3.UP, 20.0, 12.0, 8, at.y, 0.28)
	else:
		light_hit(at, _away(at))

func _on_died(enemy: Node) -> void:
	if not (enemy is Node3D) or enemy.has_meta(AshBurster.SELF_BURST):
		return
	var at: Vector3 = (enemy as Node3D).global_position
	death(at, _away(at))

# ---- effects (also the staging entry points) ---------------------------------

## The signature cut: one razor line through the body, ink bleeding out of it, ash sifting down afterwards.
## A true Issen gets a beat of its own: the line catches again and the body bursts.
func issen(at: Vector3, away: Vector3, true_cut: bool) -> void:
	pool.begin()
	var chest := at + Vector3(0, 1.2, 0)
	var angle := _screen_angle(chest, away)
	angle = clampf(wrapf(angle, -PI * 0.5, PI * 0.5), -0.55, 0.55)
	if absf(angle) < 0.26:
		angle = 0.4
	var through := chest + Vector3(away.x, 0.0, away.z) * 0.5
	var line := _screen_axis(angle)
	_side = -_side
	var length := 8.6 if true_cut else 7.0
	pool.cut(through, angle, length, 1.3, 0.34 * _side, 0.85)
	pool.glint(chest, 1.9, 0.11, AshFxPool.GOLD, angle)
	for i in 4:
		var p := through + line * lerpf(-1.3, 1.6, i / 3.0)
		var tint := AshFxPool.BLOOD if i % 2 == 0 else AshFxPool.INK_DARK
		pool.ink(p, line * (0.9 if i > 1 else -0.9), 0.35, 1.5 - 0.18 * absf(i - 1.5), 0.8, Color(tint, 0.8),
			1 if i % 2 == 0 else 3, at.y, angle, 1.1, 0.12, 0.09 + 0.02 * i)
		pool.ash(p, Vector3.UP + away * 0.6, 80.0, 1.6, 7, at.y, 1.7, 0.12, 0.22)
	pool.stain(at + Vector3(away.x, 0, away.z) * 1.1, away, 1.5, 3.0, Color(0.2, 0.02, 0.02), 0.1)
	pool.sparks(chest, line, 9.0, 17.0, 5, at.y, 0.22, AshFxPool.GOLD, 0.0, 0.04)
	pool.sparks(chest, -line, 9.0, 13.0, 4, at.y, 0.22, AshFxPool.GOLD, 0.0, 0.04)
	pool.embers(chest, away + Vector3(0, 0.5, 0), 60.0, 3.0, 9, at.y, 1.3, AshFxPool.EMBER, 0.5, 0.1, 0.5)
	pool.flare(chest, Color(1.0, 0.86, 0.66), 2.6, 5.0, 0.24)
	if true_cut:
		var beat := 0.2
		pool.cut(through, angle, length * 0.92, 0.6, 0.34 * _side, 0.5, beat, AshFxPool.IVORY, AshFxPool.EMBER,
			AshFxPool.INK_DARK, Vector3(1.0, 0.9, 0.0))
		pool.ink(chest, away * 1.5, 0.9, 3.4, 0.85, Color(AshFxPool.BLOOD, 0.9), 2, at.y, angle, 0.2, 0.3, beat)
		pool.glint(chest, 2.8, 0.13, AshFxPool.IVORY, angle + 0.9, beat)
		pool.dust_ring(at, 2.7, 18, Color(AshFxPool.DUST, 0.42), 0.95, beat)
		pool.scorch(at, 1.6, 2.4, 1.0, beat)
		pool.sparks(chest, Vector3.UP, 100.0, 10.0, 16, at.y, 0.5, AshFxPool.GOLD, beat)
		pool.flare(chest, AshFxPool.GOLD, 3.6, 6.5, 0.45, beat)
	veil(0.5 if true_cut else 0.32, 0.55 if true_cut else 0.4, chest)

## Constant, so tiny: a glint, a few sparks and a breath of grit.
func light_hit(at: Vector3, away: Vector3) -> void:
	pool.begin()
	var chest := at + Vector3(0, 1.15, 0) - away * 0.32
	_side = -_side
	pool.glint(chest, 0.85, 0.07, AshFxPool.GOLD, _screen_angle(chest, away) + _side * 0.9)
	pool.sparks(chest, away + Vector3(0, 0.3, 0), 34.0, 9.0, 5, at.y, 0.2, AshFxPool.GOLD, 0.0, 0.035)
	pool.wisp(chest, away * 1.6, 0.35, 0.95, 0.36, Color(AshFxPool.DUST, 0.4), at.y)

func heavy_hit(at: Vector3, away: Vector3, finisher: bool) -> void:
	pool.begin()
	var chest := at + Vector3(0, 1.15, 0)
	var front := chest - away * 0.3
	var angle := _screen_angle(chest, away)
	_side = -_side
	pool.glint(front, 2.4 if finisher else 1.9, 0.09, AshFxPool.GOLD, angle + _side * 0.7)
	# The body of the blow: ink thrown through the struck body in the direction of travel.
	pool.ink(chest + away * 0.85 - Vector3(0, 0.1, 0), away * 7.0, 0.7, 2.5 if finisher else 1.9, 0.45,
		Color(0.34, 0.035, 0.03, 0.9), 0, at.y, angle, 0.7, 0.0)
	pool.sparks(front, away + Vector3(0, 0.45, 0), 40.0, 12.0, 14 if finisher else 10, at.y, 0.36)
	for i in 3:
		var side := away.rotated(Vector3.UP, (i - 1) * 0.6)
		pool.puff(at + away * 0.2 + Vector3(0, 0.2, 0), side * 4.0, 0.4, 1.5 if finisher else 1.25, 0.7,
			Color(AshFxPool.DUST, 0.5), at.y, 0.02, 5.0)
	pool.embers(chest, away + Vector3.UP, 55.0, 3.0, 7 if finisher else 5, at.y, 0.9, AshFxPool.EMBER, 0.6, 0.04)
	pool.flare(front, Color(1.0, 0.62, 0.3), 2.6 if finisher else 1.8, 3.8, 0.2)
	if finisher:
		pool.stain(at + away * 1.2, away, 1.1, 2.4, Color(0.19, 0.022, 0.02), 0.06)
		pool.scorch(at, 1.35, 2.2, 0.8)
		pool.chips(at, away + Vector3.UP, 38.0, 5.5, 5)
		pool.ripple(chest, 3.0, 0.2, 0.7)

## Stone breaks: a mark in the floor, dust rolling out along it, a few chips, embers left drifting.
func slam(floor_at: Vector3) -> void:
	pool.begin()
	pool.glint(floor_at + Vector3(0, 0.4, 0), 2.2, 0.1, AshFxPool.GOLD, 0.3)
	pool.scorch(floor_at, 2.8, 3.4, 1.0)
	pool.dust_ring(floor_at, 3.0, 28, Color(0.68, 0.57, 0.48, 0.95), 1.15)
	pool.dust_ring(floor_at, 1.7, 12, Color(0.26, 0.21, 0.2, 0.75), 0.85, 0.05)
	for i in 4:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + 0.5)
		pool.puff(floor_at + ray * 0.45 + Vector3(0, 0.35, 0), ray * 1.2 + Vector3(0, 2.6, 0), 0.6, 1.8, 1.2,
			Color(AshFxPool.SOOT, 0.52), floor_at.y, 0.03, 3.5, 0.6)
	pool.chips(floor_at, Vector3.UP, 55.0, 7.0, 11)
	pool.sparks(floor_at + Vector3(0, 0.2, 0), Vector3.UP, 75.0, 10.0, 14, floor_at.y, 0.45, AshFxPool.EMBER)
	pool.embers(floor_at + Vector3(0, 0.3, 0), Vector3.UP, 85.0, 3.6, 20, floor_at.y, 1.5, AshFxPool.EMBER, 0.6, 0.08, 1.0)
	pool.flare(floor_at + Vector3(0, 0.8, 0), Color(1.0, 0.55, 0.22), 3.2, 6.0, 0.45)

func launch(floor_at: Vector3) -> void:
	pool.begin()
	pool.dust_ring(floor_at, 1.5, 11, Color(AshFxPool.DUST, 0.45), 0.6)
	for i in 3:
		pool.wisp(floor_at + Vector3((i - 1) * 0.25, 0.4, 0), Vector3(0, 4.5 + i, 0), 0.5, 1.4, 0.55,
			Color(AshFxPool.DUST, 0.5), floor_at.y, 0.03 * i, 4.0, 0.8)
	pool.sparks(floor_at + Vector3(0, 0.5, 0), Vector3.UP, 16.0, 13.0, 9, floor_at.y, 0.3)
	pool.embers(floor_at + Vector3(0, 0.4, 0), Vector3.UP, 25.0, 5.0, 8, floor_at.y, 0.8)

## Steel on steel: a hot star, sparks that fall and skip, bent air, and dark smoke behind to set them off.
func perfect_guard(at: Vector3, facing: Vector3) -> void:
	pool.begin()
	var floor_y := at.y - 1.16
	var angle := _screen_angle(at, facing)
	pool.glint(at, 3.0, 0.19, AshFxPool.GOLD, angle + 0.3)
	pool.glint(at, 1.5, 0.11, AshFxPool.IVORY, angle + 1.1)
	for i in 3:
		var side := facing.rotated(Vector3.UP, (i - 1) * 0.9)
		pool.puff(at + facing * 0.3 - Vector3(0, 0.15, 0), side * 2.4 + Vector3(0, 0.3 * i, 0), 0.55, 1.6, 0.65,
			Color(AshFxPool.SOOT, 0.72), floor_y, 0.0, 4.5)
	pool.sparks(at, facing + Vector3(0, 0.55, 0), 70.0, 13.0, 20, floor_y, 0.55)
	pool.sparks(at, -facing * 0.35 + Vector3.UP, 65.0, 9.0, 8, floor_y, 0.5)
	pool.embers(at, facing + Vector3.UP, 70.0, 3.0, 6, floor_y, 0.8, AshFxPool.GOLD, -0.6)
	pool.ripple(at, 4.6, 0.24, 1.2)
	pool.flare(at, Color(1.0, 0.75, 0.38), 3.4, 4.8, 0.26)
	pool.dust_ring(Vector3(at.x, floor_y, at.z), 1.3, 9, Color(AshFxPool.DUST, 0.3), 0.5, 0.03)

## A blocked blow: a small dull spark, clearly less than a perfect one.
func block(at: Vector3, facing: Vector3) -> void:
	pool.begin()
	var floor_y := at.y - 1.16
	pool.glint(at, 0.9, 0.08, Color(0.72, 0.76, 0.86), 0.4)
	pool.sparks(at, facing + Vector3(0, 0.4, 0), 55.0, 7.0, 7, floor_y, 0.28, Color(0.86, 0.78, 0.64), 0.0, 0.035)
	pool.wisp(at, facing * 1.4, 0.3, 0.9, 0.35, Color(AshFxPool.SOOT, 0.4), floor_y)

## The body gives way along the blow: torn ash, flakes that drift down, coals that rise. No pieces.
func death(at: Vector3, away: Vector3) -> void:
	pool.begin()
	var chest := at + Vector3(0, 1.05, 0)
	var angle := _screen_angle(chest, away)
	pool.ink(chest + away * 0.45, away * 6.0, 0.8, 2.6, 0.7, Color(AshFxPool.INK_DARK, 0.92), 1, at.y, angle, 0.8, 0.35)
	pool.ink(chest + away * 1.0 + Vector3(0, 0.25, 0), away * 8.0, 0.5, 1.8, 0.85, Color(AshFxPool.SOOT, 0.85), 1,
		at.y, angle + 0.25, 1.0, 0.15, 0.05)
	pool.ash(chest, away + Vector3(0, 0.18, 0), 34.0, 10.0, 36, at.y, 1.5, 0.0, 0.42, AshFxPool.ASH, 0.12)
	pool.ash(chest, Vector3.UP, 90.0, 2.2, 14, at.y, 1.9, 0.08, 0.45)
	pool.embers(chest, away + Vector3(0, 0.7, 0), 55.0, 4.5, 16, at.y, 1.3, AshFxPool.EMBER, 0.7, 0.03, 0.4)
	for i in 4:
		pool.puff(chest + away * 0.2 * i - Vector3(0, 0.2 * (i % 2), 0), away * (1.4 + i * 0.7) + Vector3(0, 0.3, 0),
			0.55, 1.7, 1.0, Color(AshFxPool.SOOT, 0.55), at.y, 0.025 * i)
	pool.sparks(chest, away + Vector3(0, 0.3, 0), 30.0, 10.0, 6, at.y, 0.3, AshFxPool.EMBER)
	pool.flare(chest, AshFxPool.EMBER, 1.7, 4.2, 0.4)
	pool.stain(at + away * 1.1, away, 1.4, 3.2, Color(0.11, 0.035, 0.03), 0.08)

func rank_up(rank: int) -> void:
	pool.begin()
	var ground := _motor.global_position - Vector3(0, FEET, 0)
	var colour := AshFxPool.IVORY if rank > RANK_S else AshFxPool.GOLD
	for i in 12:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
		pool.embers(ground + ray * 0.95 + Vector3(0, 0.15, 0), Vector3.UP, 8.0, 3.6, 1, ground.y, 0.95, colour, 1.2, 0.0, 0.08)
	pool.dust_ring(ground, 1.7, 12, Color(AshFxPool.DUST, 0.32), 0.8)
	pool.flare(ground + Vector3(0, 0.9, 0), colour, 1.3, 4.0, 0.7)

## The dodge scuffs the floor behind Kane: quiet, it happens all the time.
func dodge_smear() -> void:
	pool.begin()
	var facing: Vector3 = _player.get("_dodge_dir") if _player.get("_dodge_dir") is Vector3 else _motor.get("facing")
	var ground := _motor.global_position - Vector3(0, FEET, 0)
	for i in 3:
		pool.puff(ground - facing * (0.15 + 0.3 * i) + Vector3(0, 0.22, 0), -facing * (2.0 - 0.4 * i), 0.3, 0.95, 0.5,
			Color(AshFxPool.DUST, 0.4), ground.y, 0.02 * i, 4.0, 0.15)
	pool.ash(ground + Vector3(0, 0.7, 0), -facing, 35.0, 2.6, 6, ground.y, 0.8, 0.0, 0.3)

# ---- chapter III and Kagari's time ---------------------------------------

## A string parts: a glint where it breaks and both ends whipping away.
func string_snap(at: Vector3, top: Vector3) -> void:
	pool.begin()
	var up := (top - at).normalized()
	var angle := _screen_angle(at, up)
	var floor_y := at.y - 3.0
	pool.glint(at, 1.5, 0.12, AshFxPool.GOLD, angle + 0.8)
	pool.cut(at + up * 0.85, angle + 0.12, 1.7, 0.34, 0.24, 0.4, 0.0, AshFxPool.IVORY, AshFxPool.GOLD, AshFxPool.INK_DARK, Vector3(0.9, 1.0, 0.0))
	pool.cut(at - up * 0.7, angle - 0.18, 1.4, 0.34, -0.22, 0.34, 0.02, AshFxPool.IVORY, AshFxPool.GOLD, AshFxPool.INK_DARK, Vector3(0.9, 1.0, 0.0))
	pool.sparks(at, up, 70.0, 8.0, 9, floor_y, 0.36)
	pool.embers(at, up, 180.0, 2.2, 10, floor_y, 1.1, AshFxPool.GOLD, -1.0, 0.0, 0.2)
	pool.flare(at, AshFxPool.GOLD, 1.4, 3.0, 0.25)

## A puppet is drawn upright: three threads pull taut and dust lifts off the floor.
func puppet_rise(floor_at: Vector3) -> void:
	pool.begin()
	for k in 3:
		pool.cut(floor_at + Vector3((k - 1) * 0.42, 2.2 + 0.22 * k, 0), PI * 0.5 + (k - 1) * 0.04, 4.2, 0.3, 0.07, 0.7,
			0.06 * k, AshFxPool.IVORY, AshFxPool.GOLD, AshFxPool.INK_DARK, Vector3(0.75, 1.0, 0.0))
	pool.dust_ring(floor_at, 1.35, 10, Color(AshFxPool.DUST, 0.45), 0.75)
	pool.embers(floor_at + Vector3(0, 0.3, 0), Vector3.UP, 16.0, 5.0, 14, floor_at.y, 1.0, AshFxPool.GOLD, 0.8, 0.05, 0.45)

## The bell speaks: its air bends, and a wall of pale dust rolls out to the edge of what it struck.
func toll(floor_at: Vector3, radius: float, bell: Vector3) -> void:
	pool.begin()
	pool.glint(bell, 2.8, 0.17, AshFxPool.GOLD, 0.2)
	pool.ripple(bell, radius * 1.7, 0.5, 1.1)
	pool.dust_ring(floor_at, radius, 36, Color(0.72, 0.64, 0.52, 0.55), 1.15)
	pool.dust_ring(floor_at, radius * 0.62, 18, Color(AshFxPool.DUST, 0.42), 0.95, 0.14)
	pool.scorch(floor_at, radius * 0.62, 2.6, 0.55)
	pool.chips(floor_at, Vector3.UP, 70.0, 6.5, 12)
	pool.embers(floor_at + Vector3(0, 0.3, 0), Vector3.UP, 90.0, 3.0, 24, floor_at.y, 1.4, AshFxPool.GOLD, 0.5, 0.05, radius * 0.45)
	pool.flare(floor_at + Vector3(0, 1.3, 0), AshFxPool.GOLD, 3.0, radius * 1.7, 0.6)

## He kneels for good: the last strings fall as light, gold and ash sift down over him.
func subdual(floor_at: Vector3) -> void:
	pool.begin()
	var chest := floor_at + Vector3(0, 1.4, 0)
	for k in 7:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 7.0 + 0.3)
		pool.cut(floor_at + ray * 1.5 + Vector3(0, 2.6, 0), -PI * 0.5 + (k - 3) * 0.05, 3.4, 0.28, 0.12, 0.8, 0.07 * k,
			AshFxPool.IVORY, AshFxPool.GOLD, AshFxPool.INK_DARK, Vector3(0.6, 1.0, 0.0))
	pool.glint(chest, 2.6, 0.2, AshFxPool.IVORY, 0.4)
	pool.dust_ring(floor_at, 3.8, 30, Color(0.7, 0.62, 0.5, 0.36), 1.7)
	pool.embers(chest + Vector3.UP, Vector3.UP, 90.0, 4.0, 30, floor_at.y, 2.2, AshFxPool.GOLD, -0.9, 0.1, 0.8)
	pool.ash(chest + Vector3.UP, Vector3.UP, 100.0, 4.0, 30, floor_at.y, 2.4, 0.15, 0.8)
	pool.flare(chest, AshFxPool.GOLD, 2.4, 7.0, 1.1)
	veil(0.3, 0.8, chest)

## Her hour takes hold: a breath of gold dust out to the rim and motes that stop dead.
func time_stops(floor_at: Vector3, radius: float) -> void:
	pool.begin()
	pool.dust_ring(floor_at, radius, 22, Color(0.78, 0.6, 0.3, 0.26), 0.95)
	pool.embers(floor_at + Vector3(0, 1.1, 0), Vector3.UP, 120.0, radius * 6.0, 18, floor_at.y, 1.3, AshFxPool.GOLD, 0.0, 0.0, 0.5, 9.0, true)
	pool.flare(floor_at + Vector3(0, 1.0, 0), AshFxPool.GOLD, 1.2, radius * 1.6, 0.6)

## The held hour breaks: cracks of light in the air, then everything it held falls.
func time_shatters(floor_at: Vector3, radius: float) -> void:
	pool.begin()
	for k in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 5.0 + 0.4) * radius * 0.5
		pool.cut(floor_at + ray + Vector3(0, 1.0, 0), TAU * k / 5.0 * 2.3, radius * 0.6, 0.24, 0.05, 0.36, 0.025 * k,
			AshFxPool.IVORY, AshFxPool.GOLD, AshFxPool.INK_DARK, Vector3(1.0, 0.8, 0.0))
	pool.glint(floor_at + Vector3(0, 1.2, 0), 2.2, 0.14, AshFxPool.IVORY, 0.5)
	pool.sparks(floor_at + Vector3(0, 1.1, 0), Vector3.UP, 110.0, radius * 3.2, 24, floor_at.y, 0.6)
	pool.embers(floor_at + Vector3(0, 1.3, 0), Vector3.UP, 110.0, radius * 2.0, 26, floor_at.y, 1.2, AshFxPool.GOLD, -3.5, 0.0, radius * 0.4)
	pool.dust_ring(floor_at, radius * 1.05, 20, Color(AshFxPool.DUST, 0.4), 0.85)
	pool.ripple(floor_at + Vector3(0, 1.0, 0), radius * 2.4, 0.3, 1.0)

## Her whip of light from a dragged foe back to the heart of the zone.
func pull(from: Vector3, to: Vector3) -> void:
	pool.begin()
	var a := from + Vector3(0, 1.0, 0)
	var b := to + Vector3(0, 1.0, 0)
	var length := a.distance_to(b)
	if length > 0.3:
		pool.cut(a.lerp(b, 0.5), _screen_angle(a, b - a), length * 1.12, 0.55, 0.3, 0.46, 0.0, AshFxPool.IVORY,
			AshFxPool.GOLD, Color(0.14, 0.08, 0.02), Vector3(0.85, 1.0, 0.35))
		for i in 4:
			pool.embers(a.lerp(b, (i + 0.5) / 4.0), (b - a).normalized(), 30.0, 4.0, 3, to.y, 0.8, AshFxPool.GOLD, -0.5, 0.03, 0.1)
	pool.dust_ring(to, 1.25, 8, Color(AshFxPool.DUST, 0.38), 0.55)
	pool.flare(b, AshFxPool.GOLD, 1.3, 3.2, 0.3)

func arrow_lands(at: Vector3, from: Vector3) -> void:
	pool.begin()
	var back := (from - at).normalized()
	var angle := _screen_angle(at, -back)
	var floor_y := at.y - 1.2
	pool.cut(at + back * 1.2, angle, 3.2, 0.32, 0.03, 0.3, 0.0, AshFxPool.IVORY, AshFxPool.GOLD, AshFxPool.INK_DARK, Vector3(1.0, 0.9, 0.0))
	pool.glint(at, 1.9, 0.12, AshFxPool.GOLD, angle + 0.8)
	pool.sparks(at, back + Vector3(0, 0.45, 0), 55.0, 11.0, 13, floor_y, 0.42)
	for i in 2:
		pool.wisp(at, -back * (1.5 + i), 0.4, 1.3, 0.55, Color(AshFxPool.DUST, 0.5), floor_y, 0.02 * i)
	pool.flare(at, AshFxPool.GOLD, 2.0, 3.6, 0.25)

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

## The world direction that runs across the screen at `angle` radians from screen-right.
func _screen_axis(angle: float) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var basis := cam.global_basis.orthonormalized() if cam != null else Basis.IDENTITY
	return basis.x * cos(angle) + basis.y * sin(angle)

## The angle a world direction from `at` makes on screen, radians from screen-right.
func _screen_angle(at: Vector3, dir: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var d := cam.unproject_position(at + dir) - cam.unproject_position(at)
	return atan2(-d.y, d.x)
