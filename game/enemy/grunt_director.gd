class_name AshGruntDirector
extends Node

@export var max_attackers := 1
@export var min_gap_seconds := 0.4
@export var multi_attacker_gap_seconds := 0.6
@export var grunt_cooldown_seconds := 1.0
@export var request_memory_seconds := 0.25

## Campaign reserves simultaneous threats for live bolts and the hot floor.
var reserved_threats := 0
var _time := 0.0
var _wave := 1
var _last_grant_time := -100.0

func set_wave(n: int) -> void:
	_wave = maxi(n, 1)
	max_attackers = 2 if _wave >= 3 else 1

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
	if _holders.size() + reserved_threats >= max_attackers:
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
	_cooldown_until.clear()
	_wait_since.clear()
	_last_request.clear()
	_last_release_time = -100.0
	_last_grant_time = -100.0
