class_name AshEncounterRunner
extends RefCounted
## Wave state machine for an AshEncounterDef. Pure logic: the arena feeds it time and the live enemy
## count, and spawns whatever kinds `advance` returns. Deterministic for a given sequence of inputs.

signal wave_started(index: int, title: String)
signal wave_cleared(index: int)
signal completed

enum State { INTERMISSION, ACTIVE, DONE }

var def: AshEncounterDef
var state: State = State.INTERMISSION
## Index of the wave in progress (or last started); -1 before the first wave.
var wave_index := -1
## Optional extra opponent supplied by first-run coaching when the authored wave would clear.
var practice_enemy: Callable
var _pending := 0
var _timer := 0.0
var _groups: Array[Dictionary] = []

func _init(p_def: AshEncounterDef = null) -> void:
	def = p_def
	reset()

func reset() -> void:
	wave_index = -1
	_pending = 0
	_groups.clear()
	if def == null or def.waves.is_empty():
		state = State.DONE
		return
	state = State.INTERMISSION
	_timer = def.waves[0].intro_delay

func is_done() -> bool:
	return state == State.DONE

## Returns the enemy kinds to spawn this step. `alive` = enemies currently alive.
func advance(delta: float, alive: int) -> Array[StringName]:
	var out: Array[StringName] = []
	match state:
		State.DONE:
			pass
		State.INTERMISSION:
			_timer -= delta
			if _timer <= 0.0:
				_begin_wave()
		State.ACTIVE:
			var live := alive
			var prev_spawned := true
			for i in _groups.size():
				var g: Dictionary = _groups[i]
				var gd := g["def"] as AshSpawnGroup
				if not g["released"]:
					var ready := gd.trigger == AshSpawnGroup.Trigger.WAVE_START or i == 0 \
						or (prev_spawned and live <= (gd.alive_at_most if gd.trigger == AshSpawnGroup.Trigger.REINFORCE else 0))
					if ready:
						g["released"] = true
						g["timer"] = gd.delay
				if g["released"] and int(g["spawned"]) < gd.count:
					g["timer"] = float(g["timer"]) - delta
					while int(g["spawned"]) < gd.count and float(g["timer"]) <= 0.0:
						out.append(gd.kind)
						g["spawned"] = int(g["spawned"]) + 1
						g["timer"] = float(g["timer"]) + maxf(gd.stagger, 0.0)
						live += 1
				prev_spawned = bool(g["released"]) and int(g["spawned"]) >= gd.count
			if prev_spawned and live == 0:
				var extra: StringName = practice_enemy.call(wave_index) if practice_enemy.is_valid() else &""
				if extra == &"":
					_finish_wave()
				else:
					out.append(extra)
	return out

func _begin_wave() -> void:
	wave_index = _pending
	_pending += 1
	state = State.ACTIVE
	_groups.clear()
	var wave := def.waves[wave_index]
	for gd in wave.groups:
		_groups.append({"def": gd, "released": false, "timer": 0.0, "spawned": 0})
	wave_started.emit(wave_index, wave.title)

func _finish_wave() -> void:
	wave_cleared.emit(wave_index)
	if _pending >= def.waves.size():
		state = State.DONE
		completed.emit()
	else:
		state = State.INTERMISSION
		_timer = def.waves[_pending].intro_delay
