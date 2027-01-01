class_name AshR2EpitaphSeam
extends RefCounted
## One transient, real-hit seam for an explicitly selected Training prototype.
## The hook enriches only the ordinary hit's posture payload; it never deals a hit itself.

const TUNING := preload("res://game/weapons/katana/skills/r2_epitaph_tuning.tres")
const BOSS_LIMITS := preload("res://game/weapons/framework/boss_limits.gd")
const ORDINARY_ELITE := preload("res://game/enemy/elite.gd")
const WEAPON_ID := &"katana"
const SKILL_ID := &"katana_epitaph_cut"
const ACTION_ID := &"katana_skill_epitaph_r2"
const NORMAL_ACTIONS: Array[StringName] = [&"light_opener", &"light_follow", &"light_finish",
	&"heavy_neutral", &"heavy_finish", &"katana_heavy_focus", &"katana_heavy_sweep_spin"]
const CONSUME := &"r2_epitaph_consume"

var _player_ref: WeakRef
var _arena_ref: WeakRef
var _receiver_ref: WeakRef
var _receiver_id := -1
var _axis := Vector3.ZERO
var _expires_tick := -1
var _mark_instance := -1
var _last_mark_instance := -1

## The owning weapon decides whether this effect is selected in the admitted session.
static func selected_for(player: Node) -> bool:
	return AshR2TrainingSession.chosen_for(player, WEAPON_ID) == SKILL_ID

func bind(player: Node) -> void:
	clear()
	_player_ref = weakref(player) if is_instance_valid(player) else null
	_arena_ref = weakref(player.get_parent()) if is_instance_valid(player) and player.get_parent() != null else null

## Explicit swap/death/restart/leave cleanup from the composition root. Binding is retained until the owner unbinds.
func clear() -> void:
	_clear_mark()
	_last_mark_instance = -1

func _clear_mark() -> void:
	_receiver_ref = null
	_receiver_id = -1
	_axis = Vector3.ZERO
	_expires_tick = -1
	_mark_instance = -1

func _ref_player() -> Node:
	return _player_ref.get_ref() as Node if _player_ref != null else null

func _ref_arena() -> Node:
	return _arena_ref.get_ref() as Node if _arena_ref != null else null

func _receiver() -> HitReceiver:
	return _receiver_ref.get_ref() as HitReceiver if _receiver_ref != null else null

func _active_player() -> Node:
	var player := _ref_player()
	var arena := _ref_arena()
	if player == null or arena == null or not player.is_inside_tree() or player.is_queued_for_deletion() \
			or not arena.is_inside_tree() or arena.is_queued_for_deletion() \
			or player.get_parent() != arena or not AshR2TrainingSession.active_for_player(player) or player.is_dead():
		return null
	var weapon: WeaponDef = player.active_weapon()
	if weapon == null or weapon.id != WEAPON_ID or not selected_for(player):
		return null
	return player

## Only ordinary base elites are eligible; authored campaign subclasses, shield/puppet/socket/boss are not.
func _living_target(receiver: HitReceiver, id: int) -> AshElite:
	if not is_instance_valid(receiver) or not receiver.is_inside_tree() or receiver.is_queued_for_deletion() \
			or receiver.receiver_id != id or not receiver.is_alive():
		return null
	var target := receiver.get_parent() as AshElite
	var arena := _ref_arena()
	if target == null or target.get_script() != ORDINARY_ELITE or target.is_dead() or not target.alive \
			or not target.enabled or target.is_queued_for_deletion() or not target.is_inside_tree() or arena == null \
			or not arena.is_ancestor_of(target) or not (arena.get("grunts") as Array).has(target) \
			or target.receiver != receiver or target.stable_id != id or BOSS_LIMITS.boss_of(receiver) != null:
		return null
	return target

## Same conditions as AshElite.add_posture; a marked body may temporarily leave this set without losing its seam.
func _can_take_posture(target: AshElite) -> bool:
	return target != null and target.state not in [AshGrunt.State.DEAD, AshGrunt.State.STAGGER,
		AshGrunt.State.AIRBORNE, AshGrunt.State.GETUP]

func advance(tick: int) -> void:
	if _active_player() == null:
		clear()
		return
	if _receiver_id > 0 and (tick >= _expires_tick or _living_target(_receiver(), _receiver_id) == null):
		_clear_mark()

func _direction(target: AshElite, origin: Vector3) -> Vector3:
	var flat: Vector3 = (target.global_position - origin) * Vector3(1, 0, 1)
	return flat.normalized() if flat.is_finite() and flat.length_squared() > 0.000001 else Vector3.ZERO

func _normal(action: CombatAction, player: Node) -> bool:
	if action == null or action.action_id not in NORMAL_ACTIONS or action.source_constraint != CombatAction.SourceConstraint.GROUND:
		return false
	if action.tags.has(&"skill") or action.tags.has(&"ultimate") or action.tags.has(&"grapple") \
			or action.tags.has(&"launcher") or not player.motor.is_on_floor():
		return false
	return true

func _actual_loss(event: Dictionary) -> bool:
	if not event.has("health_before") or not event.has("health_after"):
		return false
	var before := float(event.health_before)
	var after := float(event.health_after)
	return is_finite(before) and is_finite(after) and before > after

func prepare(action: CombatAction, receiver: HitReceiver, payload: Dictionary, origin: Vector3,
		_facing: Vector3, contact_clear: bool) -> Dictionary:
	var player := _active_player()
	if player == null:
		clear()
		return payload
	advance(int(player.physics_tick))
	if not TUNING.is_valid() or not contact_clear or not _normal(action, player) or receiver != _receiver():
		return payload
	var target := _living_target(receiver, _receiver_id)
	if not _can_take_posture(target):
		return payload
	var style := String(payload.get("style_event", ""))
	var damage := float(payload.get("damage", 0.0))
	if style.is_empty() or style.begins_with("issen") or EnemyStatus.is_status_damage(style) or not is_finite(damage) or damage <= 0.0:
		return payload
	var direction := _direction(target, origin)
	if direction.is_zero_approx() or absf(direction.dot(_axis)) > TUNING.lateral_dot_max:
		return payload
	var gain := float(payload.get("posture_gain", -1.0))
	if gain < 0.0:
		gain = EnemyStatus.posture_for_event(payload)
	if gain < 0.0:
		gain = AshElite.posture_for_style(style)
	if not is_finite(gain):
		return payload
	# Use the exact existing reaction order/base and enrich the same immutable receipt after this boundary.
	payload["posture_gain"] = gain + TUNING.posture_bonus
	payload[CONSUME] = _mark_instance
	return payload

func accepted(action: CombatAction, receiver: HitReceiver, event: Dictionary, origin: Vector3,
		_facing: Vector3, contact_clear: bool) -> void:
	var player := _active_player()
	if player == null:
		clear()
		return
	# Do not expire a valid receipt between prepare and acceptance: both were synchronous on this tick.
	if not TUNING.is_valid() or not contact_clear or not _actual_loss(event) or action == null:
		return
	if _normal(action, player):
		if receiver == _receiver() and receiver.receiver_id == _receiver_id and event.get(CONSUME, -2) == _mark_instance \
				and int(player.physics_tick) < _expires_tick:
			_clear_mark()
		return
	if action.action_id != ACTION_ID or StringName(event.get("skill_cast", "")) != ACTION_ID:
		return
	var instance := int(event.get("attack_instance", 0))
	if instance <= 0 or instance == _last_mark_instance or not is_instance_valid(receiver):
		return
	var id := int(event.get("receiver_id", -1))
	var target := _living_target(receiver, id)
	if not _can_take_posture(target):
		return
	var axis := _direction(target, origin)
	if axis.is_zero_approx():
		return
	# MeleeHitbox orders actual accepted receiver IDs. First eligible positive contact wins, across the entire cast.
	_receiver_ref = weakref(receiver)
	_receiver_id = id
	_axis = axis
	_mark_instance = instance
	_last_mark_instance = instance
	_expires_tick = int(player.physics_tick) + TUNING.lifetime_ticks

## Read-only cue/QA receipt. No scene object or gameplay authority escapes this snapshot.
func snapshot() -> Dictionary:
	var player := _active_player()
	var target := _living_target(_receiver(), _receiver_id)
	if player == null or target == null or int(player.physics_tick) >= _expires_tick:
		return {}
	var view := {"receiver_id": _receiver_id, "axis": _axis, "expires_tick": _expires_tick,
		"target_position": target.global_position, "cast_instance": _mark_instance}
	view.make_read_only()
	return view
