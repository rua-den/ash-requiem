class_name KagariKit
extends CharacterKit
## Kagari, crimson-hooded rogue. Ability "Sigil Ward": a 3.2 m seal that halves enemy speed for 6 s.
## Passive "Purifying Parry": perfect guards restore HP and lengthen the active ward.
##
## The slow is applied by running an enemy's physics process on only part of the ticks while it
## stands inside the seal (no enemy code is touched; windups stretch with movement).

const WARD_RADIUS := 3.2
const WARD_SECONDS := 6.0
const SLOW_FACTOR := 0.5
const PERFECT_GUARD_HEAL := 10.0
const PERFECT_GUARD_EXTEND := 1.5
const FOOT_OFFSET := 0.9

var ward: AshWardSeal
const WARD_SLOW_SOURCE := &"kagari_ward"
var _slowed: Dictionary = {}

func _activate() -> bool:
	if is_instance_valid(ward):
		ward.queue_free()
	var m := motor()
	var ground := Vector3(m.global_position.x, m.global_position.y - FOOT_OFFSET, m.global_position.z)
	ward = AshWardSeal.spawn(fx_parent(), ground, WARD_RADIUS, WARD_SECONDS)
	return true

func ward_active() -> bool:
	return is_instance_valid(ward) and not ward.is_queued_for_deletion()

func _active_ratio() -> float:
	return clampf(ward.remaining / ward.duration, 0.0, 1.0) if ward_active() else 0.0

func _tick(_delta: float) -> void:
	var active := ward_active()
	var seen: Dictionary = {}
	for e in _enemies:
		if not is_instance_valid(e):
			continue
		var id := (e as Object).get_instance_id()
		seen[id] = true
		var inside: bool = active and bool(e.get("alive")) and ward.contains_flat((e as Node3D).global_position)
		if inside:
			_slowed[id] = true
			_set_slow(e, SLOW_FACTOR)
		elif _slowed.has(id):
			_release_enemy(e, id)
	for id in _slowed.keys():
		if not seen.has(id):
			_slowed.erase(id)

## Slows an enemy through its EnemyStatus speed scale (movement and windup timers),
## so it keeps reacting to hits normally.
func _set_slow(e: Node, scale: float) -> void:
	var st: Variant = e.get("status")
	if st != null and (st as Object).has_method("set_external_slow"):
		st.set_external_slow(WARD_SLOW_SOURCE, scale)

func is_slowed(enemy: Node) -> bool:
	return _slowed.has((enemy as Object).get_instance_id())

func _release_enemy(e: Node, id: int) -> void:
	_slowed.erase(id)
	if is_instance_valid(e):
		_set_slow(e, 1.0)

func _release_all() -> void:
	for e in _enemies:
		if is_instance_valid(e) and _slowed.has((e as Object).get_instance_id()):
			_set_slow(e, 1.0)
	_slowed.clear()

func _on_player_damaged(result: Dictionary) -> void:
	if String(result.get("outcome", "")) != "perfect_guard":
		return
	var healed := heal(PERFECT_GUARD_HEAL)
	if ward_active():
		ward.extend(PERFECT_GUARD_EXTEND)
	var m := motor()
	if m != null:
		AshHitSpark.spawn(fx_parent(), m.global_position + Vector3(0, 0.2, 0), Vector3.ZERO, Color(1.0, 0.85, 0.45), 30, 3.2, 0.07)
		if healed > 0.0:
			AshDamageNumber.spawn(fx_parent(), m.global_position + Vector3(0, 1.9, 0), healed, false, Color(0.6, 1.0, 0.65))
	passive_triggered.emit("Purifying Parry")

func _exit_tree() -> void:
	_release_all()
	if is_instance_valid(ward):
		ward.queue_free()
