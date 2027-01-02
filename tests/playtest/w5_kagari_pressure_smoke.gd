extends SmokeBase
## Boundary fixture reproducing the actual T8 observed P2 selected held-arrow spacing.
## Seed elapsed reposition and measured pose, then let the real boss physics choose.
## Campaign/rematch bot comparisons separately verify unwritten, naturally reached episodes.
const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const State := AshGardenKagari.State
var _room: Node3D
var _boss: AshGardenKagari
var _player: Node

func _run() -> void:
	IsolatedUserConfig.begin("w5_kagari_pressure")
	PlaytestSession.fixed_seed = 27
	_room = ROOM.instantiate() as Node3D
	_room.court = true
	root.add_child(_room)
	current_scene = _room
	_boss = _room.boss
	_player = _room.player
	await _frames(12)
	for difficulty: StringName in [&"normal", &"story", &"hard"]:
		GameSettings.set_difficulty(difficulty)
		await _probe(difficulty, &"held_arrows", 3.75, 80.0, false)
		await _probe(difficulty, &"held_arrows", 3.75, 84.0, true)
		await _probe(difficulty, &"held_arrows", 2.10, 84.0, false)
		await _probe(difficulty, &"held_arrows", 9.50, 84.0, false)
		await _probe(difficulty, &"low_arc", 4.20, 84.0, false)
		await _probe(difficulty, &"still_zone", 3.75, 84.0, false)
		# Out of the early range, original 120-tick cap still reaches a real windup.
		await _probe(difficulty, &"held_arrows", 2.10, 120.0, true)
	_boss.auto_attack = false
	_boss.cancel_attack()
	IsolatedUserConfig.end()
	_finish("W5_KAGARI_PRESSURE")

func _probe(difficulty: StringName, plan: StringName, distance: float, walked: float, should_start: bool) -> void:
	_boss.auto_attack = false
	_boss.reset_fight()
	_boss.phase = 3 if plan == &"still_zone" else 2
	var before: Vector3 = _room.center + Vector3(-5.0, 0.0, 0.0)
	_boss.global_position = before
	_boss.rotation.y = AshGardenShape.yaw_of(Vector3.RIGHT)
	_player.reset_player()
	_room.place_player(before + Vector3.RIGHT * distance, Vector3.LEFT)
	await _frames(4)
	_room.place_player(before + Vector3.RIGHT * distance, Vector3.LEFT)
	# Set only the elapsed state of the observed IDLE decision, never the attack outcome.
	_boss._planned = plan
	_boss._walked = walked
	_boss._rest = 30.0
	_boss._rest_roll = 0.0
	_boss.auto_attack = true
	await _frames(2)
	_boss.auto_attack = false
	var label := "%s plan=%s d=%.2f walked=%.0f state=%s step=%.3f" % [difficulty, plan, distance, walked, _boss.get_state_label(), _boss.global_position.distance_to(before)]
	if should_start:
		_check(_boss.state == State.WINDUP and _boss.attack == plan, "starts same chosen attack " + label)
	else:
		_check(_boss.state == State.IDLE and _boss._planned == plan and _boss.global_position.distance_to(before) > 0.001, "keeps original positioning " + label)
	print("W5_PRESSURE_BOUNDARY ", label)
	_boss.cancel_attack()
