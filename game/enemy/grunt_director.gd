class_name AshGruntDirector
extends Node

@export var tuning: AshDirectorTuning = preload("res://game/enemy/director_tuning.tres")
@export var max_attackers := 1
@export var min_gap_seconds := 0.4
@export var multi_attacker_gap_seconds := 0.6
@export var grunt_cooldown_seconds := 1.0
@export var request_memory_seconds := 0.25

## Campaign reserves simultaneous threats for live bolts and the hot floor.
var reserved_threats := 0
## Set by the Combat Lab arena to the camera's on-screen test. While valid, casters outside the Campaign wait for a
## turn and only start a shot when visible. Invalid everywhere else.
var ranged_view := Callable()
## Lab bolts in flight; each counts as a threat until it is freed (expiry, wall, hit, restart).
var _live_bolts: Array[Node] = []
var _time := 0.0
var _wave := 1
var _last_grant_time := -100.0

func set_wave(n: int) -> void:
	_wave = maxi(n, 1)
	max_attackers = tuning.attackers(_wave)

func get_wave() -> int:
	return _wave
var _holders: Array = []
var _last_release_time := -100.0
var _cooldown_until: Dictionary = {}
var _wait_since: Dictionary = {}
var _last_request: Dictionary = {}

func _physics_process(delta: float) -> void:
	_time += delta

func request_token(grunt: Object) -> bool:
	if grunt == null:
		return false
	if _holders.has(grunt):
		return true
	var id := grunt.get_instance_id()
	_last_request[id] = _time
	if not _wait_since.has(id):
		_wait_since[id] = _time
	if _holders.size() + reserved_threats + live_bolt_count() >= max_attackers:
		return false
	if _time - _last_release_time < min_gap_seconds:
		return false
	if max_attackers > 1 and _time - _last_grant_time < multi_attacker_gap_seconds:
		return false
	if _time < float(_cooldown_until.get(id, -1.0)):
		return false
	# Fair rotation: the longest-waiting recent requester goes first.
	for other_id in _last_request.keys():
		if other_id == id:
			continue
		if _time - float(_last_request[other_id]) > request_memory_seconds:
			continue
		if _time < float(_cooldown_until.get(other_id, -1.0)):
			continue
		var other_wait := float(_wait_since.get(other_id, _time))
		var my_wait := float(_wait_since[id])
		if other_wait < my_wait or (other_wait == my_wait and other_id < id):
			return false
	_holders.append(grunt)
	_last_grant_time = _time
	_wait_since.erase(id)
	return true

## False when one of `blows` (seconds from now) would land on top of a blow another turn holder has already started
## winding up for. Read live, so hitstop and chill are accounted for. Casters' bolts are seen in flight instead.
func strike_slot_free(enemy: Object, blows: Array[float]) -> bool:
	var pace := _pace(enemy)
	for other: Variant in _holders:
		if not is_instance_valid(other) or other == enemy or not (other as Object).has_method("committed_blows"):
			continue
		var other_pace := _pace(other)
		for theirs: float in other.committed_blows():
			for mine: float in blows:
				if absf(mine / pace - theirs / other_pace) < tuning.min_impact_gap_seconds:
					return false
	return true

## A chilled body's timers run slow: its blows land later than its own clock says.
func _pace(enemy: Object) -> float:
	var status: Variant = enemy.get("status") if enemy != null else null
	return (status as EnemyStatus).speed_scale() if status is EnemyStatus else 1.0

## A braced enemy answers at once: its wait after the interrupted attack is dropped.
func end_cooldown(grunt: Object) -> void:
	_cooldown_until.erase(grunt.get_instance_id())

func track_bolt(bolt: Node) -> void:
	_live_bolts.append(bolt)

func live_bolt_count() -> int:
	for i in range(_live_bolts.size() - 1, -1, -1):
		var bolt: Variant = _live_bolts[i]
		if not is_instance_valid(bolt) or (bolt as Node).is_queued_for_deletion():
			_live_bolts.remove_at(i)
	return _live_bolts.size()

func release_token(grunt: Object) -> void:
	if grunt == null:
		return
	if _holders.has(grunt):
		_holders.erase(grunt)
		_last_release_time = _time
		_cooldown_until[grunt.get_instance_id()] = _time + grunt_cooldown_seconds

func has_token(grunt: Object) -> bool:
	return _holders.has(grunt)

func attacker_count() -> int:
	return _holders.size()

func unregister(grunt: Object) -> void:
	if grunt == null:
		return
	var id := grunt.get_instance_id()
	if _holders.has(grunt):
		_holders.erase(grunt)
		_last_release_time = _time
	_cooldown_until.erase(id)
	_wait_since.erase(id)
	_last_request.erase(id)

func reset() -> void:
	_holders.clear()
	_live_bolts.clear()
	_cooldown_until.clear()
	_wait_since.clear()
	_last_request.clear()
	_last_release_time = -100.0
	_last_grant_time = -100.0
