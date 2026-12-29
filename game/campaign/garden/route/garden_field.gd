extends RefCounted
## The Garden's fights: the data table's groups turned into pooled enemies on the layout's markers, the doors that
## hold a fight, still zones and everything a reset has to sweep away. The run decides what is allowed; this only
## asks it. One per arena. Nothing here is saved.

const Run := preload("res://game/campaign/garden/logic/run.gd")
const Tuning := preload("res://game/campaign/garden/route/garden_route_tuning.gd")
const TUNING: Tuning = preload("res://game/campaign/garden/route/garden_route_tuning.tres")
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const ZONE := preload("res://game/campaign/garden/rules/still_zone.tres")
const SCENES := {
	"G": "res://game/enemy/grunt.tscn",
	"C": "res://game/enemy/caster/caster.tscn",
	"A": "res://game/enemy/assassin/assassin.tscn",
	"S": "res://game/campaign/veyr/logic/shield.tscn",
	"P": "res://game/enemy/lancer/lancer.tscn",
	"X": "res://game/enemy/burster/burster.tscn",
	"R": "res://game/enemy/chainbearer/chainbearer.tscn",
}
const BOSS_KIND := "K"
const KAGARI := preload("res://game/campaign/garden/boss/kagari_demon.tscn")
## Marker the boss's floor is measured around (her still zone opens toward it).
const BOSS_HOME := "09_center"
const HEIGHT_BELOW_M := 0.6
const HEIGHT_ABOVE_M := 3.0
const DOOR_HEIGHT_M := 1.8
const BOSS_DOOR_HEIGHT_M := 1.0

## Kagari is down. She is subdued, not killed, so she never goes through the arena's kill path.
signal boss_down(body: Node)

var error := ""
var boss: AshGardenKagari

var _arena: Node3D
var _layout: Node3D
var _run: Run
var _groups: Array[String]
var _scene: Dictionary[String, PackedScene] = {}
var _group := ""
var _queue: Array[Dictionary] = []
var _queued_wave := 0
var _wait := 0.0
## Bodies of the running attempt, dissolving ones included, so a reset leaves none behind.
var _bodies: Array[Node] = []
var _doors: Array[Node3D] = []
var _zone: AshGardenStillZone
var _zone_left := 0.0
var _warned := false
var _sleeper: AshGardenKagari
var _sleeper_layer := 0
## Nodes a reset leaves alone (map dressing that happens to be a Garden hazard class).
var kept: Array[Node] = []

func _init(arena: Node3D, layout: Node3D, run: Run) -> void:
	_arena = arena
	_layout = layout
	_run = run
	_groups = Run.DATA.groups_on_map(run.current_map)
	error = Run.DATA.validate()
	for id: String in _groups:
		if not layout.point(id).is_finite() or not layout.area(id).has_surface():
			error = "Missing group floor " + id
		for actor: Dictionary in run.actors(id):
			if not layout.point(actor.id).is_finite():
				error = "Missing spawn marker " + actor.id
			var kind: String = actor.kind
			if kind != BOSS_KIND and not _scene.has(kind):
				_scene[kind] = load(SCENES[kind]) as PackedScene
	if not error.is_empty():
		push_error(error)
		return
	_prewarm()
	for id: String in _groups:
		if Run.DATA.is_boss(id) and not run.cleared_groups.has(id):
			_prepare_boss()

## Parks as many of each kind as the largest group on this map fields, so a fight builds nothing.
func _prewarm() -> void:
	for kind: String in _scene:
		var most := 0
		for id: String in _groups:
			most = maxi(most, Run.DATA.actor_list(id).filter(func(a: Dictionary) -> bool: return a.kind == kind).size())
		var parked: int = _arena._pool.free_count(_scene[kind])
		if most > parked:
			_arena._pool.prewarm(_scene[kind], most - parked)

func tick(foot: Vector3, delta: float) -> void:
	if not error.is_empty():
		return
	var ticks := AshGardenClock.ticks(delta)
	if _run.active_group.is_empty():
		_check_entry(foot)
	else:
		_check_retreat(foot)
	if _run.active_group.is_empty():
		return
	_advance_spawns(ticks)
	_advance_zone(ticks)
	_count_bolts()

# ---- entering and leaving ----------------------------------------------------

## True while Kane stands on the group's floor, past its entry line. By area, not by z: the ledge overlaps the road
## in z, and the two branches share theirs.
func holds(id: String, foot: Vector3) -> bool:
	var floor_box: AABB = _layout.area(id)
	var up: float = foot.y - AshPlayerAerial.STAND_HEIGHT - floor_box.position.y
	var cross_section: Vector3 = _layout.fight_section(id, foot.z)
	return foot.x >= cross_section.x and foot.x <= cross_section.y and foot.z <= _layout.point(id).z \
		and foot.z >= floor_box.position.z and up > -HEIGHT_BELOW_M and up < HEIGHT_ABOVE_M

func _check_entry(foot: Vector3) -> void:
	for id: String in _groups:
		if _run.group_state(id) == "ready" and holds(id, foot) and _run.activate(id):
			_begin(id)
			return

func _begin(id: String) -> void:
	_group = id
	_queue.clear()
	_queued_wave = 0
	_wait = 0.0
	_warned = false
	_bodies.clear()
	_arena.wave = _run.cleared_groups.size() + 1
	_arena.player.begin_wave()
	_arena.souls.begin_wave()
	_arena.director.reset()
	_arena.director.max_attackers = int(Run.DATA.groups[id].get("attackers", 2))
	_zone_left = 0.0 if id == TUNING.teaching_group else TUNING.zone_delay_ticks
	_close_doors(id)

func _check_retreat(foot: Vector3) -> void:
	var floor_box: AABB = _layout.area(_group)
	var up: float = foot.y - AshPlayerAerial.STAND_HEIGHT - floor_box.position.y
	# The boss room is shut behind Kane: only a fall out of it, or a retry, ends that fight early.
	var back: float = 0.0 if Run.DATA.is_boss(_group) else foot.z - _layout.point(_group).z
	if back > TUNING.retreat_warn_m and not _warned:
		_arena.hud.flash("LEAVING COMBAT  /  UNFINISHED GROUP WILL RESET", 1.2)
	_warned = back > TUNING.retreat_warn_m
	if back > TUNING.retreat_m or absf(up) > TUNING.retreat_height_m:
		retreat()

func retreat() -> void:
	if _run.retreat():
		clear()

## Every enemy, shot, fan, zone and door of the fight, gone. Safe to call with no fight running.
func clear() -> void:
	for enemy: Node in _arena.grunts.duplicate():
		enemy.set_physics_process(true)  # one held back for a failed write goes home working
		_arena.director.unregister(enemy)
		if enemy == boss:
			continue
		_arena.despawn_enemy(enemy)
	for body: Node in _bodies:
		if is_instance_valid(body) and body != boss and (body as Node3D).visible:
			body.set_physics_process(true)
			_arena.despawn_enemy(body)
	_bodies.clear()
	_drop_boss()
	_end_fight()

## What a finished fight leaves behind: the dead dissolve on their own, the rest goes now.
func _end_fight() -> void:
	_group = ""
	_queue.clear()
	_queued_wave = 0
	_open_doors()
	for child: Node in _arena.get_children():
		if kept.has(child):
			continue
		if child is AshCasterBolt:
			child.set_physics_process(false)
			child.queue_free()
		elif child is AshGardenStillZone:
			(child as AshGardenStillZone).clear()
		elif child is AshGardenArrow:
			(child as AshGardenArrow).clear()
		elif child is AshGardenLowArc:
			(child as AshGardenLowArc).cancel()
	_zone = null
	for lane: Node in _arena.get_tree().get_nodes_in_group(&"garden_lane_previews"):
		lane.queue_free()
	_arena.director.reset()
	_arena.director.reserved_threats = 0

# ---- spawning ----------------------------------------------------------------

func _advance_spawns(ticks: float) -> void:
	var wave := _run.active_wave()
	if wave > _queued_wave:
		_queued_wave = wave
		_queue = _run.actors(_group).filter(func(a: Dictionary) -> bool: return a.wave == wave)
		_wait = 0.0 if wave == 1 else TUNING.wave_delay_ticks
	if _queue.is_empty():
		return
	if _wait > 0.0:
		_wait -= ticks
		return
	var actor: Dictionary = _queue.pop_front()
	var at: Vector3 = _layout.point(actor.id)
	if actor.wave > 1:
		at = _clear_of_kane(at)
	var body: Node3D = _wake_boss(at) if actor.kind == BOSS_KIND else _arena._spawn_grunt(_scene[actor.kind], at)
	if body == null or not _run.register_spawn(actor.id, _run.active_attempt):
		error = "Unregistered Garden spawn " + actor.id
		push_error(error)
		return
	if TUNING.first_attack_forced.get(_group, "") == actor.kind:
		body.set(&"first_attack_forced", true)  # after the pool's reset, which clears it
	body.set_meta(&"garden_actor", actor.id)
	body.set_meta(&"garden_attempt", _run.active_attempt)
	body.set_meta(&"garden_spawn", at)
	body.set_meta(&"veyr_ground", at.y)
	_bodies.append(body)
	if actor.wave > 1:
		AshBurst.spawn(_arena, at)

func _clear_of_kane(at: Vector3) -> Vector3:
	var kane: Vector3 = _arena.player.motor.global_position
	if Vector2(at.x - kane.x, at.z - kane.z).length() >= TUNING.spawn_clearance_m:
		return at
	var best := at
	for actor: Dictionary in _run.actors(_group):
		var other: Vector3 = _layout.point(actor.id)
		if Vector2(other.x - kane.x, other.z - kane.z).length() > Vector2(best.x - kane.x, best.z - kane.z).length():
			best = other
	return best

# ---- the boss ----------------------------------------------------------------
# Kagari is spawned here and nowhere else: built at map load (her model is heavy), woken when the fight starts,
# freed on a retreat so the next attempt gets a fresh one.

func _prepare_boss() -> void:
	_sleeper = KAGARI.instantiate() as AshGardenKagari
	_sleeper.setup(_arena.player, null, _arena._roster.next_id, 0.0, _layout.point(BOSS_HOME))
	_arena._roster.next_id += 1
	_sleeper.position = _layout.point(BOSS_HOME)
	_arena.add_child(_sleeper)
	_sleeper_layer = _sleeper.hurtbox.collision_layer
	AshEnemyLifecycle.park(_sleeper, _sleeper.hurtbox)

func _wake_boss(at: Vector3) -> Node3D:
	if _sleeper == null:
		_prepare_boss()
	boss = _sleeper
	_sleeper = null
	AshEnemyLifecycle.unpark(boss, at)
	boss.hurtbox.enabled = true
	boss.hurtbox.collision_layer = _sleeper_layer
	boss.hurtbox.monitorable = true
	boss.set_meta(&"veyr_ground", at.y)
	boss.rotation.y = PI  # facing Kane's way in
	boss.subdued.connect(func(body: AshGardenKagari) -> void: boss_down.emit(body))
	_arena.logger.bind_enemy(boss)
	_arena._style_wiring.bind_enemy(boss)
	_arena.grunts.append(boss)
	_arena._refresh_candidates()
	boss.begin()
	return boss

func _drop_boss() -> void:
	if is_instance_valid(boss):
		boss.set_physics_process(true)
		_arena.grunts.erase(boss)
		_arena._refresh_candidates()
		boss.queue_free()  # freeing her clears her arc, arrows and zone
	boss = null

# ---- doors -------------------------------------------------------------------

## Shut the way on, so a fight cannot be run past; the way back stays open, except into the boss room.
func _close_doors(id: String) -> void:
	var floor_box: AABB = _layout.area(id)
	var door_z := floor_box.end.z if Run.DATA.is_boss(id) else floor_box.position.z
	var span: Vector3 = _layout.fight_section(id, door_z)
	var center := Vector3((span.x + span.y) * 0.5, span.z, door_z)
	if Run.DATA.is_boss(id):
		_add_door(id, center, span.y - span.x, BOSS_DOOR_HEIGHT_M)
		return
	if Run.DATA.groups[id].get("optional", false):
		return  # a dead end: nothing lies beyond it
	var east: float = TUNING.door_extra_east.get(id, 0.0)
	_add_door(id, Vector3(center.x + east * 0.5, floor_box.position.y, floor_box.position.z), span.y - span.x + east, DOOR_HEIGHT_M)

func _add_door(id: String, at: Vector3, width: float, height: float) -> void:
	var door: StaticBody3D = Bars.make(_layout, "FightDoor_" + id, at, width, height)
	door.set_closed(true)
	_arena.camera_rig.occlusion_excludes.append(door.get_rid())
	_doors.append(door)

func _open_doors() -> void:
	for door: Node3D in _doors:
		if is_instance_valid(door):
			_arena.camera_rig.occlusion_excludes.erase((door as StaticBody3D).get_rid())
			(door as StaticBody3D).collision_layer = 0
			door.queue_free()
	_doors.clear()

func doors() -> Array[Node3D]:
	return _doors

# ---- still zones and shots ---------------------------------------------------

func _advance_zone(ticks: float) -> void:
	if not Run.DATA.groups[_group].get("zone", false):
		return
	if is_instance_valid(_zone) and _zone.phase != AshGardenStillZone.Phase.DONE:
		return
	_zone_left -= ticks
	if _zone_left > 0.0:
		return
	var spot: Vector2 = TUNING.zone_spots[_group]
	_zone = AshGardenStillZone.spawn(_arena, ZONE, Vector3(spot.x, _layout.area(_group).position.y, spot.y))
	_zone.enemy_provider = _living
	_zone_left = TUNING.zone_gap_ticks

## Ordinary enemies only: the boss keeps her own time, and Kane is never in this list.
func _living() -> Array:
	return _arena.grunts.filter(func(e: Node) -> bool: return is_instance_valid(e) and e != boss and not e.is_dead())

## A bolt in flight is an attack turn; one hanging at a still rim is not.
func _count_bolts() -> void:
	var bolts := 0
	for child: Node in _arena.get_children():
		if child is AshCasterBolt and not child.is_queued_for_deletion() and not AshGardenStillZone.is_held(child):
			bolts += 1
	_arena.director.reserved_threats = bolts

# ---- deaths ------------------------------------------------------------------

## The run's answer. On a write error nothing changed: offer the same body again.
func note_death(body: Node) -> Dictionary:
	var result := _run.record_death(body.get_meta(&"garden_actor", ""), body.get_meta(&"garden_attempt", -1),
		body.has_meta(AshBurster.SELF_BURST))
	if result.accepted and result.group_cleared:
		_end_fight()
	return result
