extends RefCounted
## Runtime boundary between durable campaign IDs and transient pooled enemies.
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const WEATHERED_IRON := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const LIMIT_IRON := Color("575357")
const LIMIT_BRASS := Color("9a876c")
const WATCH := "watch_G"
const CASTER_PILOT := "pilot_C"
const CASTER_GROUPS: Array[String] = ["A1", "A2", "A4", "05a", "05c", "05e", "K"]
## Authored ordinary G groups only, across Ash Field/Causeway and Bellfoundry.
## Deliberately explicit: new encounters keep stock until their role is reviewed.
const WATCH_GROUPS: Array[String] = [
	"01a", "01b", "02a", "02b", "A2", "A3", "A4", "B2", "B3", "B4", "04a", "04b",
	"05b", "05c", "05d", "05e", "K",
]
const SCENES := {
	CASTER_PILOT: "res://game/campaign/veyr/art/ash_caster.tscn",
	WATCH: "res://game/campaign/veyr/art/ash_watch.tscn",
	"G": "res://game/enemy/grunt.tscn",
	"A": "res://game/enemy/assassin/assassin.tscn",
	"C": "res://game/enemy/caster/caster.tscn",
	"S": "res://game/campaign/veyr/logic/shield.tscn",
	"H": "res://game/campaign/veyr/logic/heavy.tscn",
	"V": "res://game/campaign/veyr/logic/boss.tscn",
}
const HAZARD := "res://game/campaign/veyr/logic/hammer_hazard.gd"
## Kinds built at map load: a first build mid-fight costs a frame hitch.
const PREWARM: Array[String] = ["A", "S", "H"]

var _arena: Node3D
var _layout: Node3D
var _run: Run
var _batch: Array[Dictionary] = []
var _frames := 0
var _reverse := false
var _leaving := false
var _hazard: Node3D
var _shield_wait := false
var _demonstrating := false
var _limit: StaticBody3D
var _scene: Dictionary[String, PackedScene] = {}
var error := ""
var boss: Node3D
var _groups: Array[String]
var _previous: Vector3
var _refused: Dictionary[String, bool] = {} # locked group id -> crossed in reverse

func _init(arena: Node3D, terrain: Node3D, state: Run) -> void:
	_arena = arena
	_layout = terrain
	_run = state
	_groups = Run.DATA.groups_on_map(state.current_map)
	_previous = arena.player.motor.global_position
	error = Run.DATA.validate()
	for id in _groups:
		if not terrain.point(id).is_finite():
			error = "Missing group marker " + id
		for actor in state.actors(id):
			if not terrain.point(actor.id).is_finite():
				error = "Missing spawn marker " + actor.id
			var kind: String = scene_key(id, actor.kind)
			if not _scene.has(kind) and ResourceLoader.exists(SCENES[kind]):
				_scene[kind] = load(SCENES[kind]) as PackedScene
	_prewarm()
	if state.current_map == 2:
		if ResourceLoader.exists(HAZARD):
			_hazard = load(HAZARD).new()
			arena.add_child(_hazard)
			_hazard.configure(arena.player, terrain.point("05b") + Vector3.FORWARD * 4.0, Vector2(3.5, 6.0))
			_hazard.demo_finished.connect(_begin_live)
		else:
			error = "Missing foundry hazard"
	if not error.is_empty():
		push_error(error)

## One local presentation for the 28 reviewed ordinary G guards. The kind and
## all other reviewed actor kinds stay unchanged except the seven reviewed local
## skeleton C bodies. Each presentation uses its own scene/pool key; keep the
## original field prewarm policy (A/S/H only).
static func scene_key(group: String, kind: String) -> String:
	if kind == "C" and group in CASTER_GROUPS:
		return CASTER_PILOT
	return WATCH if kind == "G" and group in WATCH_GROUPS else kind

## Parks as many of each PREWARM kind as the largest group on this map fields (one group is live at a time).
func _prewarm() -> void:
	for kind in PREWARM:
		var most := 0
		for id in _groups:
			most = maxi(most, Run.DATA.actor_list(id).filter(func(a: Dictionary) -> bool: return a.kind == kind).size())
		if most > 0 and _scene.has(kind):
			_arena._pool.prewarm(_scene[kind], most)

func tick(foot: Vector3) -> void:
	if not error.is_empty():
		return
	if _run.active_group.is_empty():
		_check_entry(foot)
	else:
		_check_retreat(foot)
	_previous = foot
	if _run.active_group.is_empty():
		return
	if not _demonstrating:
		_advance_batch()
	var bolts := 0
	for child in _arena.get_children():
		if child is AshCasterBolt and not child.is_queued_for_deletion():
			bolts += 1
	_arena.director.reserved_threats = bolts

func is_reverse() -> bool:
	return _reverse

func _check_entry(foot: Vector3) -> void:
	for id in _groups:
		if _run.cleared_groups.has(id):
			continue
		var backwards := foot.z > _previous.z and id.left(1) in ["A", "B"]
		var crossed := _past(id, backwards, foot) and not _past(id, backwards, _previous) \
			and _in_lane(id, backwards, foot)
		# A crossing made while locked still counts if the unlock finds the player
		# still beyond the line. A real crossing replaces the remembered one.
		if _refused.has(id) and not _holds(id, _refused[id], foot):
			_refused.erase(id)
		if not crossed:
			if not _refused.has(id):
				continue
			backwards = _refused[id]
		if _run.group_state(id, backwards) != "ready":
			_refused[id] = backwards
			continue
		for actor in _run.actors(id):
			if _scene.get(scene_key(id, actor.kind)) == null:
				error = "Missing campaign scene " + actor.kind
				push_error(error)
				return
		if _run.activate(id, backwards):
			_refused.clear()
			_begin(id, backwards)
			return

func _past(id: String, backwards: bool, foot: Vector3) -> bool:
	var threshold: Vector3 = _layout.point(id + "_reverse" if backwards else id)
	if id == "K":
		return foot.x >= threshold.x
	return foot.z >= threshold.z if backwards else foot.z <= threshold.z

func _in_lane(id: String, backwards: bool, foot: Vector3) -> bool:
	var offset: Vector3 = foot - _layout.point(id + "_reverse" if backwards else id)
	if absf(offset.y) > 3.2:
		return false
	if id == "K":
		return absf(offset.z) <= 5.0
	if id.left(1) in ["A", "B"]:
		var section: Vector4 = _layout.branch_section(id, foot.z)
		return absf(foot.x - section.x) <= 0.5 * section.w and absf(foot.y - section.y) <= 3.2
	var width := 11.0
	if id == "04a":
		width = 20.0
	return absf(offset.x) <= width

## A remembered crossing lasts while the player is still beyond that line, in lane.
## The A/B groups can be entered from either end: past the far marker the player is
## on the approach side of the other entry, so that real crossing decides instead.
func _holds(id: String, backwards: bool, foot: Vector3) -> bool:
	if id.left(1) in ["A", "B"] and not _past(id, not backwards, foot):
		return false
	return _past(id, backwards, foot) and _in_lane(id, backwards, foot)

func _begin(id: String, backwards: bool) -> void:
	_reverse = backwards
	_leaving = false
	_frames = 0
	_batch = _run.actors(id)
	_guard_far_edge(id, backwards)
	_arena.wave = _run.cleared_groups.size() + 1
	_arena.player.begin_wave()
	_arena.souls.begin_wave()
	_arena.director.reset()
	var teaching := backwards and id in ["A4", "B4"]
	_arena.director.max_attackers = 1 if teaching or id in ["01a", "01b", "A1", "B1", "05a", "05b", "05d", "06"] else 2
	if id == "05b":
		_demonstrating = true
		_hazard.start_demo()
	elif id == "05d":
		_batch.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.kind == "S" and b.kind != "S")
	elif id == "06":
		_arena.hud.flash("VARKHAN  /  STEP ASIDE ON THE RUSH  ·  BACK AWAY FROM THE SWEEP", 3.0)

## Keep the next trigger ahead of the player while combat is live. The
## approach stays open for retreat, including the reverse route from court.
func _guard_far_edge(id: String, backwards: bool) -> void:
	if id in ["K", "06"]:
		return
	var at: Vector3 = _layout.point(id if backwards else id + "_reverse")
	var width := 18.0
	if id.left(1) in ["A", "B"]:
		var section: Vector4 = _layout.branch_section(id, at.z)
		width = section.w
		at.x = section.x
		at.y = section.y
	if id in ["02b", "04a"]:
		width = 42.0
	if id == "02b":
		at.z += 0.2
	_limit = StaticBody3D.new()
	_limit.name = "EngagementLimit"
	_limit.position = at
	var barrier := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 8.0, 0.1)
	barrier.shape = shape
	barrier.position.y = 2.0
	_limit.add_child(barrier)
	_dress_limit(id, at.z, width)
	_arena.add_child(_limit)
	_arena.camera_rig.occlusion_excludes.append(_limit.get_rid())

## Rusted iron set close against the walking surface. Collision can extend
## beyond the deck at broad triggers, so use its visible cross-section here.
func _dress_limit(id: String, z: float, width: float) -> void:
	var visible_width: float = width
	if id.begins_with("01"):
		visible_width = Sections.sample(Sections.FIELD, z).w
	elif id.begins_with("02"):
		visible_width = 14.0
	elif id.begins_with("04"):
		visible_width = 18.0
	elif id in ["05a", "05b", "05c"]:
		visible_width = Sections.sample(Sections.FORGE, z).w
	elif id in ["05d", "05e"]:
		visible_width = lerpf(16.0, 6.0, clampf(inverse_lerp(-63.0, -65.0, z), 0.0, 1.0))
	var span: float = visible_width - 0.38
	var count: int = maxi(2, roundi(span / 0.96))
	var spacing: float = span / count
	var batch := Batch.new()
	batch.box(&"base", Vector3(0, 0.027, 0.0), Vector3(span, 0.024, 0.19), LIMIT_IRON.darkened(0.42))
	for i: int in count:
		var x: float = (i + 0.5) * spacing - 0.5 * span
		var scuff: float = 0.18 + 0.11 * sin(i * 2.19 + z)
		var tint: Color = LIMIT_IRON.lerp(LIMIT_BRASS, scuff)
		batch.box(&"base", Vector3(x, 0.042, 0.0), Vector3(spacing - 0.030, 0.018, 0.142), tint)
		batch.box(&"base", Vector3(x - spacing * 0.34, 0.052, 0.0),
			Vector3(0.093, 0.021, 0.19), LIMIT_BRASS.darkened(scuff))
	var material := ShaderMaterial.new()
	material.shader = WEATHERED_IRON
	material.set_shader_parameter("oxide", 0.37)
	var inlay := Node3D.new()
	inlay.name = "IronInlay"
	_limit.add_child(inlay)
	batch.commit(inlay, {&"base": material})


func _begin_live() -> void:
	if _run.active_group == "05b":
		_demonstrating = false
		_hazard.start_live()

func _advance_batch() -> void:
	if _batch.is_empty() or _shield_wait:
		return
	if _frames > 0:
		_frames -= 1
		return
	var actor: Dictionary = _batch.pop_front()
	var group := _run.active_group
	var at: Vector3 = _layout.point(actor.id)
	if _reverse:
		# Reflect the authored order so the back line does not ambush Kane on entry.
		var reflected_z: float = _layout.point(group).z + _layout.point(group + "_reverse").z - at.z
		at = _layout.encounter_spawn(actor.id, reflected_z)
	var body: Node3D = _arena._spawn_grunt(_scene[scene_key(group, actor.kind)], at)
	if body == null or not _run.register_spawn(actor.id, _run.active_attempt):
		error = "Unregistered campaign spawn " + actor.id
		push_error(error)
		return
	body.set_meta(&"veyr_actor", actor.id)
	body.set_meta(&"veyr_attempt", _run.active_attempt)
	body.set_meta(&"veyr_spawn", at)
	body.set_meta(&"veyr_ground", at.y)
	# Local A3.02 presentation trial. The original stock scene/pool is shared
	# with other authored A actors, so restore 1.0 on every other registered A.
	if actor.kind == "A" and body is AshAssassin:
		(body as AshAssassin).model.head_scale = 0.62 if actor.id == "Veyr.A3.02" else 1.0
	if body.has_meta(&"teaching_cover"):
		body.remove_meta(&"teaching_cover")
	if group in ["A1", "05a"]:
		body.set_meta(&"teaching_cover", _layout.point("pillar_a" if group == "A1" else "pillar_forge"))
	elif group == "A4" and _reverse and actor.kind == "C":
		body.set_meta(&"teaching_cover", _layout.point("pillar_a_reverse"))
	if actor.kind == "V":
		boss = body
	elif group == "05d" and actor.kind == "S":
		_shield_wait = true
		body.opening_bash_resolved.connect(_release_guards.bind(_run.active_attempt), CONNECT_ONE_SHOT)
	_frames = 0
	if group == "B2":
		_frames = 47 if _batch.size() == 2 else 23
	elif group == "05d" and actor.kind == "G":
		_frames = 19

func _release_guards(attempt: int) -> void:
	if attempt == _run.active_attempt:
		_shield_wait = false

func _check_retreat(foot: Vector3) -> void:
	var id := _run.active_group
	var origin: Vector3 = _layout.point(id)
	var delta := foot - origin
	var back: float = delta.z if not _reverse else _layout.point(id + "_reverse").z - foot.z
	if id == "K":
		back = -delta.x
	if back > 3.0 and not _leaving:
		_arena.hud.flash("LEAVING COMBAT  /  UNFINISHED GROUP WILL RESET", 1.2)
	_leaving = back > 3.0
	if back > (5.0 if id == "K" else 7.0) or absf(delta.y) > 5.0:
		retreat()

func retreat() -> void:
	if not _run.retreat():
		return
	for enemy in _arena.grunts.duplicate():
		_arena.director.unregister(enemy)
		_arena.despawn_enemy(enemy)
	boss = null
	_cleanup()

func _cleanup() -> void:
	if is_instance_valid(_limit):
		_arena.camera_rig.occlusion_excludes.erase(_limit.get_rid())
		_limit.collision_layer = 0
		_limit.queue_free()
		_limit = null
	for child in _arena.get_children():
		if child is AshCasterBolt:
			child.set_physics_process(false)
			child.queue_free()
	_arena.director.reset()
	_arena.director.reserved_threats = 0
	_batch.clear()
	_shield_wait = false
	_demonstrating = false
	if _hazard != null:
		_hazard.stop()

func note_death(body: Node) -> Dictionary:
	var actor: String = body.get_meta(&"veyr_actor", "")
	var attempt: int = body.get_meta(&"veyr_attempt", -1)
	if actor == Run.BOSS_ACTOR and (body != boss or not body.is_in_group(&"campaign_boss")):
		return {"accepted": false, "error": OK}
	var result := _run.record_death(actor, attempt)
	if result.accepted:
		if _shield_wait:
			_release_guards(attempt)
		if result.group_cleared:
			_cleanup()
	return result
