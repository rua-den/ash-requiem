extends SmokeBase
## The optional mini-bosses of V to VIII (R05-05) on their real maps: one per chapter inside its optional post, named and
## tougher, with its own move, no safe spot in its yard, beatable by an ordinary Kane, never raised twice and owing
## nothing to the seal. IV's proof-bearer is unchanged. Difficulty reaches their health and warnings.
## `-- <name>` (lake, grove, vault, abyss) runs one mini-boss only.

const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")

const DIR := "res://game/campaign/optional/mini_bosses/"
## name -> [scene, base scene, title, the hit the new move lands]
const BOSSES := {
	"lake": ["shore_caller", "res://game/enemy/caster/caster.tscn", "SHORE CALLER", "caster_bolt"],
	"grove": ["bypass_chainer", "res://game/enemy/chainbearer/chainbearer.tscn", "BYPASS CHAINER", "bypass_chainer_return"],
	"vault": ["watch_knife", "res://game/enemy/assassin/assassin.tscn", "WATCH KNIFE", "caster_bolt"],
	"abyss": ["post_captain", "res://game/enemy/lancer/lancer.tscn", "POST CAPTAIN", "post_captain_haft"],
}
## Standing still this long without being touched is a safe spot.
const SAFE_TICKS := 1200

class BotRoom extends Node:
	var player: Node3D
	var enemies: Array

## The player as a body on a bare floor sees it.
class Kane extends Node:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_attack: Dictionary) -> String:
		return "hit"
	func is_dead() -> bool:
		return false

var _arena: Node3D
var _route: RefCounted
var _bot: Bot
var _room := BotRoom.new()
var _adapter: Script
var _spec: RefCounted
var _path: String

func _run() -> void:
	var only := OS.get_cmdline_user_args()
	InputSettings.config_path = "user://test_mini_boss_settings.cfg"
	DirAccess.remove_absolute(InputSettings.config_path)
	GameSettings.reload()
	_unchanged_foundry()
	for name: String in BOSSES:
		if only.is_empty() or name in only:
			await _difficulty(name)
			await _place(name)
	_room.free()
	DirAccess.remove_absolute(InputSettings.config_path)
	GameSettings.reload()
	_finish("optional_mini_boss_smoke")

func _unchanged_foundry() -> void:
	var foes: Array = Posts.foundry().foes
	_check(foes.size() == 2 and foes[0][0] == Posts.PROOF_BEARER and foes[1][0] == Posts.BURSTER,
		"IV keeps its proof-bearer and keg runner")
	var bearer: Node = Posts.PROOF_BEARER.instantiate()
	_check((bearer.get_node("HitReceiver") as HitReceiver).max_health == 240.0
		and (bearer.get_node("Name") as Label3D).text == "PROOF-BEARER", "the proof-bearer's numbers and name are unchanged")
	bearer.free()

## Health and the new move's warning at every level, on a bare floor.
func _difficulty(name: String) -> void:
	var row: Array = BOSSES[name]
	for level: StringName in [&"story", &"hard", &"normal"]:
		GameSettings.set_difficulty(level)
		var kane := Kane.new()
		root.add_child(kane)
		kane.motor.position = Vector3(0, 0, -2)
		var body: Node3D = (load(DIR + row[0] + ".tscn") as PackedScene).instantiate()
		body.call("setup", kane, null, 7, 40.0)
		root.add_child(body)
		var health: float = body.tuning.max_health * AshDifficulty.enemy_hp()
		_check(is_equal_approx(body.receiver.max_health, health) and is_equal_approx(body.receiver.health, health),
			"%s %s: health %.1f, expected %.1f" % [name, level, body.receiver.max_health, health])
		var got := 0.0
		var wanted := 0.0
		match name:
			"lake":
				got = body._windup_seconds()
				wanted = AshDifficulty.windup(body.tuning.windup_seconds)
			"grove":
				body.set("_returning", true)
				got = body._warn_seconds()
				wanted = AshDifficulty.windup_ticks(body.return_sweep.warn_ticks) / 60.0
			"vault":
				body.call("_begin_cast")
				got = body.last_windup_seconds
				wanted = AshDifficulty.windup(body.bolt.windup_seconds)
			"abyss":
				body.call("_begin_haft")
				got = body.last_windup_seconds
				wanted = AshDifficulty.windup_ticks(body.haft.warn_ticks) / 60.0
		_check(is_equal_approx(got, wanted), "%s %s: the new move warns %.3f s, expected %.3f" % [name, level, got, wanted])
		body.queue_free()
		kane.queue_free()
		await _frames(2)

func _fixture(name: String) -> Dictionary:
	_path = "user://mini-boss-%s-%d.cfg" % [name, OS.get_process_id()]
	DirAccess.remove_absolute(_path)
	match name:
		"lake":
			var run := NerissaChapter.Run.new(_path)
			# Saved at the tower: the shelf's north end passes the shore's own checkpoint line.
			_check(run.start_new() and Leg.complete(run) and run.reach_tower(), "%s: isolated tower save" % name)
			return {"chapter": NerissaChapter, "spec": Posts.lake(), "yard": Posts.LAKE_SHELF,
				"path": [Vector3(0, 0, -6), Vector3(5.5, 0, -8.5)], "inside": [Vector3(10.0, 0, -8.5)],
				"out": [Vector3(8.6, 0, -8.5), Vector3(4.0, 0, -8.5)]}
		"grove":
			var run := GharothChapter.Run.new(_path)
			_check(run.start_new() and run.clear_demo() and run.free_first_cart() and run.claim_guard(0) and run.claim_guard(1),
				"%s: isolated bypass save" % name)
			return {"chapter": GharothChapter, "spec": Posts.grove(), "yard": Posts.grove().area,
				"path": [Vector3(0, 0, -23), Vector3(3.5, 0, -24.5)], "inside": [Vector3(4.0, 0, -28.2)],
				"out": [Vector3(3.0, 0, -22.5)]}
		"vault":
			var run := NoctharChapter.Run.new(_path)
			_check(run.start_new() and run.read_lamp() and run.clear_columns(), "%s: isolated gallery save" % name)
			return {"chapter": NoctharChapter, "spec": Posts.vault(), "yard": Posts.VAULT_ALCOVE,
				"path": [Vector3(2.5, 0, -17), Vector3(5.5, 0, -17)], "inside": [Vector3(10.2, 0, -17)],
				"out": [Vector3(8.6, 0, -17), Vector3(4.0, 0, -17)]}
		_:
			var run := AzrakarChapter.Run.new(_path)
			_check(run.start_new() and run.cross_pillars(), "%s: isolated slab save" % name)
			return {"chapter": AzrakarChapter, "spec": Posts.abyss(), "yard": Rect2(-16.0, -25.0, 7.9, 12.0),
				"path": [Vector3(0, 0, -16.5), Vector3(-6.6, 0, -17)], "inside": [Vector3(-10.4, 0, -17)],
				"out": [Vector3(-6.6, 0, -17), Vector3(-4.5, 0, -17)]}

func _place(name: String) -> void:
	var row: Array = BOSSES[name]
	var fixture := _fixture(name)
	_adapter = fixture.chapter
	_spec = fixture.spec
	var scene := load(DIR + row[0] + ".tscn") as PackedScene
	var bytes := FileAccess.get_file_as_bytes(_path)
	var held: Array = _spec.foes.filter(func(foe: Array) -> bool: return foe[0] == scene)
	_check(held.size() == 1 and _spec.foes.size() == 2, "%s: the post holds one mini-boss and one partner" % name)

	# Spawns, named and tougher than the body it is built from.
	await _open()
	await _enter(fixture)
	var boss := _boss(row[0])
	_check(boss != null, "%s: walking in wakes the mini-boss" % name)
	if boss == null:
		await _close()
		return
	var plain: Node = (load(row[1]) as PackedScene).instantiate()
	var ordinary: float = (plain.get_node("HitReceiver") as HitReceiver).max_health
	plain.free()
	var label := boss.get_node_or_null("Name") as Label3D
	_check(label != null and label.text == row[2], "%s: it is named %s" % [name, row[2]])
	_check(boss.receiver.health >= ordinary * 2.5,
		"%s: it is far tougher than the ordinary one (%.0f against %.0f)" % [name, boss.receiver.health, ordinary])

	await _signature(name, boss, fixture)
	await _brace(name, boss)
	await _no_safe_spot(name, fixture)
	if name in ["grove", "abyss"]:
		await _crowded(name, fixture)
	await _close()

	# Fight it for real, from a cold load.
	await _open()
	for at: Vector3 in fixture.path:
		await _walk(at, 0.5, 900)
	var dropped: Array[int] = []
	_arena.souls.soul_dropped.connect(func(id: int, _value: int, _enemy: int, _alive: int) -> void: dropped.append(id))
	var kills: int = _route.unique_kills()
	await _enter(fixture)
	boss = _boss(row[0])
	_check(_arena.grunts.size() == 2 and boss != null and boss.receiver.health == boss.receiver.max_health,
		"%s: a cold load restores the pair whole" % name)
	var entry: float = _arena.player.health
	var moves := 0
	var swings := 0
	var showing := false
	var ticks := 0
	var boss_down := -1
	while ticks < 9000 and not _arena.grunts.is_empty() and not _arena.player.is_dead():
		_room.player = _arena.player
		_room.enemies = _arena.grunts
		if is_instance_valid(boss) and not boss.is_dead():
			var now := _moving(name, boss)
			if now and not showing:
				moves += 1
			showing = now
			swings = boss.attacks_started
		elif boss_down < 0:
			boss_down = ticks
		_bot.step()
		await physics_frame
		ticks += 1
	_bot.release()
	print("MINI_BOSS ", name, " ticks=", ticks, " boss_down=", boss_down, " hp=", entry, "->", _arena.player.health,
		" hits=", _bot.hits_taken, " attacks=", swings, " new_moves=", moves)
	_check(_arena.grunts.is_empty() and not _arena.player.is_dead() and _route.post.cleared(),
		"%s: ordinary Kane kills it and its partner (ticks=%d left=%d)" % [name, ticks, _arena.grunts.size()])
	await _frames(90)
	print("MINI_BOSS ", name, " after: souls=", dropped.size(), " kills=", kills, "->", _route.unique_kills(),
		" same_save=", FileAccess.get_file_as_bytes(_path) == bytes, " chapter_cleared=", _route.cleared())
	_check(dropped.is_empty() and _route.unique_kills() == kills and FileAccess.get_file_as_bytes(_path) == bytes
		and not _route.cleared(), "%s: it pays nothing, saves nothing and is no part of the seal" % name)
	for at: Vector3 in fixture.out:
		await _walk(at, 0.5, 600)
	await _enter(fixture)
	_check(_arena.grunts.is_empty(), "%s: killed, it stays down until the map loads again" % name)
	await _close()

	# The mini-boss alone killed: only the partner wakes again.
	await _open()
	for at: Vector3 in fixture.path:
		await _walk(at, 0.5, 900)
	await _enter(fixture)
	boss = _boss(row[0])
	boss.receiver.health = 0.0
	boss._die()
	await _frames(20)
	for at: Vector3 in fixture.out:
		await _walk(at, 0.5, 600)
	await _frames(20)
	await _enter(fixture)
	# The grove's partner is a keg runner, which may have burst by itself in the meantime.
	_check(_arena.grunts.size() <= 1 and _boss(row[0]) == null and (name == "grove" or _arena.grunts.size() == 1),
		"%s: leaving cannot bring the mini-boss back (%d)" % [name, _arena.grunts.size()])
	await _close()
	DirAccess.remove_absolute(_path)

## Kane stands still and unhurt: the new move must come out, be named as its own hit and, once begun, shrug off
## light and heavy hits while Issen still stops it.
func _signature(name: String, boss: Node3D, fixture: Dictionary) -> void:
	var row: Array = BOSSES[name]
	var struck: Array[String] = []
	var from_move := [false]
	var note := func(result: Dictionary) -> void:
		struck.append(str(result.get("attack")))
		if struck.back() == row[3] and (name == "lake" or _moving(name, boss)):
			from_move[0] = true
	_arena.player.damaged.connect(note)
	_stand(fixture.inside[0])
	var seen := false
	var most_bolts := 0
	for tick: int in 2400:
		_heal()
		_solo(boss)
		seen = seen or _moving(name, boss)
		most_bolts = maxi(most_bolts, _bolts())
		if from_move[0] and (name != "lake" or most_bolts >= 3) and boss.state == _state(boss, "WINDUP") \
				and _moving(name, boss):
			break
		await physics_frame
	_arena.player.damaged.disconnect(note)
	_check(seen and from_move[0], "%s: the new move comes out and lands (%s)" % [name, struck])
	if name == "lake":
		_check(most_bolts == 3, "lake: one shot leaves as three bolts (%d)" % most_bolts)
	if boss.state != _state(boss, "WINDUP") or not _moving(name, boss):
		_check(false, "%s: caught it winding up its move again" % name)
		return
	for style: String in ["katana_light_1", "katana_heavy_1"]:
		var before: float = boss.receiver.health
		_hit(boss, style)
		await _frames(3)
		_check(boss.receiver.health < before and boss.state == _state(boss, "WINDUP") and _moving(name, boss),
			"%s: %s hurts and does not stop the move" % [name, style])
	_hit(boss, "issen_true")
	await _frames(8)
	_check(boss.state == _state(boss, "HITSTUN") and (name == "lake" or not _moving(name, boss)),
		"%s: Issen does (%s)" % [name, boss.get_state_label()])
	await _frames(60)

## A run of flinches braces it.
func _brace(name: String, boss: Node3D) -> void:
	# Off its windups, so only the brace can hold it.
	for tick: int in 900:
		if boss.state not in [_state(boss, "WINDUP"), _state(boss, "HITSTUN"), _state(boss, "ACTIVE")]:
			break
		_heal()
		await physics_frame
	for i: int in 3:
		_hit(boss, "katana_light_1")
		await _frames(8)
	for style: String in ["katana_light_1", "katana_heavy_1"]:
		await _frames(12)
		var before: float = boss.receiver.health
		_hit(boss, style)
		await _frames(3)
		_check(boss.receiver.health < before and boss.state != _state(boss, "HITSTUN"),
			"%s: braced after three flinches, %s does not flinch it (%s)" % [name, style, boss.get_state_label()])

## Standing inside its reach is no shelter: the chain and the spear, whose ordinary bodies cannot answer that, both do.
func _crowded(name: String, fixture: Dictionary) -> void:
	var row: Array = BOSSES[name]
	for at_out: Vector3 in fixture.out:
		_stand(at_out)
		await _frames(6)
	_stand(fixture.inside[0])
	await _frames(6)
	var boss := _boss(row[0])
	var struck: Array[String] = []
	var note := func(result: Dictionary) -> void: struck.append(str(result.get("attack")))
	_arena.player.damaged.connect(note)
	for tick: int in 900:
		if struck.size() >= 2:
			break
		_heal()
		_solo(boss)
		var beside: Vector3 = boss.global_position + Vector3(0, 0, 1.2)
		_stand(beside)
		await physics_frame
	_arena.player.damaged.disconnect(note)
	_check(struck.size() >= 2 and struck.has(row[3]), "%s: crowding it is answered (%s)" % [name, struck])

## Wherever Kane stands in the yard, the mini-boss alone gets to him.
func _no_safe_spot(name: String, fixture: Dictionary) -> void:
	var row: Array = BOSSES[name]
	var yard: Rect2 = fixture.yard.grow(-0.7)
	var spots: Array[Vector3] = []
	for ix: int in 3:
		for iz: int in 3:
			var at := Vector3(yard.position.x + yard.size.x * ix / 2.0, 0.0, yard.position.y + yard.size.y * iz / 2.0)
			if _free_floor(at):
				spots.append(at)
	var safe: Array[Vector3] = []
	var slowest := 0
	for at: Vector3 in spots:
		for at_out: Vector3 in fixture.out:
			_stand(at_out)
			await _frames(6)
		_stand(fixture.inside[0])
		await _frames(6)
		var boss := _boss(row[0])
		_solo(boss)
		_stand(at)
		var touched := [false]
		var note := func(_result: Dictionary) -> void: touched[0] = true
		_arena.player.damaged.connect(note)
		var ticks := 0
		while ticks < SAFE_TICKS and not touched[0]:
			_heal()
			_solo(boss)
			await physics_frame
			ticks += 1
		_arena.player.damaged.disconnect(note)
		slowest = maxi(slowest, ticks)
		if not touched[0]:
			safe.append(at)
	print("MINI_BOSS ", name, " spots=", spots.size(), " safe=", safe, " slowest=", slowest)
	_check(spots.size() >= 6 and safe.is_empty(), "%s: no spot in the yard is safe from it (%s of %d)" % [name, safe, spots.size()])

func _moving(name: String, boss: Node3D) -> bool:
	match name:
		"grove":
			return boss.is_returning()
		"vault":
			return boss.is_casting()
		"abyss":
			return boss.is_sweeping()
		_:
			return boss.state == AshCaster.State.WINDUP

func _state(boss: Node3D, key: String) -> int:
	return AshCaster.State[key] if boss is AshCaster else AshGrunt.State[key]

func _hit(boss: Node3D, style: String) -> void:
	boss.receiver.apply_damage({"damage": 1.0, "style_event": style, "hitstun_seconds": 0.35})

func _boss(file: String) -> Node3D:
	for body: Node in _arena.grunts:
		if is_instance_valid(body) and body.scene_file_path == DIR + file + ".tscn" and not body.is_dead():
			return body as Node3D
	return null

## The partner steps out, so the mini-boss alone is measured.
func _solo(boss: Node3D) -> void:
	for body: Node in _arena.grunts.duplicate():
		if body != boss:
			_arena.despawn_enemy(body)

func _bolts() -> int:
	return _arena.get_children().filter(func(child: Node) -> bool:
		return child is AshCasterBolt and not child.is_queued_for_deletion()).size()

func _heal() -> void:
	_arena.player.health = 100.0

func _stand(at: Vector3) -> void:
	_bot.release()
	_arena.player.motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	_arena.player.motor.velocity = Vector3.ZERO
	_arena.player.motor.reset_physics_interpolation()

func _free_floor(at: Vector3) -> bool:
	var space := _arena.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 0.4
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.8)
	query.collision_mask = 1
	var blocked := space.intersect_shape(query, 4).any(func(hit: Dictionary) -> bool: return hit.collider is StaticBody3D)
	var floor_ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.5, 1)
	return not blocked and not space.intersect_ray(floor_ray).is_empty()

func _enter(fixture: Dictionary) -> void:
	for at: Vector3 in fixture.path.slice(-1) + fixture.inside:
		await _walk(at, 0.5, 600)
	await _frames(6)

func _open() -> void:
	_adapter.run = _adapter.Run.new(_path)
	_check(_adapter.run.load_save() == OK, "cold load")
	PlaytestSession.fixed_seed = 21
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	await process_frame
	_arena = (load(_adapter.MAP) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	await _frames(12)
	_route = _arena._campaign_route
	input_target = _arena.player
	_room.player = _arena.player
	_room.enemies = []
	_bot = Bot.new(_room, _key)

func _close() -> void:
	_bot.release()
	_arena.queue_free()
	await _frames(4)
	_adapter.reset()

func _walk(at: Vector3, reach: float, budget: int) -> void:
	for i: int in budget:
		var to: Vector3 = at - _arena.player.motor.global_position
		to.y = 0.0
		if to.length() <= reach:
			break
		_bot.steer(to)
		await physics_frame
	_bot.release()
