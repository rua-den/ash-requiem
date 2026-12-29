extends RefCounted
## Morthis's fights: the data table's groups turned into pooled enemies on the layout's markers, the doors that
## hold a fight, holders and their puppets, the strings Morthis raises, and everything a reset has to sweep away.
## The run decides what is allowed; this only asks it. One per arena. Nothing here is saved.

const Ground := preload("res://game/campaign/veyr/ground.gd")
## Query above the 0.9 m oblique copings; enemies still cannot step up more than 0.46 m.
const COPING_PROBE_M := 1.05
const Sound := preload("res://game/campaign/morthis/sound.gd")
const Run := preload("res://game/campaign/morthis/logic/run.gd")
const Tuning := preload("res://game/campaign/morthis/route/morthis_route_tuning.gd")
const TUNING: Tuning = preload("res://game/campaign/morthis/route/morthis_route_tuning.tres")
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const FOES := "res://game/campaign/morthis/foes/"
const BOSS_KIND := "M"
const HOLDER_KIND := "H"
const PUPPET_KINDS: Array[String] = ["g", "p"]
const BOSS_HOME := "10z_center"
## Puppets parked for the boss's strings: four, and one more for a phase change.
const SUMMON_POOL := 5
const HEIGHT_BELOW_M := 0.6
const HEIGHT_ABOVE_M := 3.0
const DOOR_HEIGHT_M := 1.8
const BOSS_DOOR_HEIGHT_M := 1.0
const GATHER_TICKS := 150.0

## Variables so a smoke can stand in for the foes and the boss.
static var scene_paths: Dictionary[String, String] = {
	"G": "res://game/enemy/grunt.tscn",
	"C": "res://game/enemy/caster/caster.tscn",
	"S": "res://game/campaign/veyr/logic/shield.tscn",
	"R": "res://game/enemy/chainbearer/chainbearer.tscn",
	"g": FOES + "puppet_grunt.tscn",
	"p": FOES + "puppet_lancer.tscn",
	"H": FOES + "holder.tscn",
}
static var boss_path := "res://game/campaign/morthis/boss/morthis.tscn"

## Morthis yields. He is subdued, not killed, so he never goes through the arena's kill path.
signal boss_down(body: Node)
signal boss_woken(body: Node)
signal boss_dropped
signal puppet_slack(body: Node)
signal puppet_cut(body: Node)
signal summoned(body: Node, tag: String)

var error := ""
var boss: Node3D
## A write failed while puppets were lying down; it is offered again by itself.
var save_failed := false
## (Vector3) -> bool: whether Kagari's zone holds that spot.
var still_query: Callable
## The rear bar closes behind both travellers. During assembly no boss or hostile puppet exists.
var gate_follower: Node3D
var _gather_ticks := 0.0
## Nodes a reset leaves alone (map dressing that happens to be a hazard class).
var kept: Array[Node] = []

var _arena: Node3D
var _layout: Node3D
var _run: Run
var _groups: Array[String]
var _scene: Dictionary[String, PackedScene] = {}
var _boss_scene: PackedScene
var _group := ""
var _queue: Array[Dictionary] = []
var _queued_wave := 0
var _wait := 0.0
## Bodies of the running attempt, dissolving ones included, so a reset leaves none behind.
var _bodies: Array[Node] = []
var _summons: Array[Node] = []
## Puppets that lay down for good: they stay on the floor until the next fight or a reset.
var _lying: Array[Node] = []
## Puppets of a fallen holder the run has not taken yet.
var _releasing: Array[Node] = []
var _retry := 0.0
var _doors: Array[Node3D] = []
var _warned := false
var _sleeper: Node3D
var _sleeper_layer := 0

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
				_load_kind(kind)
	_boss_scene = load(boss_path) as PackedScene
	if _boss_scene == null:
		error = "Missing scene " + boss_path
	if not error.is_empty():
		push_error(error)
		return
	_prewarm()
	for id: String in _groups:
		if Run.DATA.is_boss(id) and not run.cleared_groups.has(id):
			_prepare_boss()

func _load_kind(kind: String) -> void:
	_scene[kind] = load(scene_paths[kind]) as PackedScene
	if _scene[kind] == null:
		error = "Missing scene " + scene_paths[kind]

## Parks as many of each kind as the largest group on this map fields, so a fight builds nothing.
func _prewarm() -> void:
	for kind: String in _scene:
		var most := 0
		for id: String in _groups:
			most = maxi(most, Run.DATA.actor_list(id).filter(func(a: Dictionary) -> bool: return a.kind == kind).size())
		if kind == "g":
			most = maxi(most, SUMMON_POOL)
		var parked: int = _arena._pool.free_count(_scene[kind])
		if most > parked:
			_arena._pool.prewarm(_scene[kind], most - parked)

func tick(foot: Vector3, delta: float) -> void:
	if not error.is_empty():
		return
	var ticks := AshGardenClock.ticks(delta)
	if _run.active_group.is_empty():
		_check_entry(foot, ticks)
	else:
		_check_retreat(foot)
	if _run.active_group.is_empty():
		return
	_advance_spawns(ticks)
	_advance_release(ticks)
	_count_bolts()

# ---- entering and leaving ----------------------------------------------------

## True while Kane stands on the group's floor, past its entry line (toward -z, as in the Garden).
func holds(id: String, foot: Vector3) -> bool:
	var floor_box: AABB = _layout.area(id)
	var up: float = foot.y - AshPlayerAerial.STAND_HEIGHT - floor_box.position.y
	var span: Vector2 = _layout.fight_span(id, foot.z)
	return span.is_finite() and foot.x >= span.x and foot.x <= span.y and foot.z <= _layout.point(id).z \
		and foot.z >= floor_box.position.z and up > -HEIGHT_BELOW_M and up < HEIGHT_ABOVE_M

## Optional groups are started by the route's interaction, never by walking in.
func _check_entry(foot: Vector3, ticks: float) -> void:
	for id: String in _groups:
		if Run.DATA.groups[id].get("optional", false) or _run.group_state(id) != "ready" or not holds(id, foot):
			continue
		if Run.DATA.is_boss(id) and not _party_in_court(id, ticks):
			return
		if _run.activate(id):
			_begin(id)
			return
	_gather_ticks = 0.0

## Let Kagari walk through the still-open threshold. If a prior command or a
## blocked approach holds her back, regroup at a checked interior floor marker
## BEFORE creating either the door or the fight; it can never pin her outside.
func _party_in_court(id: String, ticks: float) -> bool:
	if not is_instance_valid(gate_follower):
		return true
	var box: AABB = _layout.area(id)
	var at := gate_follower.global_position
	var span: Vector2 = _layout.fight_span(id, at.z)
	if span.is_finite() and at.x > span.x and at.x < span.y and at.z < box.end.z - 0.55 and absf(at.y - box.position.y) < 0.6:
		_gather_ticks = 0.0
		return true
	_gather_ticks += ticks
	if _gather_ticks < GATHER_TICKS:
		return false
	var entry: Vector3 = _layout.point(id)
	var slot := Vector3(entry.x - 1.15, box.position.y, minf(entry.z, box.end.z - 1.2))
	var ray := PhysicsRayQueryParameters3D.create(slot + Vector3.UP * 0.6, slot - Vector3.UP * 0.6, 1)
	var floor_hit := gate_follower.get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.7:
		return false
	gate_follower.global_position = floor_hit.position
	gate_follower.reset_physics_interpolation()
	_gather_ticks = 0.0
	return true

## Starts the optional group. False when the run does not offer it.
func start_group(id: String) -> bool:
	if not _run.activate(id):
		return false
	_begin(id)
	return true

func _begin(id: String) -> void:
	_drop_lying()
	_group = id
	_queue.clear()
	_queued_wave = 0
	_wait = 0.0
	_warned = false
	save_failed = false
	_bodies.clear()
	_arena.wave = _run.cleared_groups.size() + 1
	_arena.player.begin_wave()
	_arena.souls.begin_wave()
	_arena.director.reset()
	_arena.director.max_attackers = int(Run.DATA.groups[id].get("attackers", 2))
	_close_doors(id)

func _check_retreat(foot: Vector3) -> void:
	var floor_box: AABB = _layout.area(_group)
	var up: float = foot.y - AshPlayerAerial.STAND_HEIGHT - floor_box.position.y
	var back := 0.0
	if Run.DATA.groups[_group].get("optional", false):
		# A side pocket has no line to walk back over: leaving its floor behind is the retreat.
		back = Vector2(foot.x - clampf(foot.x, floor_box.position.x, floor_box.end.x),
			foot.z - clampf(foot.z, floor_box.position.z, floor_box.end.z)).length()
	elif not Run.DATA.is_boss(_group):  # the boss room is shut behind Kane
		back = foot.z - _layout.point(_group).z
	if back > TUNING.retreat_warn_m and not _warned:
		_arena.hud.flash("LEAVING COMBAT  /  UNFINISHED GROUP WILL RESET", 1.2)
	_warned = back > TUNING.retreat_warn_m
	if back > TUNING.retreat_m or absf(up) > TUNING.retreat_height_m:
		retreat()

func retreat() -> void:
	if _run.retreat():
		clear()

## Every enemy, shot and door of the fight, gone. Safe to call with no fight running.
func clear() -> void:
	for enemy: Node in _arena.grunts.duplicate():
		enemy.set_physics_process(true)  # one held back for a failed write goes home working
		_arena.director.unregister(enemy)
		if enemy == boss:
			continue
		_arena.despawn_enemy(enemy)
	for body: Node in _bodies + _summons:
		if is_instance_valid(body) and body != boss and (body as Node3D).visible:
			body.set_physics_process(true)
			_arena.despawn_enemy(body)
	_bodies.clear()
	_summons.clear()
	_drop_lying()
	_drop_boss()
	_end_fight()

## What a finished fight leaves behind: the dead dissolve on their own, the rest goes now.
func _end_fight() -> void:
	_group = ""
	_queue.clear()
	_queued_wave = 0
	_releasing.clear()
	save_failed = false
	_open_doors()
	for child: Node in _arena.get_children():
		if kept.has(child):
			continue
		if child is AshCasterBolt:
			child.set_physics_process(false)
			child.queue_free()
		elif child is AshGardenArrow:
			(child as AshGardenArrow).clear()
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
		error = "Unregistered Morthis spawn " + actor.id
		push_error(error)
		return
	body.set_meta(&"morthis_actor", actor.id)
	body.set_meta(&"morthis_attempt", _run.active_attempt)
	body.set_meta(&"morthis_spawn", at)
	body.set_meta(&"veyr_ground", at.y)
	body.set_meta(Ground.PROBE_HEIGHT, COPING_PROBE_M)
	body.remove_meta(&"morthis_summon")  # a pooled body keeps its metadata
	body.remove_meta(&"morthis_holder")
	_bodies.append(body)
	if actor.kind in PUPPET_KINDS:
		_string_puppet(body)
	body.set_meta(&"morthis_kind", actor.kind)
	_link_holder()
	if actor.wave > 1:
		AshBurst.spawn(_arena, at)

## `uncuttable`: his comrade's string, which no cut from below ends. A pooled body keeps the last value, so always set.
func _string_puppet(body: Node, uncuttable := false) -> void:
	body.set(&"still_query", still_query)
	body.set(&"uncuttable", uncuttable)
	for pair: Array in [[&"went_slack", _on_slack], [&"cut", _on_cut]]:
		if body.has_signal(pair[0]) and not body.is_connected(pair[0], pair[1]):
			body.connect(pair[0], pair[1])

func _on_slack(body: Node) -> void:
	puppet_slack.emit(body)

func _on_cut(body: Node) -> void:
	Sound.play("thread_cut")
	puppet_cut.emit(body)

## The standing holder of the group takes every puppet that has none yet.
func _link_holder() -> void:
	var holder: Node
	for body: Node in _bodies:
		if body.get_meta(&"morthis_kind", "") == HOLDER_KIND and _arena.grunts.has(body) and not body.is_dead():
			holder = body
	if holder == null:
		return
	for body: Node in _bodies:
		if body.get_meta(&"morthis_kind", "") in PUPPET_KINDS and not body.has_meta(&"morthis_holder") \
				and _arena.grunts.has(body):
			body.set_meta(&"morthis_holder", holder)
			body.call(&"set_holder", holder)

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

# ---- a holder falls ------------------------------------------------------------

## Its puppets lie down for good: the run takes each as dead with no soul, and no kill is counted.
func _advance_release(ticks: float) -> void:
	if _releasing.is_empty():
		return
	_retry -= ticks
	if _retry > 0.0:
		return
	for body: Node in _releasing.duplicate():
		if not is_instance_valid(body) or not _arena.grunts.has(body):
			_releasing.erase(body)
			continue
		var result := _run.record_death(body.get_meta(&"morthis_actor", ""), body.get_meta(&"morthis_attempt", -1), true)
		if not result.accepted:
			save_failed = result.error != OK
			_retry = TUNING.save_retry_ticks
			return
		save_failed = false
		_releasing.erase(body)
		_let_go(body)
		if result.group_cleared:
			_end_fight()
			return

func _let_go(body: Node) -> void:
	if _arena.selector != null:
		_arena.selector.note_target_defeated(int(body.get("stable_id")))
	_arena.director.unregister(body)
	_arena.grunts.erase(body)  # before let_go, so a `died` from it is not a kill
	_arena._refresh_candidates()
	_bodies.erase(body)
	_summons.erase(body)
	_lying.append(body)
	body.call(&"let_go")

func _drop_lying() -> void:
	for body: Node in _lying:
		if is_instance_valid(body) and (body as Node3D).visible and not _arena.grunts.has(body):
			body.set_physics_process(true)
			_arena.despawn_enemy(body)
	_lying.clear()

# ---- the boss ----------------------------------------------------------------
# Morthis is spawned here and nowhere else: built at map load, woken when the fight starts, freed on a retreat so
# the next attempt gets a fresh one.

func _prepare_boss() -> void:
	_sleeper = _boss_scene.instantiate() as Node3D
	var center: Vector3 = _layout.point(BOSS_HOME)
	_sleeper.call(&"setup", _arena.player, _arena.director, _arena._roster.next_id, 0.0, center)
	_arena._roster.next_id += 1
	_sleeper.position = center
	_arena.add_child(_sleeper)
	_sleeper_layer = (_sleeper.get("hurtbox") as Hurtbox).collision_layer
	AshEnemyLifecycle.park(_sleeper, _sleeper.get("hurtbox"))

func _wake_boss(at: Vector3) -> Node3D:
	if _sleeper == null:
		_prepare_boss()
	boss = _sleeper
	_sleeper = null
	AshEnemyLifecycle.unpark(boss, at)
	var hurtbox: Hurtbox = boss.get("hurtbox")
	hurtbox.enabled = true
	hurtbox.collision_layer = _sleeper_layer
	hurtbox.monitorable = true
	boss.set_meta(&"veyr_ground", at.y)
	boss.rotation.y = PI  # facing Kane's way in
	var spots: Array[Vector3] = []
	for i in 4:
		var spot: Vector3 = _layout.point("10z_string_%d" % (i + 1))
		if spot.is_finite():
			spots.append(spot)
	boss.set(&"string_spots", spots)
	boss.set(&"court_rim", _layout.court_rim())
	boss.set(&"extra_strings", 0 if _run.cleared_groups.has("W") else 2)
	boss.connect(&"subdued", func(body: Node) -> void: boss_down.emit(body))
	boss.connect(&"wants_string", _on_wants_string)
	_arena.logger.bind_enemy(boss)
	_arena._style_wiring.bind_enemy(boss)
	_arena.grunts.append(boss)
	_arena._refresh_candidates()
	boss_woken.emit(boss)
	boss.call(&"begin")
	return boss

func _on_wants_string(at: Vector3, kind: String, tag: String) -> void:
	var puppet := "p" if kind == "p" or kind.contains("lancer") else "g"
	if not _scene.has(puppet):
		_load_kind(puppet)
	var body: Node3D = _arena._spawn_grunt(_scene[puppet], at)
	for key: StringName in [&"morthis_actor", &"morthis_attempt", &"morthis_holder"]:
		body.remove_meta(key)
	body.set_meta(&"morthis_summon", tag)
	body.set_meta(&"morthis_kind", puppet)
	body.set_meta(&"morthis_spawn", at)
	body.set_meta(&"veyr_ground", at.y)
	body.set_meta(Ground.PROBE_HEIGHT, COPING_PROBE_M)
	_string_puppet(body, tag.contains("0730"))
	_summons.append(body)
	AshBurst.spawn(_arena, at)
	boss.call(&"string_raised", body)
	summoned.emit(body, tag)

## Every string still up is let go. Called before the run is told the boss is down.
func release_summons() -> void:
	for body: Node in _summons.duplicate():
		if is_instance_valid(body) and _arena.grunts.has(body):
			_let_go(body)
	_summons.clear()

func _drop_boss() -> void:
	if is_instance_valid(boss):
		boss.set_physics_process(true)
		_arena.grunts.erase(boss)
		_arena._refresh_candidates()
		boss.queue_free()
		boss_dropped.emit()
	boss = null

# ---- doors -------------------------------------------------------------------

## Shut the way on, so a fight cannot be run past; the way back stays open, except into the boss room.
func _close_doors(id: String) -> void:
	var floor_box: AABB = _layout.area(id)
	if Run.DATA.groups[id].get("optional", false):
		return  # a dead end: nothing lies beyond it
	var boss_gate: bool = Run.DATA.is_boss(id)
	var lip: Vector2 = _layout.gate_span(id, not boss_gate)
	var z: float = floor_box.end.z if boss_gate else floor_box.position.z
	var at := Vector3((lip.x + lip.y) * 0.5, floor_box.position.y, z)
	_add_door(id, at, lip.y - lip.x, BOSS_DOOR_HEIGHT_M if boss_gate else DOOR_HEIGHT_M)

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

## A bolt in flight is an attack turn, and so is Morthis's own attack, from before its warning: a puppet that
## saw the turn free while he waited for it would start a swing and keep him waiting.
func _count_bolts() -> void:
	var bolts := 0
	for child: Node in _arena.get_children():
		if child is AshCasterBolt and not child.is_queued_for_deletion() and not AshGardenStillZone.is_held(child):
			bolts += 1
	if is_instance_valid(boss) and (String(boss.call(&"get_state_label")).begins_with("tell")
			or (boss.has_method(&"holds_turn") and bool(boss.call(&"holds_turn")))):
		bolts += 1
	_arena.director.reserved_threats = bolts

# ---- deaths ------------------------------------------------------------------

## The run's answer. On a write error nothing changed: offer the same body again. A string Morthis raised is
## answered here alone: no save and no soul.
func note_death(body: Node) -> Dictionary:
	if body.has_meta(&"morthis_summon"):
		_summons.erase(body)
		return {"accepted": true, "soul_awarded": false, "group_cleared": false, "boss_subdued": false, "error": OK}
	var result := _run.record_death(body.get_meta(&"morthis_actor", ""), body.get_meta(&"morthis_attempt", -1),
		body.has_meta(AshBurster.SELF_BURST))
	if not result.accepted:
		return result
	if result.group_cleared:
		_end_fight()
	elif body.get_meta(&"morthis_kind", "") == HOLDER_KIND:
		for puppet: Node in _bodies:
			if puppet.has_meta(&"morthis_holder") and puppet.get_meta(&"morthis_holder") == body and _arena.grunts.has(puppet):
				_releasing.append(puppet)
		_retry = 0.0
	return result
