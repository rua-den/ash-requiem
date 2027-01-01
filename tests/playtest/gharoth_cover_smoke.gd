extends SmokeBase
## The supply road's cover (gharoth/leg/go_round.gd): a body straight across the abandoned cart or the fallen trunk
## from Kane comes round it instead of standing against it. Kane is held still and healed; real map, real bodies.

const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Road := preload("res://game/campaign/gharoth/leg/supply_road.gd")
const Run := preload("res://game/campaign/gharoth/logic/run.gd")
const MAP := preload("res://game/campaign/gharoth/route/grove.tscn")
## Ticks a body has to get round: about twice the longest walk here.
const LIMIT := 600

var arena: Node3D
var route: Route
var path: String

func _run() -> void:
	IsolatedUserConfig.begin("gharoth_cover")
	InputSettings.reset_to_defaults()
	var old_path := GharothChapter.save_path
	path = "user://gharoth-cover-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	GharothChapter.save_path = path
	# [step, cover, Kane, where the step's bodies stand (x offsets apart)]
	await _case(1, Road.CART_COVER, Vector3(-2.6, 0, 35.2), Vector3(-2.6, 0, 28.6), "cart, end on")
	await _case(1, Road.CART_COVER, Vector3(0.3, 0, 32.0), Vector3(-5.6, 0, 32.0), "cart, side on")
	await _case(2, Road.TRUNK_COVER, Vector3(2.4, 0, 16.2), Vector3(2.4, 0, 11.4), "trunk, close behind")
	await _case(2, Road.TRUNK_COVER, Vector3(2.4, 0, 18.5), Vector3(2.4, 0, 9.5), "trunk, at lunge range")
	GharothChapter.reset()
	GharothChapter.save_path = old_path
	_remove(path)
	IsolatedUserConfig.end()
	_finish("GHAROTH_COVER_SMOKE")

func _case(step: int, cover: Array, kane: Vector3, behind: Vector3, label: String) -> void:
	_remove(path)
	var run := Run.new(path)
	_check(run.start_new() and run.accept_leg(0) and (step == 1 or run.accept_leg(1)), "fixture: " + label)
	GharothChapter.run = run
	PlaytestSession.fixed_seed = 19
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	CampaignBook.chapter = GharothChapter.ID
	arena = MAP.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(16)
	route = arena._campaign_route as Route
	_place_kane(kane)
	await _frames(2)
	var bodies: Array = route.leg.foes()
	_check(bodies.size() >= 2, "%s: the step's watch is up (%d)" % [label, bodies.size()])
	var aside := [0.0, -0.9, 0.9]
	for i: int in bodies.size():
		var body: Node3D = bodies[i]
		body.global_position = behind + Vector3(aside[i], 0, 0)
		body.reset_physics_interpolation()
	var box := AABB(cover[0] - cover[1] * 0.5, cover[1])
	var waiting: Array = bodies.duplicate()
	var took: Array[String] = []
	var inside := 0
	for tick: int in LIMIT:
		_place_kane(kane)
		arena.player.health = arena.player.max_health
		await physics_frame
		for body: Node3D in waiting.duplicate():
			if not is_instance_valid(body) or not body.alive:
				waiting.erase(body)
				continue
			var at := Vector3(body.global_position.x, cover[0].y, body.global_position.z)
			inside += int(box.has_point(at))
			var goal := Vector3(kane.x, cover[0].y, kane.z)
			if box.intersects_segment(at, goal) == null and at.distance_to(goal) < 4.0:
				waiting.erase(body)
				took.append("%.1fs" % (tick / 60.0))
		if waiting.is_empty():
			break
	var left: Array = waiting.map(func(body: Node3D) -> String:
		return "%s at %s" % [body.get_script().resource_path.get_file(), body.global_position.snapped(Vector3.ONE * 0.1)])
	_check(waiting.is_empty(), "%s: every body comes round, left behind %s" % [label, str(left)])
	_check(inside == 0, "%s: none walks through the cover (%d)" % [label, inside])
	print("GHAROTH_COVER ", label, " ", took)
	arena.queue_free()
	await _frames(4)
	GharothChapter.reset()
	GharothChapter.save_path = path

func _place_kane(at: Vector3) -> void:
	var motor: CharacterBody3D = arena.player.motor
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _remove(file: String) -> void:
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
