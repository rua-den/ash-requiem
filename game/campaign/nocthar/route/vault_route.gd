extends "res://game/campaign/campaign_route.gd"
const Plan := preload("res://game/campaign/nocthar/logic/vault_plan.gd")
const Floor := preload("res://game/campaign/nocthar/route/vault_floor.gd")
const Watch := preload("res://game/campaign/nocthar/boss/watch.gd")
const Story := preload("res://game/campaign/nocthar/story/nocthar_story.gd")
const Counter := preload("res://game/campaign/nocthar/art/petition_counter.gd")
const OptionalPost := preload("res://game/campaign/optional/optional_post.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Street := preload("res://game/campaign/nocthar/leg/lamp_street.gd")
const StreetLook := preload("res://game/campaign/nocthar/art/lamp_street_look.gd")
var layout := Floor.new()
var watch := Watch.new()
var run: NoctharChapter.Run
var companion: AshCompanionKagari
var post: OptionalPost
var leg: Leg
var subs := AshCampaignSubtitles.new()
var _arena: Node3D
var _hint: Label
var _said: Dictionary = {}
var _deferred := &""
var _retry := 0.0
var _end := -1.0
var _ending := false
# Reading the optional docket is local presentation. It never changes the chapter slot.
var _docket_read := false
func _init(arena: Node3D,_stage: int) -> void:
	_arena = arena
	run = NoctharChapter.for_map()
	post = OptionalPost.new(arena, Posts.vault())
	leg = Leg.new(arena, run, Street.plan())
func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	var enc := AshEncounterDef.new()
	enc.id = NoctharChapter.ID
	return enc
func build_art() -> void:
	_arena.add_child(layout)
	layout.build()
	StreetLook.dress(leg.build(layout), layout)
	# Lamps lit on steps already behind stay lit after a reload.
	for index: int in run.leg:
		for i: int in leg.plan.steps[index].uses.size():
			if leg.plan.steps[index].uses[i].required:
				leg.props[index][i].call("set_used",true)
	Counter.make(layout)
	_sync()
func place_player(motor: CharacterBody3D) -> Vector3:
	var foot: Vector3 = leg.spawn_point() if leg.active() else Floor.CP[run.rooms]
	motor.global_position = foot+Vector3.UP*(AshPlayerAerial.STAND_HEIGHT+0.01)
	motor.reset_physics_interpolation()
	return motor.global_position
func start() -> void:
	_arena.add_child(subs)
	subs.avoid(_arena.player.motor)
	subs.hold = func() -> bool: return watch.attacking
	companion = AshCompanionKagari.spawn(_arena,_arena.player.motor.global_position+Vector3.RIGHT)
	_arena.souls.offer_to(companion)
	_arena.add_child(watch)
	watch.setup(_arena.player,maxi(0,PlaytestSession.fixed_seed) if PlaytestSession.fixed_seed>=0 else _arena._rng.randi_range(0,80000))
	if run.rooms == 1: watch.finish_lamp()
	elif run.rooms >= 2: watch.lesson.hide()
	watch.wrong.connect(func(_slot:int)->void: _say(&"false_body"))
	watch.struck.connect(func(_slot:int,_loss:float)->void: _say(&"true_body"))
	watch.gallery_cleared.connect(func()->void: _settle(&"columns"))
	watch.yielded.connect(func()->void: _settle(&"subdue"))
	watch.lamps.connect(layout.light)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override("outline_size",7)
	_arena.hud.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = 74
	_mount_late_badge(_arena)
	# `leg.left` is not connected: the opening words are the lamp beat, said past z -3.5, beyond the last gate.
	leg.start()
	if run.chapter_complete: _end = 0.4

func advance(delta: float) -> void:
	var pressed: bool = _interaction.pressed()
	if _ending: return
	if _end >= 0:
		_end -= delta
		if _end <= 0: _show_ending()
		return
	if _arena.player.is_dead(): return
	companion.step(delta)
	if _deferred != &"":
		_retry -= delta
		if _retry <= 0: _settle(_deferred)
		return
	var at: Vector3 = _arena.player.motor.global_position
	var use := pressed and bool(_arena.player.motor.is_on_floor())
	var by_note := run.rooms in [1,2,3] and not run.balcony and _flat(at,Plan.BALCONY)<=2.0
	if by_note and use:
		_settle(&"balcony")
		use = false
	if companion.take_press():
		if watch.active and not watch.darkened and watch.read_cycle==watch.cycle and _flat(at,watch.forms[watch.real_slot].global_position)<9.0:
			# A real guidance arrow points to the read floor trace only. It cannot choose a target or deal damage.
			if not companion.has_meta(&"pointed_cycle") or companion.get_meta(&"pointed_cycle") != [run.rooms,watch.cycle]:
				companion.set_meta(&"pointed_cycle",[run.rooms,watch.cycle])
				companion.shoot_at(watch.forms[watch.real_slot].global_position + Vector3.UP*0.15)
		else: companion.command()
	var road_hint: String = leg.advance(delta,at,use)
	if leg.active():
		_hint.text = road_hint
		_companion_status(at)
		return
	match run.rooms:
		0:
			_hint.text = "%s   ·   Inspect the shadows beneath the first lamp" % AshCampaignInteract.label()
			if at.z < -3.5:
				_say(&"lamp")
				watch.lamp_step(delta)
			if use and _flat(at,Plan.LAMP_HALL) <= 2.5: _settle(&"lamp")
		1:
			_hint.text = "%s   ·   Read the heel in the column gallery" % AshCampaignInteract.label()
			if use and watch.active: watch.observe()
			if at.z < -15 and not watch.active and not watch.finished:
				watch.begin(true)
				# Retire the static example when the real gallery heel enters the view.
				watch.lesson.hide()
				layout.demo_trace.hide()
				_say(&"columns")
			watch.advance(delta)
		2:
			_hint.text = "Find the planted heel at the last lift"
			if Counter.offered(run.rooms,watch.active or watch.attacking,_docket_read,at):
				_hint.text = "%s   ·   Read the courier's route docket" % AshCampaignInteract.label()
				if use:
					_docket_read = true
					use = false
					# The player chose to read this object after the gallery lesson. Old
					# lamp/gallery barks no longer compete for this line; with_note repeats
					# the optional note's fact. The mandatory pinned case has not begun.
					subs.clear()
					_say(&"docket_with_note" if run.balcony else &"docket")
					_hint.text = "Two roads, one meeting place"
			elif _docket_read and not watch.active and Counter.near(at):
				_hint.text = "Two roads, one meeting place"
			if at.z < -35 and not watch.active:
				# No optional queued line follows Kane into the live dueling station.
				if _docket_read: subs.clear()
				_arena.wave = 2
				watch.begin(false)
			if watch.active:
				if use: watch.observe()
				watch.advance(delta)
				_hint.text = "%s   ·   Read the dust, then reach the planted body" % AshCampaignInteract.label()
		3:
			_hint.text = "%s   ·   Inspect the courier's pinned case" % AshCampaignInteract.label()
			if use and _flat(at,Plan.CASE_POINT) <= 2.5: _settle(&"case")
	if _deferred != &"":
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
		return
	if by_note: _hint.text = "%s   ·   Inspect the folded note" % AshCampaignInteract.label()
	# The alcove opens once the gallery's lesson is done, and closes for the courier station's duel.
	var alcove_hint: String = post.advance(at, use, run.rooms in [2,3] and not watch.active)
	if not alcove_hint.is_empty(): _hint.text = alcove_hint
	if _end >= 0: _end_late_badge(_hint,"Courier case secured")
	else: _companion_status(at)

func _settle(event: StringName) -> void:
	var success := false
	match event:
		&"lamp": success = run.read_lamp()
		&"balcony": success = run.read_balcony()
		&"columns": success = run.clear_columns()
		&"subdue": success = run.subdue()
		&"case": success = run.open_case()
	if not success:
		_deferred = event
		_retry = 1.0
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
		return
	_deferred = &""
	_sync()
	if event == &"lamp":
		watch.finish_lamp()
		_say(&"heel")
	elif event == &"balcony": _say(&"balcony")
	elif event == &"case":
		subs.clear()
		_say(&"case_with_note" if run.balcony else &"case")
		_end_late_badge(_hint,"Courier case secured")
		_end = 5.45
	if event != &"balcony":
		_arena.hud.flash("CHECKPOINT   /   "+run.checkpoint_name(run.local_checkpoint()).to_upper(),1.2)
		if _arena.logger != null: _arena.logger.log_checkpoint(run.local_checkpoint())

func _sync() -> void:
	layout.gates[0].call("set_closed",run.rooms < 1)
	layout.gates[1].call("set_closed",run.rooms < 2)
	layout.demo_trace.visible = run.rooms == 1 and not watch.active
	layout.case_node.visible = run.rooms>=3
	if run.rooms >= 4: layout.open_case()
func _flat(a:Vector3,b:Vector3) -> float: return Vector2(a.x-b.x,a.z-b.z).length()
func _say(beat: StringName) -> void:
	if _said.has(beat): return
	_said[beat] = true
	for row: Dictionary in Story.lines(beat): subs.say(row.speaker,row.text,1.55)
func _show_ending() -> void:
	_ending = true
	if not run.ending_pending:
		_arena._on_encounter_completed()
		return
	var layer := CanvasLayer.new()
	layer.name = "Ending"
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_arena.add_child(layer)
	var scene := (load(NoctharChapter.ENDING) as PackedScene).instantiate()
	_arena.get_tree().paused = true
	layer.add_child(scene)
	scene.connect("finished",func()->void:
		_arena.get_tree().paused = false
		layer.queue_free()
		_arena._on_encounter_completed())

func cleared() -> bool: return run.chapter_complete
func note_death(body: Node) -> Dictionary: return leg.note_death(body) if leg.owns(body) else post.note_death(body)
func recover_fall(body: Node3D) -> void:
	if leg.owns(body): leg.recover(body)
	elif post.owns(body): post.recover(body)
func unique_kills() -> int: return leg.kills()
func local_checkpoint() -> String: return run.local_checkpoint()
func include_earlier_maps(summary: Dictionary) -> void:
	if summary.get("outcome") == "DEFEAT" and leg.active(): summary["defeat_tip"] = leg.defeat_tip()


func _companion_status(at: Vector3) -> void:
	if not watch.active:
		_show_late_badge(companion.command_state())
		return
	if watch.darkened:
		_late_context("Guidance arrow","Wait for relight")
	elif watch.read_cycle != watch.cycle:
		_late_context("Guidance arrow","Read the dust first")
	elif _flat(at,watch.forms[watch.real_slot].global_position)>=9.0:
		_late_context("Guidance arrow","Move closer to read trace")
	elif companion.has_meta(&"pointed_cycle") and companion.get_meta(&"pointed_cycle")==[run.rooms,watch.cycle]:
		_late_context("Guidance arrow","Trace marked this cycle")
	else:
		_late_context("Guidance arrow","Mark the observed trace",true)

func music_boss_id() -> String:
	return "nocthar" if run.rooms == 2 and watch.active and not watch.finished else ""
