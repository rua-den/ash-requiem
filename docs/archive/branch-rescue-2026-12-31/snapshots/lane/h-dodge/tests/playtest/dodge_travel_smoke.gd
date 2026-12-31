extends SmokeBase
## Dodge travel in the real arena: every playable fighter covers the authored dodge distance, with and without the
## skill bonus, stops at the arena wall and slides along it, and a press on an Issen cue is still a True Issen.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/dodge_travel_smoke.gd

const STUB := preload("res://tests/playtest/support/issen_stub_enemy.gd")
const ARENA := "res://game/playtest/playtest_arena.tscn"
const BONUS_NODE := &"vigil_reach_of_resolve"
const BONUS_M := 0.3
const WALL := 11.8  # inside face of the arena's square wall
const FLOOR_Y := 0.9

var _arena: Node
var _player: Node3D
var _motor: AshPlayerMotor

func _run() -> void:
	IsolatedUserConfig.begin("dodge_travel")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	PlaytestSession.intro_seen = true
	for id: StringName in CharacterRegistry.ids():
		for bonus: bool in [false, true]:
			await _fighter(id, bonus)
	IsolatedUserConfig.end()
	_finish("DODGE_TRAVEL_SMOKE")

func _spawn(id: StringName, profile: SkillProfile) -> void:
	SkillRuntime.profile = profile
	CharacterRegistry.unlock(id)
	CharacterRegistry.select(id)
	_arena = (load(ARENA) as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(30)
	_arena.set_physics_process(false)
	_player = _arena.player
	_motor = _player.motor
	input_target = _player
	# No enemy may hit, block or pull the aim of what is measured.
	for enemy: Node in _player._valid_candidates():
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	_player.set_target_candidates([])

func _despawn() -> void:
	_arena.queue_free()
	await _frames(5)

func _place(at: Vector2, facing: Vector3) -> void:
	_player.reset_player()
	_motor.global_position = Vector3(at.x, FLOOR_Y, at.y)
	await _frames(20)
	_motor.facing = facing.normalized()

## One dodge with no stick input (it goes where the fighter faces); returns the planar displacement.
func _dodge(at: Vector2, facing: Vector3) -> Vector2:
	await _place(at, facing)
	var from := _motor.global_position
	_tap(KEY_F)
	await _frames(40)
	var moved := _motor.global_position - from
	return Vector2(moved.x, moved.z)

func _fighter(id: StringName, bonus: bool) -> void:
	var profile := SkillProfile.new()
	if bonus:
		profile.unlocked[String(BONUS_NODE)] = "b"
	await _spawn(id, profile)
	var def := CharacterRegistry.get_def(id)
	var authored := def.dodge_distance_m + (BONUS_M if bonus else 0.0)
	var tag := "%s%s" % [id, " +bonus" if bonus else ""]
	var open := await _dodge(Vector2(0, 5), Vector3.FORWARD)
	print("DODGE %s moved %.3f m, authored %.1f m" % [tag, open.length(), authored])
	_check(absf(open.length() - authored) < 0.02, "%s dodge travels %.1f m (got %.3f)" % [tag, authored, open.length()])
	_check(_player.dodge_invuln_ticks == def.dodge_invuln_ticks, "%s i-frames unchanged" % tag)

	var into := await _dodge(Vector2(10.4, 0), Vector3.RIGHT)
	_check(into.x > 0.5 and _motor.global_position.x < WALL - 0.3 and absf(into.y) < 0.02,
		"%s dodge stops at the wall (x %.3f)" % [tag, _motor.global_position.x])
	await _place(Vector2(11.3, -5), Vector3.BACK)
	var hugging := _motor.global_position.x
	var along := await _dodge(Vector2(hugging, -5), Vector3(1, 0, 1))
	_check(along.y > authored * 0.6 and _motor.global_position.x < WALL - 0.3,
		"%s dodge slides along the wall (%.3f m, x %.3f)" % [tag, along.y, _motor.global_position.x])
	var corner := await _dodge(Vector2(10.4, 10.4), Vector3(1, 0, 1))
	_check(corner.length() > 0.2 and _motor.global_position.x < WALL - 0.3 and _motor.global_position.z < WALL - 0.3,
		"%s dodge stays inside the corner (%s)" % [tag, _motor.global_position])

	# True Issen: a dodge press on the cue still answers the threat instead of dodging.
	await _place(Vector2(0, 0), Vector3.FORWARD)
	var stub: Node3D = STUB.new()
	stub.stable_id = 901
	root.add_child(stub)
	stub.global_position = Vector3(0, 0, -2.5)
	_player.set_target_candidates([stub])
	var kinds: Array[String] = []
	_player.issen_performed.connect(func(kind: String, _target: Node) -> void: kinds.append(kind))
	stub.threatening = true
	await _frames(3)
	stub.in_cue = true
	await _frames(2)
	_tap(KEY_F)
	await _frames(30)
	_check(kinds == ["true"], "%s True Issen on the cue (%s)" % [tag, kinds])
	stub.queue_free()
	await _despawn()
