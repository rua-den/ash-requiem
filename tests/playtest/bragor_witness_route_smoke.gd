extends SmokeBase
## Isolated completed-room fixture; all movement and interaction after spawn are
## real inputs to the live Foundry. The optional tray cannot write a mark or gate.
const Route := preload("res://game/campaign/bragor/route/foundry_route.gd")
const Witness := preload("res://game/campaign/bragor/art/forge_witness.gd")
const Story := preload("res://game/campaign/bragor/story/bragor_story.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const PackedArena := preload("res://game/playtest/playtest_arena.tscn")
const TRAY := Vector3(-5.95,0,-31.25)
const APPROACH := Vector3(-2.2,0,-31.45)
var arena: Node3D
var route: Route
var bot: Bot
var lines: Array[String] = []
var path: String
var old_path: String

func _run() -> void:
	IsolatedUserConfig.begin("bragor_witness_route")
	InputSettings.reset_to_defaults()
	path = "user://bragor-witness-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	old_path = BragorChapter.save_path
	BragorChapter.save_path = path
	var fixture := BragorChapter.Run.new(path)
	_check(fixture.start_new(),"isolated Foundry record")
	for room: int in BragorChapter.Run.ACTORS.size():
		var ids: Array = BragorChapter.Run.ACTORS[room]
		for i: int in ids.size():
			_check(fixture.accept_actor(room,ids[i],i==ids.size()-1),"completed-room credit fixture: " + String(ids[i]))
	var original: String = FileAccess.get_sha256(path)
	var before: Dictionary = fixture._snapshot()
	_button(true)
	await _open(fixture)
	_check(route.run.rooms==2 and route.run.credited.size()==4 and not route.run.mark_seen and route.layout.has_node("ForgeWitness") and not route._witness_read,"room2 fixture starts original checkpoint with one visible tray and no mark or read")
	await _walk(TRAY,0.14,180)
	_check(Witness.near(arena.player.motor.global_position) and arena.player.motor.is_on_floor() and arena.player.motor.global_position.distance_to(Route.Floor.ANVIL)>=Route.REACH,"real west approach reaches the tray outside original anvil reach")
	_check(not route._witness_read and FileAccess.get_sha256(path)==original,"held G through scene entry and approach never reads")
	_button(false)
	await _frames(4)
	_check(route._witness_offered(arena.player.motor.global_position) and route._objective.text.contains(AshCampaignInteract.label()) and route._objective.text.contains("quench tray"),"quiet ground-level tray shows actual mapped interaction")
	# Jump is a separate input; even a fresh Interact in midair cannot read.
	_physical(KEY_SPACE,true)
	await _frames(7)
	_physical(KEY_SPACE,false)
	_check(not arena.player.motor.is_on_floor(),"actual Jump leaves floor by the tray")
	await _tap_world()
	_check(not route._witness_read and FileAccess.get_sha256(path)==original,"airborne fresh G cannot read or record")
	await _frames(65)
	var hp: float = arena.player.health
	var kills: int = arena.kills
	var wave: int = arena.wave
	var gained: float = arena.style_meter.totals.gained
	_check(arena.player.motor.is_on_floor() and route._witness_offered(arena.player.motor.global_position),"standing in genuine quiet reach restores the offer")
	await _tap_world()
	_check(route._witness_read and _spoken()==1 and route.subs.pending()==1,"fresh local ground-level read speaks first witness line once")
	_check(FileAccess.get_sha256(path)==original and route.run._snapshot()==before and arena.player.health==hp and arena.kills==kills and arena.wave==wave and arena.style_meter.totals.gained==gained and route._active==-1 and not is_instance_valid(route.boss),"read mutates no save, health, kills, wave, style gain or active encounter")
	await _tap_world()
	_check(not route._witness_offered(arena.player.motor.global_position) and _spoken()==1 and route.subs.pending()==1,"repeat fresh G cannot duplicate the local beat")
	await _frames(320)
	_check(_spoken()==2 and route.subs.pending()==0 and FileAccess.get_sha256(path)==original,"both real witness lines complete without a store write")
	await _close()

	# Reading is scene-local: the same pre-mark save permits another deliberate
	# read after restarting, but one held edge cannot also inspect the anvil.
	var cold := BragorChapter.Run.new(path)
	_check(cold.load_save()==OK and cold._snapshot()==before,"cold pre-mark save contains no optional flag")
	await _open(cold)
	await _walk(TRAY,0.14,180)
	_check(route._witness_offered(arena.player.motor.global_position) and not route._witness_read and _spoken()==0,"cold pre-mark checkpoint permits a new local reading but never auto-reads")
	_button(true)
	await _frames(3)
	_check(route._witness_read and _spoken()==1 and route.subs.pending()==1,"fresh second-scene read begins optional words")
	await _walk(APPROACH,0.18,120)
	_check(arena.player.motor.global_position.distance_to(Route.Floor.ANVIL)<Route.REACH and route._anvil_label.visible and route.subs.pending()==1,"walk reaches mandatory anvil while optional line remains queued")
	_check(not route.run.mark_seen and FileAccess.get_sha256(path)==original,"same held tray edge never records the mandatory mark")
	_button(false)
	await _frames(3)
	await _tap_world()
	_check(route.run.mark_seen and not route.run.seal and FileAccess.get_sha256(path)!=original,"distinct fresh G commits only the original mandatory mark")
	_check(not route._witness_dialogue and route.subs.line()==String(Story.lines(&"anvil")[0].text) and route.subs.pending()==1,"accepted mandatory mark replaces only unfinished optional bark")
	var marked: String = FileAccess.get_sha256(path)
	await _close()

	# With mark already recorded, the ordinary route remains available but
	# no longer offers the optional pre-mark conversation, even on a fresh scene.
	var saved := BragorChapter.Run.new(path)
	_check(saved.load_save()==OK and saved.mark_seen and not saved.seal,"cold original mandatory mark survives, without optional state")
	await _open(saved)
	await _walk(TRAY,0.14,180)
	_check(Witness.near(arena.player.motor.global_position) and not route._witness_offered(arena.player.motor.global_position) and not route._objective.text.contains("quench tray"),"post-mark proximity displays only ordinary onward objective")
	await _tap_world()
	_check(not route._witness_read and _spoken()==0 and FileAccess.get_sha256(path)==marked,"fresh G cannot read optional witness after actual mark")
	await _walk(Vector3(0,0,-33.5),0.22,170)
	await _walk(Vector3(0,0,-39.6),0.22,170)
	_check(is_instance_valid(route.boss) and route._active==2 and not route.boss.yielded and route.boss.plates_left==3,"real crossing activates Bragor at existing threshold with ordinary armor")
	await _walk(Vector3(0,0,-33.5),0.22,170)
	await _walk(TRAY,0.14,180)
	_check(Witness.near(arena.player.motor.global_position) and route._active==2 and not route._witness_offered(arena.player.motor.global_position),"actual approach during live boss refuses optional quiet prompt")
	await _tap_world()
	_check(not route._witness_read and _spoken()==0 and FileAccess.get_sha256(path)==marked and not route.run.seal,"live boss cannot grant optional reading or durable credit")
	await _close()
	BragorChapter.reset()
	BragorChapter.save_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	IsolatedUserConfig.end()
	_finish("BRAGOR_WITNESS_ROUTE_SMOKE")

func _open(saved: BragorChapter.Run) -> void:
	PlaytestSession.fixed_seed = 19
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	BragorChapter.run = saved
	arena = PackedArena.instantiate()
	route = Route.new(arena,6)
	arena._campaign_route = route
	root.add_child(arena)
	current_scene = arena
	await _frames(12)
	input_target = arena.player
	bot = Bot.new(arena,_key)
	lines.clear()
	route.subs.line_started.connect(func(_speaker:String,line:String)->void: lines.append(line))

func _close() -> void:
	bot.release()
	arena.queue_free()
	await _frames(4)
	BragorChapter.reset()

func _walk(target: Vector3, reach: float, ticks: int) -> void:
	for i: int in ticks:
		var delta: Vector3 = target-arena.player.motor.global_position
		delta.y = 0
		if delta.length() <= reach:
			break
		bot.steer(delta)
		await physics_frame
	bot.steer(Vector3.ZERO)
	await _frames(2)

func _physical(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _button(down: bool) -> void:
	_physical(InputSettings.current_key(AshCampaignInteract.ACTION) as Key,down)

func _tap_world() -> void:
	_button(true)
	await _frames(3)
	_button(false)
	await _frames(3)

func _spoken() -> int:
	var count := 0
	for row: Dictionary in Story.lines(&"witness"):
		count += lines.count(String(row.text))
	return count
