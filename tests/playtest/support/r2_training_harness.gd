extends "res://tests/playtest/support/issen_arena_harness.gd"
## Explicit R2 prototype entry, never the legacy harness's post-spawn loadout setter.

const R2_SESSION_PATH := "res://game/playtest/r2_training_session.gd"
var _prototype_geometry := false
var _initial_prototype_roster := 0

func _open_prototype(ids: Array[StringName], choices: Dictionary, seed_value: int, geometry: bool) -> void:
	GameSettings.set_difficulty(&"normal")
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = seed_value
	VowRun.set_picked([])
	seed(seed_value)
	Engine.time_scale = 1.0
	_prototype_geometry = geometry
	var session := load(R2_SESSION_PATH) as GDScript
	var began: bool = session.begin(ids, choices)
	_check(began, "explicit prototype begin")
	if not began:
		return
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_player = _arena.get("player") as Node3D
	input_target = _player
	_check(session.active_for(_arena) and session.active_for_player(_player), "native arena claims explicit prototype")
	_check(_player.weapon_loadout.ids() == ids and _player.active_weapon().id == ids[0], "arena uses RAM loadout, not saved selection")
	var selected := StringName(choices.get(ids[0], &""))
	var actual: Array[StringName] = [_player.skills.skill(0).id, _player.skills.skill(1).id]
	var original := AshSkillSet.for_weapon(_player.active_weapon())
	if selected == &"":
		_check(actual == [original.a.id, original.b.id], "original two skill IDs are selected")
	else:
		_check(actual.has(selected) and session.chosen_for(_player, ids[0]) == selected, "chosen alternate resolves in the actual player")
	_check(_player.skills.hud_state().size() == 2, "two actual skills only")
	_initial_prototype_roster = _arena.grunts.size()
	# Native practice range can refill. Turn its scheduler off for deterministic
	# measurements and recycle the actual initial bodies, not just array entries.
	_arena.set_physics_process(false)
	for foe: Node in _arena.grunts.duplicate():
		_arena.despawn_enemy(foe)
	await _frames(12)
	print("R2_PROTOTYPE geometry=", geometry, " seed=", seed_value, " ids=", ids)

## Native actor with stock collision, receiver and floor; only geometry cases freeze its brain.
func _spawn_prototype_enemy(kind: StringName, offset: Vector3) -> Node3D:
	# The motor origin is the player's capsule centre (0.9 m above the floor).
	# Native enemy roots are at their feet; frozen actors cannot fall those 0.9 m.
	var origin: Vector3 = _player.motor.global_position
	var at := Vector3(origin.x + offset.x, offset.y, origin.z + offset.z)
	var foe := _arena.spawn_enemy(kind, at) as Node3D
	foe.set_physics_process(not _prototype_geometry)
	return foe
