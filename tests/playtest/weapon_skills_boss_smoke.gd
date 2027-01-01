extends "res://tests/playtest/support/issen_arena_harness.gd"
## Every weapon Active Skill against every boss rule, by real key press, plain and fully upgraded ("+" versions,
## top weapon level, the strongest fighter with every damage node). Shields, plates, shells, strings, gates, wards,
## projections and surrenders must answer a skill as they answer a swing: no phase skipped or stalled, no kill or
## soul miscredited. Boss brains are frozen (except the riposte check and Morthis) so each state holds.
## NUM rows are health taken by one cast. No cast, fully upgraded or not, may take a whole boss phase from full, and one
## Scatter volley puts at most two arrows into a boss.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/weapon_skills_boss_smoke.gd

const SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")
const VARKHAN := preload("res://game/campaign/maps/map_two_boss.tscn")
const VEYR_BOSS := preload("res://game/campaign/veyr/logic/boss.tscn")
const BRAGOR := preload("res://game/campaign/bragor/boss/bragor.tscn")
const NERISSA := preload("res://game/campaign/nerissa/boss/nerissa.tscn")
const GHAROTH := preload("res://game/campaign/gharoth/boss/gharoth.tscn")
const AZRAKAR := preload("res://game/campaign/azrakar/boss/azrakar.tscn")
const MALACHAR := preload("res://game/campaign/throne/boss/malachar.tscn")
const CrownReceiver := preload("res://game/campaign/throne/boss/crown_receiver.gd")
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
const Watch := preload("res://game/campaign/nocthar/boss/watch.gd")
const MORTHIS_ROOM := preload("res://game/campaign/morthis/boss/test_room.tscn")
const GroveRun := preload("res://game/campaign/gharoth/logic/run.gd")
const GroveRoute := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Grove := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const GroveFloor := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const RULES := preload("res://game/progression/arsenal/arsenal_rules.tres")

const KEYS: Array[Key] = [KEY_SEMICOLON, KEY_P]
const SKILLS: Array[Dictionary] = [
	{"weapon": &"katana", "slot": 0, "name": "riposte"},
	{"weapon": &"katana", "slot": 1, "name": "single_point"},
	{"weapon": &"gauntlets", "slot": 0, "name": "armor_break"},
	{"weapon": &"gauntlets", "slot": 1, "name": "quake"},
	{"weapon": &"twin_blades", "slot": 0, "name": "twin_pass"},
	{"weapon": &"twin_blades", "slot": 1, "name": "ash_frost_ring"},
	{"weapon": &"chain_whip", "slot": 0, "name": "hook_pull"},
	{"weapon": &"chain_whip", "slot": 1, "name": "cyclone"},
	{"weapon": &"bow", "slot": 0, "name": "scatter"},
	{"weapon": &"bow", "slot": 1, "name": "piercing"},
]

var _row: Dictionary = {}
var _max := false
var _fighter_max := 1.0
var _home := Vector3.ZERO
var _casts := 0
var _signals := 0
var _souls := 0
## "<variant> <skill>" -> ["boss=damage", ...]
var _numbers: Dictionary = {}


func _run() -> void:
	IsolatedUserConfig.begin("weapon_skills_boss")
	_fighter_max = _strongest_damage_mult()
	print("NUM fully upgraded: fighter x%.3f, weapon level x%.2f, plus x1.25" % [_fighter_max, _weapon_mult()])
	await _open_arena(&"katana", 7)
	for enemy: Node in (_arena.get("grunts") as Array).duplicate():
		_arena.call("despawn_enemy", enemy)
	await _frames(4)
	_home = Vector3(0, _player.motor.global_position.y, 0)
	_power_up(_player)
	(_arena.get("souls") as AshSoulDirector).soul_dropped.connect(func(_a: int, _b: int, _c: int, _d: int) -> void: _souls += 1)
	for upgraded: bool in [false, true]:
		_max = upgraded
		for row in SKILLS:
			_equip(row)
			await _frames(6)
			await _veyr_shield()
			await _varkhan_and_veyr()
			var paid := [int(_arena.get("kills")), _souls]
			await _bragor()
			await _nerissa()
			await _gharoth()
			await _nocthar()
			await _azrakar()
			await _malachar()
			await _kagari()
			_check(paid == [int(_arena.get("kills")), _souls], "%s: yields pay no kill and no soul (%s -> %s)" % [_tag(), paid, [int(_arena.get("kills")), _souls]])
	await _riposte_live()
	await _close_arena()
	for upgraded: bool in [false, true]:
		_max = upgraded
		for row in SKILLS:
			await _morthis(row)
	_max = true
	for row in SKILLS:
		await _grove_knots(row)
	for key: String in _numbers:
		print("NUM %-22s %s" % [key, " ".join(_numbers[key])])
	print("NUM casts=%d" % _casts)
	IsolatedUserConfig.end()
	_finish("WEAPON_SKILLS_BOSS_SMOKE")


# ---------------------------------------------------------------- build

## The most damage a fighter can bring: every fighter with every node of the skill tree owned.
func _strongest_damage_mult() -> float:
	var full := SkillProfile.new()
	for node in SkillTree.shared().nodes:
		full.unlocked[String(node.id)] = "a" if node.has_fork() else ""
	var owned := SkillRuntime.enabled_only(full)
	var best := 1.0
	for def in CharacterRegistry.all():
		var applied := SkillApplier.apply(owned, [], {&"character": def})
		best = maxf(best, (applied[&"character"] as CharacterDef).damage_mult)
	return best


func _weapon_mult() -> float:
	return RULES.upgrade_damage_mults[RULES.upgrade_damage_mults.size() - 1]


func _power_up(player: Node3D) -> void:
	player.skills.power_source = func(_id: StringName) -> Dictionary:
		var cooldown := RULES.technique_cooldown_mult * RULES.upgrade_cooldown_mults[RULES.upgrade_cooldown_mults.size() - 1]
		return {"skill_b": true, "a_plus": _max, "b_plus": _max, "cooldown_mult": cooldown if _max else 1.0,
			"damage_mult": _weapon_mult() if _max else 1.0}


func _equip(row: Dictionary) -> void:
	_row = row
	var ids: Array[StringName] = [row["weapon"]]
	_player.damage_mult = _fighter_max if _max else 1.0
	_check(bool(_player.call("set_loadout", WeaponRegistry.build_loadout(ids))), "equips %s" % row["weapon"])


func _tag() -> String:
	return "%s %s" % ["max" if _max else "base", _row["name"]]


func _is_riposte() -> bool:
	return _row["name"] == "riposte"


# ---------------------------------------------------------------- casting

func _action_id() -> StringName:
	var runner: ActionRunner = _player.action_runner
	return runner.current_action.action_id if runner.current_action != null else &""


func _arrows_flying() -> bool:
	return _player.get_parent().get_children().any(func(node: Node) -> bool: return node is BowArrow and (node as BowArrow).is_physics_processing())


func _stage(at: Vector3) -> void:
	_player.reset_player()
	_player.motor.global_position = at
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_player.motor.reset_physics_interpolation()
	await _frames(4)


## One cast of the row's skill from `at`. `tick` runs before every frame (holds a timed state, drains a frozen
## target). The riposte is fed a blockable strike from `strike_from` so that its answer swings.
func _cast(tick := Callable(), strike_from := Vector3(0, 1, -2), at := Vector3.INF) -> void:
	await _stage(_home if at == Vector3.INF else at)
	var slot: int = _row["slot"]
	var before: int = _player.skills.cooldown_left_ticks(slot)
	_key(KEYS[slot], true)
	_key(KEYS[slot], false)
	var struck := false
	var started := false
	for i in 150:
		if tick.is_valid():
			tick.call()
		if _is_riposte() and not struck and i >= 3 and _player.skills.parrying():
			struck = true
			var outcome: String = _player.receive_enemy_attack({"damage": 20.0, "attacker_position": strike_from, "attacker_id": 7})
			_check(outcome == "guard", "%s: the stance turns the strike (%s)" % [_tag(), outcome])
		await physics_frame
		started = started or _player.skills.cooldown_left_ticks(slot) > before
		if i > 12 and _action_id() == &"" and not _arrows_flying():
			break
	await _frames(2)
	if tick.is_valid():
		tick.call()
	_casts += 1
	_check(started and (not _is_riposte() or struck), "%s was cast (%s)" % [_tag(), _player.get_state_label()])


## Health one cast takes from `receiver`; kept for the report. `pool` is the phase it was cast into (0 = none).
func _note(boss_label: String, before: float, receiver: HitReceiver, pool := 0.0) -> float:
	var lost := before - receiver.health
	if not _numbers.has(_tag()):
		_numbers[_tag()] = []
	(_numbers[_tag()] as Array).append("%s=%.0f" % [boss_label, lost])
	if pool > 0.0:
		_check(lost < pool - 0.01, "%s leaves %s in its phase (%.0f of %.0f)" % [_tag(), boss_label, lost, pool])
	return lost


# ---------------------------------------------------------------- arena bosses

## A fresh boss, frozen ahead of the player and facing them.
func _boss(scene: PackedScene, distance := 2.2) -> AshGrunt:
	var boss := _arena.call("_spawn_grunt", scene, Vector3(0.0, 0.0, -distance)) as AshGrunt
	boss.set_physics_process(false)
	boss.rotation.y = PI
	await _frames(3)
	return boss


func _drop(boss: Node) -> void:
	_arena.call("despawn_enemy", boss)
	boss.queue_free()
	await _frames(3)


## The frozen boss takes its queued reactions, as its own tick would.
func _drain(boss: Node, reaction: StringName = &"_on_hit") -> Callable:
	return func() -> void:
		var receiver := boss.get_node("HitReceiver") as HitReceiver
		receiver.drain_reactions(Callable(boss, reaction))


func _veyr_shield() -> void:
	var shield: AshGrunt = await _boss(SHIELD)
	var receiver := shield.receiver
	var health := receiver.health
	await _cast(_drain(shield))
	_note("shield_front", health, receiver)
	_check(receiver.hit_count > 0, "%s: the front cast reached the shield" % _tag())
	_check(receiver.health == health, "%s: Veyr's raised shield blocks the front (%.0f -> %.0f, %s)" % [_tag(), health, receiver.health, receiver.last_event.get("style_event", "")])
	await _drop(shield)
	shield = await _boss(SHIELD)
	shield.rotation.y = 0.0 # its back to Kane
	receiver = shield.receiver
	health = receiver.health
	await _cast(_drain(shield))
	_check(_note("shield_back", health, receiver) > 0.0, "%s: from behind it lands" % _tag())
	if _row["name"] == "scatter": # an elite shield is no boss: the whole fan lands
		_check(receiver.hit_count > 2, "%s: every arrow hits an ordinary enemy (%d)" % [_tag(), receiver.hit_count])
	await _drop(shield)


func _varkhan_and_veyr() -> void:
	for row: Array in [[VARKHAN, "varkhan", false], [VEYR_BOSS, "veyr", false], [VEYR_BOSS, "veyr_chest", true]]:
		var boss: AshGrunt = await _boss(row[0])
		var receiver := boss.receiver
		var drain := _drain(boss)
		var tick := drain
		if row[2]:
			tick = func() -> void:
				boss.state = AshGrunt.State.RECOVERY
				boss.set("last_kind", "veyr_slam")
				boss.set("_timer", 0.0)
				drain.call()
		var health := receiver.health
		await _cast(tick)
		var lost := _note(row[1], health, receiver, receiver.max_health)
		if _row["name"] == "scatter":
			_check(receiver.hit_count == 2, "%s: two arrows of the volley hit %s (%d)" % [_tag(), row[1], receiver.hit_count])
		_check(lost > 0.0 and not boss.is_dead(), "%s: %s takes a hit and lives (%.0f)" % [_tag(), row[1], lost])
		if row[1] == "veyr":
			receiver.health = 1.0
			var paid := [int(_arena.get("kills")) + 1, _souls + 1]
			await _cast(drain)
			await _frames(30)
			_check(boss.is_dead() and paid == [int(_arena.get("kills")), _souls], "%s: the killing cast pays one kill and one soul (%s, paid %s)" % [_tag(), paid, [int(_arena.get("kills")), _souls]])
		await _drop(boss)


func _bragor() -> void:
	var boss: AshGrunt = await _boss(BRAGOR)
	var receiver := boss.receiver
	var health := receiver.health
	var drain := _drain(boss)
	await _cast(drain)
	_check(receiver.hit_count > 0, "%s: the cast reached the closed plates" % _tag())
	_check(receiver.health == health and boss.plates_left == 3, "%s: closed plates give no health and no plate (%.0f, %d)" % [_tag(), receiver.health, boss.plates_left])
	boss.posture = 0.0
	var open := func() -> void:
		boss.state = AshGrunt.State.RECOVERY
		boss.set("_timer", 0.0)
		drain.call()
	await _cast(open)
	var after: int = boss.plates_left
	_check(receiver.health == health and after >= 2, "%s: an open seam sheds at most one plate (%d, %.0f)" % [_tag(), after, receiver.health])
	(_numbers.get_or_add(_tag(), []) as Array).append("bragor_plates_shed=%d" % (3 - after))
	await _cast(open)
	_check(receiver.health == health and boss.plates_left >= 2, "%s: one plate per opening (%d then %d)" % [_tag(), after, boss.plates_left])
	boss.plates_left = 0
	boss.posture = 0.0
	boss.state = AshGrunt.State.APPROACH
	_signals = 0
	boss.subdued.connect(func(_b: Node) -> void: _signals += 1)
	await _cast(drain)
	_note("bragor_open", health, receiver, health)
	if not boss.yielded:
		receiver.health = 10.0
		await _cast(drain)
	_check(boss.yielded and _signals == 1 and not receiver.enabled, "%s: Bragor yields once (%d, %.0f)" % [_tag(), _signals, receiver.health])
	var hits := receiver.hit_count
	await _cast(drain)
	_check(receiver.hit_count == hits and _signals == 1, "%s: a yielded smith is not struck again" % _tag())
	await _drop(boss)


func _nerissa() -> void:
	var boss: AshGrunt = await _boss(NERISSA)
	var receiver := boss.receiver
	var health := receiver.health
	var drain := _drain(boss)
	boss.shelter()
	await _cast(drain)
	_check(receiver.health == health and receiver.hit_count == 0, "%s: her sheltered body cannot be struck" % _tag())
	boss.reveal(Vector3(0.0, 0.0, -2.2))
	boss.set_physics_process(false)
	await _frames(3)
	await _cast(drain)
	_check(_note("nerissa", health, receiver, health) > 0.0, "%s: the true step takes the hit" % _tag())
	if not boss.subdued:
		# Broken posture doubles the hit.
		boss.state = AshGrunt.State.APPROACH
		boss.posture = 0.0
		boss.status.clear()
		receiver.health = health
		boss.add_posture(AshElite.MAX_POSTURE)
		await _cast(drain)
		_note("nerissa_broken", health, receiver, health)
	if not boss.subdued:
		receiver.health = 5.0
		_signals = 0
		boss.yielded.connect(func(_b: Node) -> void: _signals += 1)
		await _cast(drain)
		_check(boss.subdued and _signals == 1 and not receiver.enabled, "%s: she yields once (%d)" % [_tag(), _signals])
		var hits := receiver.hit_count
		await _cast(drain)
		_check(receiver.hit_count == hits and _signals == 1, "%s: nothing lands after her yield" % _tag())
	await _drop(boss)


func _gharoth() -> void:
	var boss: AshGrunt = await _boss(GHAROTH)
	var receiver := boss.receiver
	var health := receiver.health
	var drain := _drain(boss)
	var feeds: Array[StringName] = [&"wheel"]
	boss.shell(false, feeds)
	await _cast(drain)
	_check(receiver.health == health and receiver.hit_count == 0, "%s: a closed shell takes nothing" % _tag())
	feeds.clear()
	boss.shell(true, feeds)
	boss.set_physics_process(false)
	await _frames(3)
	await _cast(drain)
	_check(_note("gharoth", health, receiver, health) > 0.0, "%s: the open shell takes the hit" % _tag())
	if not boss.subdued:
		boss.state = AshGrunt.State.APPROACH
		boss.posture = 0.0
		boss.status.clear()
		receiver.health = health
		boss.add_posture(AshElite.MAX_POSTURE)
		await _cast(drain)
		_note("gharoth_broken", health, receiver, health)
	if not boss.subdued:
		receiver.health = 5.0
		_signals = 0
		boss.yielded.connect(func(_b: Node) -> void: _signals += 1)
		await _cast(drain)
		_check(boss.subdued and _signals == 1 and not receiver.enabled, "%s: Gharoth is subdued once (%d)" % [_tag(), _signals])
		var hits := receiver.hit_count
		await _cast(drain)
		_check(receiver.hit_count == hits and _signals == 1, "%s: nothing lands after he is subdued" % _tag())
	await _drop(boss)


func _nocthar() -> void:
	var watch := Watch.new()
	_arena.add_child(watch)
	watch.setup(_player, 3)
	watch.begin(false)
	var real: int = watch.real_slot
	var fake := (real + 1) % 3
	var other := (real + 2) % 3
	var near := Vector3(0.0, 0.0, -2.2)
	var full: float = watch.pool.health
	_signals = 0
	watch.yielded.connect(func() -> void: _signals += 1)
	var from := near + Vector3.UP
	# The real body alone in reach: one paid hit.
	await _place_forms(watch, {real: near, fake: Vector3(9, 0, 0), other: Vector3(-9, 0, 0)})
	await _cast(Callable(), from)
	var paid := full - watch.pool.health
	_check(watch.correct == 1 and watch.mistaken == 0 and paid > 0.0, "%s: the keeper's real body takes one paid hit (%d, %d, %.0f)" % [_tag(), watch.correct, watch.mistaken, paid])
	_note_pool("nocthar", paid, full)
	# A copy alone in reach: nothing paid.
	var left: float = watch.pool.health
	var correct: int = watch.correct
	var wrong: int = watch.mistaken
	await _place_forms(watch, {fake: near, real: Vector3(9, 0, 0), other: Vector3(-9, 0, 0)})
	await _cast(Callable(), from)
	_check(watch.mistaken == wrong + 1, "%s: the lone copy is struck and counted as one miss (%d)" % [_tag(), watch.mistaken - wrong])
	_check(watch.pool.health == left and watch.correct == correct, "%s: a copy pays no damage and no credit" % _tag())
	# Real and copies all in reach: never more than one paid hit.
	watch.pool.health = full
	watch.mistaken = 0
	correct = watch.correct
	await _place_forms(watch, {real: near, fake: Vector3(1.4, 0, -1.6), other: Vector3(-1.4, 0, -1.6)})
	await _cast(Callable(), from)
	_check(watch.correct - correct <= 1 and full - watch.pool.health <= paid + 0.01, "%s: a crowd of forms pays at most once (%d, %.0f)" % [_tag(), watch.correct - correct, full - watch.pool.health])
	(_numbers.get_or_add(_tag(), []) as Array).append("nocthar_crowd=%dhit/%dmiss" % [watch.correct - correct, watch.mistaken])
	left = watch.pool.health
	for form in watch.forms:
		form.dark()
	var missed: int = watch.mistaken
	await _cast(Callable(), from)
	_check(watch.pool.health == left and watch.mistaken == missed, "%s: dark forms cannot be struck" % _tag())
	for i in 3:
		watch.forms[i].relight(i == real)
	watch.pool.health = 5.0
	await _place_forms(watch, {real: near, fake: Vector3(9, 0, 0), other: Vector3(-9, 0, 0)})
	await _cast(Callable(), from)
	await _cast(Callable(), from)
	_check(watch.finished and _signals == 1 and watch.pool.health <= 0.0, "%s: the keeper yields once (%d)" % [_tag(), _signals])
	watch.queue_free()
	await _frames(3)


func _place_forms(watch: Node, spots: Dictionary) -> void:
	for i: int in spots:
		watch.forms[i].global_position = spots[i]
	await _frames(4)


func _note_pool(boss_label: String, lost: float, pool: float) -> void:
	(_numbers.get_or_add(_tag(), []) as Array).append("%s=%.0f" % [boss_label, lost])
	_check(lost < pool - 0.01, "%s leaves %s in its phase (%.0f of %.0f)" % [_tag(), boss_label, lost, pool])


func _azrakar() -> void:
	var boss: AshGrunt = await _boss(AZRAKAR)
	var receiver := boss.receiver
	var drain := _drain(boss, &"_received")
	var health := receiver.health
	_signals = 0
	boss.surrendered.connect(func(_b: Node) -> void: _signals += 1)
	await _cast(drain)
	_check(_note("azrakar", health, receiver, health) > 0.0, "%s: Azrakar takes the hit" % _tag())
	if not boss.yielded:
		receiver.health = 5.0
		await _cast(drain)
	_check(boss.yielded and _signals == 1 and not receiver.enabled and not boss.is_dead(), "%s: he surrenders, alive, once (%d)" % [_tag(), _signals])
	var hits := receiver.hit_count
	await _cast(drain)
	_check(receiver.hit_count == hits and _signals == 1, "%s: a surrendered keeper is not struck again" % _tag())
	await _drop(boss)


func _malachar() -> void:
	var boss: AshGrunt = await _boss(MALACHAR)
	var receiver := boss.receiver
	var drain := _drain(boss)
	var stone := CrownReceiver.stone_health()
	var full := receiver.health
	await _cast(drain)
	_note("malachar_human", full, receiver, full - stone)
	boss.state = AshGrunt.State.APPROACH
	boss.posture = 0.0
	boss.status.clear()
	receiver.health = full
	boss.add_posture(AshElite.MAX_POSTURE)
	await _cast(drain)
	_note("malachar_human_broken", full, receiver, full - stone)
	_check(receiver.health >= stone and not boss.submitted, "%s: a broken king still stops at the stone (%.0f)" % [_tag(), receiver.health])
	boss.state = AshGrunt.State.APPROACH
	boss.posture = 0.0
	boss.status.clear()
	receiver.health = stone + 6.0
	await _cast(drain)
	_check(receiver.health == stone and not boss.submitted, "%s: the human duel stops at the stone (%.0f)" % [_tag(), receiver.health])
	boss.set_wings()
	boss.set_physics_process(false)
	await _frames(3)
	var wing := _drain(boss, &"_wing_contact")
	var hits := receiver.hit_count
	await _cast(wing)
	_check(receiver.hit_count == hits and receiver.health == stone, "%s: outside the ward's window nothing lands" % _tag())
	_signals = 0
	boss.submitted_crown.connect(func(_b: Node) -> void: _signals += 1)
	boss.set_window(true)
	await _cast(wing)
	boss.set_window(false)
	_check(receiver.hit_count > hits, "%s: the open window takes the hit" % _tag())
	_note("malachar_stone", stone, receiver, stone)
	_check(_signals == (1 if boss.submitted else 0), "%s: the crown is yielded once at most (%d)" % [_tag(), _signals])
	if not boss.submitted:
		receiver.health = 5.0
		boss.set_window(true)
		await _cast(wing)
		boss.set_window(false)
	_check(boss.submitted and _signals == 1 and not receiver.enabled, "%s: the crown is yielded once (%d)" % [_tag(), _signals])
	await _drop(boss)


func _kagari() -> void:
	var boss := KAGARI.instantiate() as AshGardenKagari
	boss.setup(_player, _arena.get("director"), 940, 0.0, Vector3.ZERO)
	_arena.add_child(boss)
	boss.auto_attack = false
	boss.set_physics_process(false)
	boss.global_position = Vector3(0.0, 0.0, -2.2)
	await _frames(6)
	var receiver := boss.receiver
	var gates := receiver as AshGardenKagariReceiver
	var drain := _drain(boss)
	_signals = 0
	boss.subdued.connect(func(_b: Node) -> void: _signals += 1)
	var full := receiver.health
	await _cast(drain)
	_check(_note("kagari_p1", full, receiver, full - gates.floor_health) > 0.0 and boss.phase == 1, "%s: one cast into a full phase leaves her in it (phase %d)" % [_tag(), boss.phase])
	for phase in [1, 2]:
		var floor_health := gates.floor_health
		receiver.health = floor_health + 5.0
		await _cast(drain)
		_check(receiver.health == floor_health and gates.immune and boss.phase == phase + 1, "%s: gate %d drops the excess and opens only the next phase (%.0f, phase %d)" % [_tag(), phase, receiver.health, boss.phase])
		var hits := receiver.hit_count
		await _cast(drain)
		_check(receiver.hit_count == hits and receiver.health == floor_health, "%s: nothing lands behind gate %d" % [_tag(), phase])
		# The gate ends as her own clock ends it.
		gates.floor_health = float(boss.call("_floor_of", boss.phase))
		gates.immune = false
	receiver.health = 5.0
	await _cast(drain)
	_check(boss.is_dead() and _signals == 1 and boss.phase == 3, "%s: she is subdued once in the last phase (%d, phase %d)" % [_tag(), _signals, boss.phase])
	await _cast(drain)
	_check(_signals == 1, "%s: a subdued Kagari is not subdued again" % _tag())
	boss.queue_free()
	await _frames(3)


# ---------------------------------------------------------------- live bosses

## The riposte against each boss's own blockable strike with its brain running: the answer must not stall it.
func _riposte_live() -> void:
	_max = true
	_equip(SKILLS[0])
	await _frames(6)
	for row: Array in [[VARKHAN, "varkhan"], [VEYR_BOSS, "veyr"], [NERISSA, "nerissa"], [GHAROTH, "gharoth"]]:
		var boss: AshGrunt = await _boss(row[0])
		await _stage(_home)
		if row[1] == "nerissa":
			boss.reveal(Vector3(0.0, 0.0, -2.2))
		elif row[1] == "gharoth":
			var feeds: Array[StringName] = []
			boss.shell(true, feeds)
		boss.set_physics_process(true)
		var receiver := boss.receiver
		var results: Array[Dictionary] = []
		var watch_blows := func(result: Dictionary) -> void: results.append(result)
		_player.damaged.connect(watch_blows)
		var turned := false
		for i in 1500:
			if _player.is_dead() or _player.health < 40.0:
				await _stage(_home)
			var threat: Dictionary = boss.get_threat()
			if bool(threat.get("threatening", false)) and not bool(threat.get("unblockable", false)) and float(threat.get("seconds_to_strike", 9.0)) <= 0.3 \
					and _player.skills.cooldown_left_ticks(0) == 0 and _action_id() == &"" and _offset(boss).length() < 3.2:
				_player.motor.facing = _offset(boss).normalized()
				var boss_health := receiver.health
				results.clear()
				_key(KEYS[0], true)
				_key(KEYS[0], false)
				await _frames(70)
				if not results.is_empty() and bool(results[0].get("riposte", false)):
					turned = true
					_check(float(results[0]["damage"]) == 0.0, "live %s: the turned blow does no damage (%s)" % [row[1], results[0]])
					_check(receiver.health < boss_health, "live %s: the answer lands (%.0f -> %.0f)" % [row[1], boss_health, receiver.health])
					break
			await physics_frame
		_player.damaged.disconnect(watch_blows)
		_check(turned, "live %s: its strike is turned" % row[1])
		var attacks: int = boss.attacks_started
		for i in 900:
			if boss.attacks_started > attacks:
				break
			if _player.is_dead() or _player.health < 40.0:
				await _stage(_home)
			await physics_frame
		_check(boss.attacks_started > attacks and not boss.is_dead(), "live %s: it attacks again after the riposte" % row[1])
		await _drop(boss)


# ---------------------------------------------------------------- Morthis

func _morthis(row: Dictionary) -> void:
	var room := MORTHIS_ROOM.instantiate() as Node3D
	room.with_boss = false
	root.add_child(room)
	current_scene = room
	_player = room.player
	input_target = _player
	await _frames(8)
	_power_up(_player)
	_equip(row)
	var boss: AshMorthis = room.add_boss()
	boss.auto_attack = false
	room.place_player(Vector3(0, 0, -3))
	boss.begin()
	await _frames(100)
	var bodies: Array = boss.strung_bodies()
	_check(bodies.size() == 2 and boss.is_protected(), "%s: Morthis stands behind two strings (%d)" % [_tag(), bodies.size()])
	for i in bodies.size():
		bodies[i].practice_dummy = true
		bodies[i].global_position = Vector3(-9.0 + 18.0 * i, 0, 4.0)
	var receiver := boss.receiver
	var gates := receiver as AshGardenKagariReceiver
	var at := Vector3(0, _player.motor.global_position.y, -2.9)
	var home := boss.global_position
	var from := home + Vector3.UP
	var full := receiver.health
	await _cast(Callable(), from, at)
	_check(receiver.health == full, "%s: strung, he takes nothing" % _tag())
	for body: Node3D in bodies:
		body.let_go()
	await _frames(10)
	var gate: float = gates.floor_health
	await _cast(Callable(), from, at)
	_check(_note("morthis_p1", full, receiver, full - gate) > 0.0 and boss.phase == 1, "%s: one cast into phase one leaves him in it" % _tag())
	receiver.health = gate + 5.0
	await _cast(Callable(), from, at)
	_check(receiver.health == gate and boss.phase == 2, "%s: the half-health gate holds and opens phase two (%.0f, phase %d)" % [_tag(), receiver.health, boss.phase])
	await _frames(240)
	var held: Node3D = null
	for body: Node3D in boss.strung_bodies():
		body.practice_dummy = true
		if body.uncuttable:
			held = body
		else:
			body.global_position = Vector3(-9.0, 0, 4.0)
	_check(held != null, "%s: plate 0730 is strung in phase two" % _tag())
	if held != null:
		# Straight ahead, 2 m out: struck standing, struck on her last point, then struck slack.
		var aside := Vector3(0, at.y, -2.2)
		var touched: int = held.receiver.hit_count
		held.global_position = Vector3(0, 0, -4.2)
		await _frames(4)
		await _cast(Callable(), from, aside)
		held.receiver.health = 2.0
		held.global_position = Vector3(0, 0, -4.2)
		await _cast(Callable(), from, aside)
		for body: Node3D in boss.strung_bodies():
			if not body.uncuttable:
				body.let_go()
		await _frames(20)
		held.global_position = Vector3(0, 0, -4.2)
		await _cast(Callable(), from, aside)
		await _frames(200) # any burn left on her runs out
		(_numbers.get_or_add(_tag(), []) as Array).append("hits_on_0730=%d" % (held.receiver.hit_count - touched))
		_check(held.receiver.hit_count > touched, "%s: the casts reached 0730" % _tag())
		_check(not held.is_dead() and held.receiver.health >= 1.0, "%s: 0730's string cannot be cut (%.0f)" % [_tag(), held.receiver.health])
		held.global_position = Vector3(3.0, 0, -5.0) # out of the way of what follows
	# The casts on her can outlast his kneel; he stands and strings new ones, so those are cut again.
	for i in 400:
		if not boss.is_protected() and not gates.immune:
			break
		for body: Node3D in boss.strung_bodies():
			if not body.uncuttable:
				body.let_go()
		await physics_frame
	_check(not boss.is_protected() and not gates.immune, "%s: only 0730's string is left and he can be struck" % _tag())
	receiver.health = 5.0
	boss.global_position = home # he walks between casts
	await _cast(Callable(), from, at)
	await _frames(20)
	_check(boss.state == AshMorthis.State.LAST_KNOT and boss.alive and not boss.is_dead(), "%s: at no health the last knot holds (%s, %.0f)" % [_tag(), boss.get_state_label(), receiver.health])
	var hits := receiver.hit_count
	boss.global_position = home
	await _cast(Callable(), from, at)
	_check(receiver.hit_count == hits and boss.state == AshMorthis.State.LAST_KNOT, "%s: the knot is not struck through" % _tag())
	boss.knot_cut()
	_signals = 0
	boss.subdued.connect(func(_b: Node) -> void: _signals += 1)
	await _frames(4)
	boss.global_position = home
	await _cast(Callable(), from, at)
	await _frames(20)
	_check(boss.state == AshMorthis.State.SUBDUED and _signals == 1, "%s: the closing blow subdues him once (%s, %d)" % [_tag(), boss.get_state_label(), _signals])
	input_target = null
	room.queue_free()
	await _frames(4)


# ---------------------------------------------------------------- the grove's knots

func _grove(path: String, rooms: int) -> Array:
	var run := GroveRun.new(path)
	run.start_new()
	if rooms == 2:
		run.clear_demo()
		run.claim_guard(0)
		run.claim_guard(1)
		run.free_first_cart()
	GharothChapter.run = run
	var arena := (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	await _frames(8)
	var route := GroveRoute.new(arena, 8)
	arena.set("_campaign_route", route)
	route.build_art()
	route.place_player(arena.get("player").motor)
	route.start()
	_player = arena.get("player")
	input_target = _player
	await _frames(18)
	_power_up(_player)
	_equip(_row)
	return [arena, route]


func _grove_knots(row: Dictionary) -> void:
	_row = row
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var path := "user://skills-grove-%d.cfg" % OS.get_process_id()
	var built: Array = await _grove(path, 0)
	var arena: Node3D = built[0]
	var route: GroveRoute = built[1]
	var mid: Vector3 = (GroveFloor.DEMOS[&"demo_a"] as Vector3).lerp(GroveFloor.DEMOS[&"demo_b"], 0.5)
	var y: float = _player.motor.global_position.y
	# Area skills from between the knots; the rest from further back, so a swing or a fan can span both.
	var stand := Vector3(mid.x, y, mid.z + (0.0 if _row["name"] in ["riposte", "quake", "ash_frost_ring", "cyclone"] else 1.6))
	await _cast(Callable(), Vector3(mid.x, y, mid.z - 2.0), stand)
	(_numbers.get_or_add(_tag(), []) as Array).append("grove_demo_knots=%d" % route._demo_hit.size())
	_check(route._demo_hit.size() <= 1, "%s: one cast answers at most one demonstration knot (%d)" % [_tag(), route._demo_hit.size()])
	input_target = null
	arena.queue_free()
	await _frames(4)
	DirAccess.remove_absolute(path)

	built = await _grove(path, 2)
	arena = built[0]
	route = built[1]
	_player.motor.global_position = Grove.CART_START + Vector3(2.0, _player.motor.global_position.y, -1.0) # walking in starts the pull
	await _frames(12)
	_check(route.cart_running and is_instance_valid(route.boss), "%s: the meadow cart runs" % _tag())
	if is_instance_valid(route.boss):
		var health: float = route.boss.receiver.health
		y = _player.motor.global_position.y
		var high: Vector3 = Grove.ROOTS[Grove.HIGH]
		await _cast(Callable(), Vector3(high.x, y, high.z), Vector3(high.x, y, high.z + 2.2))
		var between: Vector3 = (Grove.ROOTS[Grove.WHEEL] as Vector3).lerp(Grove.ROOTS[Grove.FLANK], 0.5)
		await _cast(Callable(), Vector3(between.x, y, between.z - 2.0), Vector3(between.x, y, between.z))
		(_numbers.get_or_add(_tag(), []) as Array).append("grove_feeders_cut=%d" % route.cuts.size())
		_check(not route.cuts.has(Grove.HIGH) and not route.boss.exposed and route.boss.receiver.health == health and route.run.rooms == 2,
			"%s: the high feeder stays her arrow's, the shell stays closed (%s)" % [_tag(), str(route.cuts.keys())])
	input_target = null
	arena.queue_free()
	await _frames(4)
	DirAccess.remove_absolute(path)
