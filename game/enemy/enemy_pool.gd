class_name AshEnemyPool
extends RefCounted
## Pre-built, recycled enemies. Building a grunt (~50 nodes: 22 per-instance body materials, bar, status
## fx, telegraph, labels, locomotion) costs 20-40 ms; the arena builds a few at load time, parks them
## (hidden, process disabled, hurtbox off) and hands them out on spawn. A finished enemy returns here
## after its death dissolve instead of being freed, so a wave spawn does no construction at all.

var _parent: Node
var _free: Dictionary = {} # PackedScene -> Array of parked enemies
var _all: Array = []

func _init(parent: Node) -> void:
	_parent = parent

## Builds `count` parked enemies of `scene` (call during load, not mid-fight).
func prewarm(scene: PackedScene, count: int) -> void:
	for i in count:
		var enemy := _build(scene)
		if enemy != null:
			_park(scene, enemy)

## Returns a reset enemy ready for setup(); builds one on demand if the pool ran dry.
func acquire(scene: PackedScene) -> Node:
	var list: Array = _free.get(scene, [])
	while not list.is_empty():
		var enemy: Variant = list.pop_back()
		if is_instance_valid(enemy):
			_clear_run_flags(enemy)
			(enemy as Node).call("reset_for_reuse")
			return enemy
	var built := _build(scene)
	if built != null and built.has_method("reset_for_reuse"):
		built.call("reset_for_reuse")
	return built

func is_pooled(enemy: Node) -> bool:
	return _all.has(enemy)

func free_count(scene: PackedScene) -> int:
	return (_free.get(scene, []) as Array).size()

## Soul-director flags set by the player (chain pull, Issen kill) must not carry into the next life.
func _clear_run_flags(enemy: Node) -> void:
	enemy.remove_meta(&"chain_pulled")
	enemy.remove_meta(&"issen_kill")

func _build(scene: PackedScene) -> Node:
	var enemy := scene.instantiate()
	if not enemy.has_method("reset_for_reuse") or not enemy.has_method("park"):
		_parent.add_child(enemy)
		return enemy
	enemy.set("recycler", func(e: Node) -> void: _park(scene, e))
	enemy.call("park")
	enemy.visible = false
	_parent.add_child(enemy) # _ready (the expensive part) runs here, once
	enemy.call("park")
	_all.append(enemy)
	return enemy

func _park(scene: PackedScene, enemy: Node) -> void:
	enemy.call("park")
	var list: Array = _free.get(scene, [])
	if not list.has(enemy):
		list.append(enemy)
	_free[scene] = list
