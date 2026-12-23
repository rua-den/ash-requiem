extends SmokeBase

## Real travelled dodge distance of every fighter sheet, with and without the dodge-distance skill, on the real
## player scene and input path. A wall still stops a dodge and the motor still rejects invalid requests.
##   godot --headless --path . --script res://tests/playtest/dodge_distance_smoke.gd

const PLAYER := preload("res://game/player/player_combat.tscn")
const DATA_DIR := "res://game/characters/data"
## Vigil "Reach of Resolve", fork B: dodge distance +0.3 m.
const SKILL_ID := "vigil_reach_of_resolve"
const SKILL_FORK := "b"
const SKILL_BONUS_M := 0.3
const FACINGS_DEG: Array[float] = [0.0, 37.0, 90.0, 135.0, 251.0]
const TOLERANCE_M := 0.02
const CAPSULE_RADIUS := 0.35
const WALL_FACE_M := 1.0
const DT := 1.0 / 60.0

var _player: Node3D
var _motor: AshPlayerMotor

func _run() -> void:
	IsolatedUserConfig.begin("dodge_distance")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	_add_box(Vector3(40.0, 0.2, 40.0), Vector3(0.0, -0.1, 0.0))
	var sheets := _sheets()
	_check(sheets.size() >= 4, "found the fighter sheets (%d)" % sheets.size())
	for def in sheets:
		for skilled in [false, true]:
			await _open_distance(def, skilled)
			await _held_stick_distance(def, skilled)
			await _wall_stop(def, skilled)
	await _motor_rules()
	SkillRuntime.profile = null
	IsolatedUserConfig.end()
	_finish("DODGE_DISTANCE_SMOKE")

func _sheets() -> Array[CharacterDef]:
	var out: Array[CharacterDef] = []
	for file in ResourceLoader.list_directory(DATA_DIR):
		if file.ends_with(".tres"):
			out.append(load(DATA_DIR.path_join(file)) as CharacterDef)
	return out

func _add_box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	root.add_child(body)
	return body

func _spawn(def: CharacterDef, skilled: bool) -> void:
	var profile := SkillProfile.new()
	if skilled:
		profile.unlocked[SKILL_ID] = SKILL_FORK
	SkillRuntime.profile = profile
	_player = PLAYER.instantiate() as Node3D
	root.add_child(_player)
	input_target = _player
	_motor = _player.get_node("Motor") as AshPlayerMotor
	_player.apply_character_stats(def)

func _despawn() -> void:
	_player.queue_free()
	await process_frame

func _settle(facing: Vector3) -> void:
	_player.reset_player()
	_motor.facing = facing
	await _frames(12)

func _dodge_key() -> int:
	for event in InputMap.action_get_events(&"dodge"):
		if event is InputEventKey:
			return (event as InputEventKey).physical_keycode
	return KEY_F

## Presses dodge and returns the planar distance the body covered while the player was in the dodge state.
func _dodge() -> float:
	var from := _motor.global_position
	var seen := false
	_tap(_dodge_key())
	for i in 60:
		var before := _motor.global_position
		await physics_frame
		if _player.is_dodging() and not seen:
			seen = true
			from = before
		elif seen and not _player.is_dodging():
			break
	var moved := _motor.global_position - from
	return Vector2(moved.x, moved.z).length() if seen else -1.0

func _tag(def: CharacterDef, skilled: bool) -> String:
	return "%s %s" % [def.id, "skill" if skilled else "base"]

func _designed(def: CharacterDef, skilled: bool) -> float:
	return def.dodge_distance_m + (SKILL_BONUS_M if skilled else 0.0)

## No stick: the dodge follows the facing. Several headings, so float rounding at a speed limit shows up.
func _open_distance(def: CharacterDef, skilled: bool) -> void:
	_spawn(def, skilled)
	var designed := _designed(def, skilled)
	var lowest := INF
	var highest := -INF
	for degrees in FACINGS_DEG:
		await _settle(Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(degrees)))
		var travelled := await _dodge()
		lowest = minf(lowest, travelled)
		highest = maxf(highest, travelled)
		_check(absf(travelled - designed) <= TOLERANCE_M, "%s heading %d travels %.3f m, designed %.2f m" % [_tag(def, skilled), int(degrees), travelled, designed])
	print("DODGE %-14s designed=%.2f travelled=%.3f..%.3f" % [_tag(def, skilled), designed, lowest, highest])
	await _despawn()

## Stick held: walking must not stand in for the dodge.
func _held_stick_distance(def: CharacterDef, skilled: bool) -> void:
	_spawn(def, skilled)
	await _settle(Vector3.FORWARD)
	_key(KEY_W, true)
	await _frames(20)
	var travelled := await _dodge()
	_key(KEY_W, false)
	var designed := _designed(def, skilled)
	_check(absf(travelled - designed) <= TOLERANCE_M, "%s stick held travels %.3f m, designed %.2f m" % [_tag(def, skilled), travelled, designed])
	print("DODGE %-14s stick held travelled=%.3f" % [_tag(def, skilled), travelled])
	await _despawn()

## A thin wall well inside the dodge distance: the body ends against it, never past it.
func _wall_stop(def: CharacterDef, skilled: bool) -> void:
	_spawn(def, skilled)
	await _settle(Vector3.RIGHT)
	var wall := _add_box(Vector3(0.1, 3.0, 6.0), Vector3(WALL_FACE_M + 0.05, 1.5, 0.0))
	await _frames(2)
	await _dodge()
	var x := _motor.global_position.x
	var stop := WALL_FACE_M - CAPSULE_RADIUS
	_check(x <= stop + TOLERANCE_M and x >= stop - 0.05, "%s dodge into a wall stops at it: x=%.3f, expected %.3f" % [_tag(def, skilled), x, stop])
	wall.queue_free()
	await _despawn()

## The motor on its own: what it accepts from a dodge and what it still refuses.
func _motor_rules() -> void:
	_spawn(load(DATA_DIR.path_join("kagari.tres")) as CharacterDef, false)
	await _settle(Vector3.FORWARD)
	_player.set_physics_process(false)
	var diagonal := Vector3(1.0, 0.0, 1.0).normalized()
	_check(_accepts({"velocity": diagonal * 12.0, "dodge": true}), "dodge request at the 3.6 m skill cap (12 m/s) accepted")
	_check(not _accepts({"velocity": diagonal * 12.1, "dodge": true}), "dodge request above 12 m/s rejected")
	_check(_accepts({"velocity": Vector3(8.0, 0.0, 0.0)}), "plain request at 8 m/s accepted")
	_check(not _accepts({"velocity": Vector3(8.1, 0.0, 0.0)}), "plain request above 8 m/s still rejected")
	_check(not _accepts({"velocity": Vector3(10.0, 0.0, 0.0), "dodge": false}), "request not marked as a dodge keeps the 8 m/s limit")
	_check(not _accepts({"velocity": Vector3(2.0, 1.0, 0.0), "dodge": true}), "dodge request with vertical speed rejected")
	_check(not _accepts({"velocity": Vector3(NAN, 0.0, 0.0), "dodge": true}), "NaN dodge request rejected")
	_check(not _accepts({"velocity": Vector3(INF, 0.0, 0.0), "dodge": true}), "infinite dodge request rejected")
	_check(not _accepts({"dodge": true}), "dodge request without a velocity rejected")
	# Exactly at the cap, all the way round: rounding must not refuse a legal dodge.
	await _settle(Vector3.FORWARD)
	var refused := 0
	for degrees in range(0, 360, 3):
		if not _accepts({"velocity": Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(degrees)) * 12.0, "dodge": true}):
			refused += 1
		await physics_frame
	_check(refused == 0, "12 m/s dodge accepted on every heading (%d refused)" % refused)
	# Fastest legal request against a thinner wall: no tunnelling.
	await _settle(Vector3.RIGHT)
	var wall := _add_box(Vector3(0.02, 3.0, 6.0), Vector3(WALL_FACE_M + 0.01, 1.5, 0.0))
	await _frames(2)
	for i in 18:
		_accepts({"velocity": Vector3(12.0, 0.0, 0.0), "dodge": true})
		await physics_frame
	_check(_motor.global_position.x <= WALL_FACE_M - CAPSULE_RADIUS + TOLERANCE_M, "12 m/s into a 2 cm wall does not pass it: x=%.3f" % _motor.global_position.x)
	wall.queue_free()
	_motor.global_position = Vector3(0.0, 4.0, 0.0)
	_motor.velocity = Vector3.ZERO
	_accepts({})
	_check(not _accepts({"velocity": Vector3(4.0, 0.0, 0.0), "dodge": true}), "airborne dodge request rejected")
	await _despawn()

func _accepts(request: Dictionary) -> bool:
	var result := _motor.step_motor(DT, _motor.last_step_tick + 1, Vector2.ZERO, Vector3.RIGHT, Vector3.BACK, request)
	return bool(result["motion_request_accepted"])
