extends SmokeBase
## The strung dead with the real Kane: light hits and burns never end a puppet, every cutting kind does, a fallen one
## rises on time (sooner under a holder), a dead holder lays its group down with no soul, loose strings cut at any
## health, a fallen body lands on a raised floor, the pool hands back a clean one, and one seed gives one event log.

const ROOM := preload("res://game/campaign/morthis/foes/test_room.tscn")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Rules := preload("res://game/campaign/morthis/foes/puppet_rules.gd")
const TUNING: AshPuppetTuning = preload("res://game/campaign/morthis/foes/puppet_tuning.tres")
const ACTION_DIRS := ["res://game/combat/moveset", "res://game/combat/moveset/aerial", "res://game/combat/moveset/bow",
	"res://game/combat/light_chain", "res://game/weapons/katana/actions", "res://game/weapons/twin_blades/actions",
	"res://game/weapons/gauntlets/actions", "res://game/weapons/chain_whip/actions"]

var _room: Node3D
var _player: Node3D

func _run() -> void:
	_room = ROOM.instantiate() as Node3D
	_room.demo = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	await _frames(5)
	_styles()
	await _every_kind()
	await _fall_and_rise()
	await _holder()
	await _loose()
	await _airborne()
	await _issen()
	await _soft_aim()
	await _reuse()
	await _light_only()
	await _same_seed()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("MORTHIS_FOES")

## Every authored hit of every weapon, sorted by the rule. A new action has to be placed here on purpose.
func _styles() -> void:
	var cutting: Array[String] = []
	var blunt: Array[String] = []
	for folder: String in ACTION_DIRS:
		for file: String in DirAccess.get_files_at(folder):
			var action := load(folder.path_join(file.trim_suffix(".remap"))) as CombatAction if file.ends_with(".tres") else null
			if action == null or float(action.payload.get(&"damage", 0.0)) <= 0.0:
				continue
			var style := String(action.payload.get(&"style_event", ""))
			var into := cutting if Rules.is_cutting(action.payload) else blunt
			if not into.has(style):
				into.append(style)
			_check(Rules.is_cutting(action.payload) == (action.tags.has(&"launcher") or action.tags.has(&"slam")
				or action.tags.has(&"air_finisher") or style.contains("heavy")), "%s is sorted by what it is" % action.action_id)
			if action.tags.has(&"light") or action.tags.has(&"dash"):
				_check(not Rules.is_cutting(action.payload), "%s (light or dash) never cuts" % action.action_id)
			if action.tags.has(&"heavy"):
				_check(Rules.is_cutting(action.payload), "%s (heavy) cuts" % action.action_id)
	for style: String in ["heavy_neutral_hit", "heavy_finish_hit", "launcher_hit", "air_finisher_hit", "slam_hit"]:
		_check(cutting.has(style), "%s cuts" % style)
	for style: String in ["light_opener_hit", "light_follow_hit", "light_finish_hit", "air_light_1_hit", "dash_attack_hit", "bow_light_hit"]:
		_check(blunt.has(style), "%s does not cut" % style)

func _hit(body: Node, style: String, damage: float) -> bool:
	var taken := not (body.receiver.apply_damage({"damage": damage, "style_event": style}) as Dictionary).is_empty()
	await _frames(2)
	return taken

func _fresh(kind := "puppet", at := Vector3(0, 0, -5)) -> Node3D:
	_room.clear()
	await _frames(2)
	_room.place_player(Vector3(0, 0, 8))
	var body: Node3D = _room.spawn(kind, at)
	if kind != "holder":
		body.practice_dummy = true
	await _frames(2)
	return body

func _every_kind() -> void:
	for kind: String in ["puppet", "pike"]:
		for style: String in ["light_opener_hit", "light_finish_hit", "dash_attack_hit", "burn_tick", "shatter", "bow_light_hit", "air_light_3_hit"]:
			var body := await _fresh(kind)
			await _hit(body, style, 999.0)
			_check(not body.is_dead() and body.is_slack() and body.receiver.health == 1.0, "%s: a lethal %s only fells it" % [kind, style])
			_check(not (body.get_threat().threatening), "%s: a fallen body threatens nothing" % kind)
		for style: String in ["heavy_neutral_hit", "heavy_finish_hit", "launcher_hit", "air_finisher_hit", "slam_hit", "bow_heavy_3_hit",
				"twin_blades_heavy_orbit_hit", "gauntlets_heavy_counter_hit", "chain_whip_heavy_spin_hit", "issen_true", "issen_deflect"]:
			var body := await _fresh(kind)
			await _hit(body, style, 999.0)
			_check(body.is_dead() and not body.has_meta(AshBurster.SELF_BURST), "%s: a lethal %s ends it, soul and all" % [kind, style])
		var body := await _fresh(kind)
		await _hit(body, "heavy_neutral_hit", 20.0)
		_check(not body.is_dead() and not body.is_slack() and body.receiver.health == 40.0, "a heavy that does not kill is an ordinary blow")
		await _hit(body, "light_opener_hit", 999.0)
		_check(not await _hit(body, "light_opener_hit", 50.0) and body.is_slack(), "a fallen body ignores light hits")
		_check(not await _hit(body, "burn_tick", 50.0) and body.is_slack(), "and burns")
		body.stagger(2.0)
		_check(body.is_slack() and body.get_state_label() == "slack", "holding it still changes nothing")
		_check(body.grapple_response(_player, {}) == &"none", "a fallen body is not pulled")
		await _hit(body, "slam_hit", 1.0)
		_check(body.is_dead(), "any cutting hit ends a fallen body, however weak")
		_room.clear()
		await _frames(2)
		var living: Node3D = _room.spawn(kind, Vector3(0, 0, -5))
		var answer: Dictionary = living.receive_issen("true", {"damage": 1.0})
		_check(answer.killed and living.is_dead(), "%s: an Issen cuts at once" % kind)

func _fall_and_rise() -> void:
	var body := await _fresh()
	await _hit(body, "light_finish_hit", 999.0)
	var left: float = body.slack_ticks_left()
	_check(left > TUNING.slack_ticks - 6.0 and left <= TUNING.slack_ticks, "a fall lasts 150 ticks (%.0f left)" % left)
	var waited := 0
	while body.is_slack() and waited < 400:
		await physics_frame
		waited += 1
	_check(absi(waited - int(left)) <= 2 and not body.is_dead(), "and no longer (%d)" % waited)
	_check(is_equal_approx(body.receiver.health, body.receiver.max_health * TUNING.rise_health) and body.enabled, "it stands with 60%")
	await _frames(60)
	_check(body.get_state_label() in ["circle", "approach", "close"], "on its feet again (%s)" % body.get_state_label())

func _holder() -> void:
	var held := await _fresh("holder", Vector3(0, 0, -8))
	var a: Node3D = _room.spawn("puppet", Vector3(-2, 0, -5))
	var b: Node3D = _room.spawn("pike", Vector3(2, 0, -5))
	for body: Node3D in [a, b]:
		body.practice_dummy = true
		body.set_holder(held)
	await _hit(a, "light_finish_hit", 999.0)
	_check(a.slack_ticks_left() <= TUNING.holder_slack_ticks and a.slack_ticks_left() > TUNING.holder_slack_ticks - 6.0, "90 ticks under a holder")
	await _frames(95)
	_check(not a.is_slack(), "it is pulled up")
	await _hit(a, "light_finish_hit", 999.0)
	await _hit(held, "light_opener_hit", 999.0)
	_check(held.is_dead(), "a light hit ends the holder")
	for body: Node3D in [a, b]:
		_check(body.is_dead() and body.has_meta(AshBurster.SELF_BURST), "its puppet lies down for good, soulless")
	_check(_room.enemies.is_empty(), "and leaves the field")

func _loose() -> void:
	var body := await _fresh()
	body.still_query = func(at: Vector3) -> bool: return at.z < 0.0
	await _hit(body, "light_opener_hit", 5.0)
	_check(not body.is_dead(), "loose strings: a light hit is still a light hit")
	await _hit(body, "heavy_neutral_hit", 1.0)
	_check(body.is_dead(), "loose strings: a cutting hit ends it at any health")
	body = await _fresh()
	body.still_query = func(at: Vector3) -> bool: return at.z > 0.0
	await _hit(body, "heavy_neutral_hit", 1.0)
	_check(not body.is_dead(), "outside the zone it is not")

## A body felled in the air over a raised floor comes down on it.
func _airborne() -> void:
	var step := StaticBody3D.new()
	step.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 1, 8)
	shape.shape = box
	step.add_child(shape)
	step.position = Vector3(0, 1.5, -6)
	_room.add_child(step)
	var body := await _fresh("puppet", Vector3(0, 2, -6))
	body.set_meta(&"veyr_ground", 2.0)
	await _frames(3)
	body.receiver.apply_damage({"damage": 5.0, "style_event": "launcher_hit", "launch_velocity_mps": Vector3(0, 9, 0)})
	await _frames(12)
	_check(body.is_airborne() and body.global_position.y > 2.8, "launched above the step (%.2f)" % body.global_position.y)
	body.receiver.apply_damage({"damage": 999.0, "style_event": "air_light_1_hit"})
	await _frames(90)
	_check(body.is_slack() and not body.is_airborne() and absf(body.global_position.y - 2.0) < 0.05, "it lies on the step (%.2f)" % body.global_position.y)
	body.rise_now()
	await _frames(60)
	body.receiver.apply_damage({"damage": 5.0, "style_event": "launcher_hit", "launch_velocity_mps": Vector3(0, 9, 0)})
	await _frames(12)
	body.receiver.apply_damage({"damage": 999.0, "style_event": "air_finisher_hit", "launch_velocity_mps": Vector3(0, -16, 0)})
	await _frames(3)
	_check(body.is_dead(), "cut in the air")
	await _frames(80)
	_room.remove_child(step)
	step.queue_free()

## The real True Issen on a strung body's swing.
func _issen() -> void:
	_room.clear()
	await _frames(2)
	_room.place_player(Vector3(0, 0, 2))
	var body: Node3D = _room.spawn("puppet", Vector3(0, 0, 0))
	var waited := 0
	while not (body.get_threat().in_cue) and waited < 400:
		_player.motor.facing = Vector3.FORWARD
		await physics_frame
		waited += 1
	_tap(KEY_F) # True Issen is the dodge button inside the cue
	await _frames(40)
	_check(body.is_dead() and not body.has_meta(AshBurster.SELF_BURST), "a True Issen cuts the string (%d)" % waited)

func _soft_aim() -> void:
	var down := await _fresh("puppet", Vector3(0, 0, 6.5))
	await _hit(down, "light_finish_hit", 999.0)
	await _frames(4)
	_check(down.enabled, "alone, a fallen body can be aimed at")
	var up: Node3D = _room.spawn("puppet", Vector3(1.5, 0, 6.5))
	up.practice_dummy = true
	await _frames(4)
	_check(not down.enabled and up.enabled, "a standing foe takes the aim from a fallen one")
	await _hit(up, "heavy_neutral_hit", 999.0)
	await _frames(4)
	_check(down.enabled, "and gives it back")

func _reuse() -> void:
	var held := await _fresh("holder", Vector3(0, 0, -8))
	for kind: String in ["puppet", "pike"]:
		var body: Node3D = _room.spawn(kind, Vector3(2, 0, -5))
		body.set_holder(held)
		body.still_query = func(_at: Vector3) -> bool: return true
		body.uncuttable = true
		body.set_meta(&"morthis_summon", true)
		await _hit(body, "heavy_neutral_hit", 999.0)
		_check(body.is_slack() and not body.is_dead(), "%s: the fixed string survives a cut" % kind)
		body.let_go()
		await _frames(90)
		var again: Node3D = _room.spawn(kind, Vector3(2, 0, -5))
		_check(again == body, "%s: the pool hands the same body back" % kind)
		_check(not again.is_slack() and not again.is_dead() and again.enabled and not again.uncuttable and not again.is_flung(), "clean state")
		_check(not again.still_query.is_valid() and not again.thread_anchor.is_valid() and not again.has_meta(&"morthis_summon")
			and not again.has_meta(AshBurster.SELF_BURST), "clean links and metas")
		_check(again.receiver.health == 60.0 and not held.died.is_connected(again._strings._on_holder_died), "full health, no holder")
		_check(again.get_node("Thread")._mesh.get_surface_count() == 0 or again.get_node("Thread")._snap < 0.0, "no old string drawn")

## Sixty simulated seconds of light hits.
func _light_only() -> void:
	_room.clear()
	await _frames(2)
	_room.place_player(Vector3(0, 0, 4))
	_room.spawn("puppet", Vector3(-2, 0, 0))
	_room.spawn("puppet", Vector3(2, 0, -1))
	var bot := Bot.new(_room, _key)
	bot.pattern = ["J", "J", "J"]
	bot.no_issen = true
	for i in 3600:
		bot.step()
		await physics_frame
	bot.release()
	_player.damaged.disconnect(bot._on_damaged)
	var falls := 0
	var deaths := 0
	for line: String in _room.log:
		falls += int(line.contains("went_slack"))
		deaths += int(line.contains(" died "))
	_check(deaths == 0 and _room.enemies.size() == 2 and falls >= 4, "60 s of light hits ends nothing (%d falls, %d deaths)" % [falls, deaths])

## A new room, so the pool hands out its bodies in the same order.
func _new_room() -> void:
	_room.queue_free()
	await _frames(2)
	_room = ROOM.instantiate() as Node3D
	_room.demo = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	await _frames(5)

func _fight() -> PackedStringArray:
	await _new_room()
	await _frames(2)
	_room.place_player(Vector3(0, 0, 6))
	_player.motor.facing = Vector3.FORWARD
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var held: Node3D = _room.spawn("holder", Vector3(rng.randf_range(-5, 5), 0, -7))
	for i in 2:
		_room.spawn("puppet", Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-4, 1))).set_holder(held)
	var bot := Bot.new(_room, _key)
	for i in 900:
		if _room.enemies.is_empty():
			break
		bot.step()
		await physics_frame
	bot.release()
	_player.damaged.disconnect(bot._on_damaged)
	await _frames(90)
	var out := PackedStringArray()
	for line: String in _room.log:
		out.append(line)
	return out

func _same_seed() -> void:
	var first := await _fight()
	var second := await _fight()
	_check(first.size() > 5 and first == second, "one seed, one log (%d and %d lines)" % [first.size(), second.size()])
	if first != second:
		for i in maxi(first.size(), second.size()):
			print(first[i] if i < first.size() else "-", " | ", second[i] if i < second.size() else "-")
