extends "res://game/campaign/campaign_route.gd"
const Floor := preload("res://game/campaign/nerissa/route/lake_floor.gd")
const Trial := preload("res://game/campaign/nerissa/route/mirror_trial.gd")
const Ink := preload("res://game/campaign/nerissa/route/ink_echo.gd")
const Her := preload("res://game/campaign/nerissa/route/lake_companion.gd")
const Story := preload("res://game/campaign/nerissa/story/nerissa_story.gd")
const RealBody := preload("res://game/campaign/nerissa/boss/nerissa.gd")
const Archer := preload("res://game/campaign/nerissa/boss/tower_archer.gd")
const ARCHER := preload("res://game/campaign/nerissa/boss/tower_archer.tscn")
const ARCHER_ANCHOR := Vector3(-3.3, 0.0, -20.7)
const MASK := preload("res://game/campaign/nerissa/boss/nerissa.tscn")
const Memory := preload("res://game/campaign/nerissa/route/survivor_memory.gd")
const OptionalPost := preload("res://game/campaign/optional/optional_post.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const Road := preload("res://game/campaign/nerissa/leg/tide_wharf.gd")
const RoadLook := preload("res://game/campaign/nerissa/art/tide_wharf_look.gd")
var memory := Memory.new()
var layout := Floor.new()
var trial := Trial.new()
var echo := Ink.new()
var companion := Her.new()
var subs := AshCampaignSubtitles.new()
var boss: RealBody
var archer: Archer
var post: OptionalPost
var leg: Leg
var run: NerissaChapter.Run
var _arena: Node3D
var _hint: Label
var _said: Dictionary = {}
var _pending: Node
var _retry := 0.0
var _end := -1.0
var _ending := false

func _init(arena: Node3D, _stage: int) -> void:
	_arena = arena
	run = NerissaChapter.for_map()
	post = OptionalPost.new(arena, Posts.lake())
	leg = Leg.new(arena, run, Road.plan())

func encounter_from(_base: AshEncounterDef) -> AshEncounterDef:
	var enc := AshEncounterDef.new()
	enc.id = NerissaChapter.ID
	return enc

func build_art() -> void:
	_arena.add_child(layout)
	layout.build()
	RoadLook.dress(leg.build(layout))
	layout.add_child(memory)
	memory.build()
	layout.bridge_gate.call("set_closed",run.rooms < 2)

func place_player(motor: CharacterBody3D) -> Vector3:
	motor.global_position = _entry_spot()+Vector3.UP*(AshPlayerAerial.STAND_HEIGHT+0.01)
	motor.reset_physics_interpolation()
	return motor.global_position

func _entry_spot() -> Vector3:
	return leg.spawn_point() if leg.active() else Floor.CP[run.rooms]

func start() -> void:
	_arena.add_child(subs)
	subs.avoid(_arena.player.motor)
	subs.hold = func() -> bool:
		return (is_instance_valid(archer) and is_instance_valid(archer.arrow)) or (is_instance_valid(boss) and boss.exposed and boss.state == AshGrunt.State.WINDUP)
	companion.bind_lake(_arena,_entry_spot()+Vector3(1,0,1))
	_arena.souls.offer_to(companion)
	_arena.add_child(echo)
	echo.setup(_arena.player)
	_arena.add_child(trial)
	trial.setup(_arena.player,companion,Floor.CENTER,maxi(0,PlaytestSession.fixed_seed))
	trial.failed.connect(func(_reason: String) -> void: _say(&"wrong_step"))
	trial.hand_caught.connect(func() -> void: _say(&"true_step"))
	trial.rescued.connect(_rescued)
	trial.window_closed.connect(_shelter)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override("outline_size",7)
	_arena.hud.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = 74
	_mount_late_badge(_arena)
	leg.start()
	# The chapter's opening words wait for the gate at the end of the tide wharf.
	leg.left.connect(func() -> void:
		if run.rooms == 0:
			_say(&"shore"))
	if run.rooms == 0 and not leg.active():
		_say(&"shore")
	elif leg.active() and run.leg > 0:
		_arena.hud.flash("CHECKPOINT   /   "+run.checkpoint_name(run.local_checkpoint()).to_upper(),1.6)
	if run.rooms == 2:
		echo.clear()
	if run.chapter_complete:
		_end = 0.5

func advance(delta: float) -> void:
	var inspect: bool = _interaction.pressed()
	if _ending:
		return
	if _end >= 0:
		_end -= delta
		if _end <= 0:
			_show_ending()
		return
	companion.step(delta)
	if _pending != null:
		_retry -= delta
		if _retry <= 0:
			_retry = 1.0
			if _pending == boss:
				_subdue(boss)
			else:
				_arena._on_grunt_died(_pending)
		return
	if companion.take_press() and trial.phase not in [Trial.Phase.RING,Trial.Phase.RESETTING,Trial.Phase.HAND]:
		companion.command()
	var at: Vector3 = _arena.player.motor.global_position
	# The soldier's echo starts on the shore: nothing swung on the wharf is replayed.
	if leg.active() or at.z > Road.LEVEE_GATE_Z:
		echo.ignore_committed()
	var road_hint: String = leg.advance(delta, at, inspect)
	if leg.active():
		_hint.text = road_hint
		_companion_status()
		return
	if memory.observe(at, run.rooms == 2 and trial.phase == Trial.Phase.WAITING, AshCampaignInteract.held(), inspect):
		# A deliberate safe inspection should answer now, not after stale tower combat chatter.
		subs.clear()
		_say(&"survivor")
	if run.rooms < 2:
		var shot_live := is_instance_valid(archer) and is_instance_valid(archer.arrow)
		echo.step(delta,run.rooms == 1 and not shot_live)
	if run.rooms == 0:
		_hint.text = "Cross the black shore   ·   watch the soldier's sword"
		if at.z <= -11.0:
			if not run.reach_tower():
				_end_late_badge(_hint,"SAVE FAILED   /   TRYING AGAIN")
				return
			_checkpoint()
	if run.rooms == 1:
		_hint.text = "Silence the archer at the sunken tower"
		if at.z <= -15.0 and not is_instance_valid(archer):
			_say(&"tower")
			_arena.wave = 1
			archer = _arena._spawn_grunt(ARCHER,ARCHER_ANCHOR) as Archer
			archer.set_meta(&"veyr_ground",0.0)
			archer.hold_next = func() -> bool: return echo._life > 0
	elif run.rooms == 2:
		_hint.text = "Reach the center of the still water" if trial.phase == Trial.Phase.WAITING else ""
		if trial.phase == Trial.Phase.WAITING and Vector2(at.x-Floor.CENTER.x,at.z-Floor.CENTER.z).length() < 0.6:
			_arena.wave = 2
			boss = _arena._spawn_grunt(MASK,trial.mask_spot()) as RealBody
			boss.yielded.connect(_subdue)
			subs.avoid(boss)
			_shelter()
			trial.begin()
		else:
			trial.advance(delta)

	# The shore shelf stays shut while the archer or the mirror owns the chapter.
	var shelf_hint: String = post.advance(at, inspect and bool(_arena.player.motor.is_on_floor()),
		not is_instance_valid(boss) and (not is_instance_valid(archer) or archer.is_dead()) and not _arena.player.is_dead())
	if not shelf_hint.is_empty():
		_hint.text = shelf_hint
	if _pending == null and _end < 0: _companion_status()

func _shelter() -> void:
	boss.shelter()
	if boss.subdued:
		return
	_arena.director.unregister(boss)
	_arena.grunts.erase(boss)
	_arena._refresh_candidates()

func _rescued() -> void:
	boss.reveal(trial.mask_spot())
	if not _arena.grunts.has(boss):
		_arena.grunts.append(boss)
	_arena._refresh_candidates()
	_say(&"boss_open")

func _subdue(body: Node3D) -> void:
	if body != boss or not boss.subdued or (trial.phase != Trial.Phase.EXPOSED and _pending != body) or _arena.player.is_dead():
		return
	# Terminal combat is frozen immediately, even if writing the save needs retry.
	trial.stop()
	if not run.subdue():
		_pending = body
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
		return
	_pending = null
	_arena.selector.note_target_defeated(boss.stable_id)
	_arena.grunts.erase(boss)
	_arena._refresh_candidates()
	_end = 1.0
	_end_late_badge(_hint)
	_hint.hide()
	subs.clear()

func note_death(body: Node) -> Dictionary:
	if leg.owns(body):
		return leg.note_death(body)
	if post.owns(body):
		return post.note_death(body)
	if body != archer or run.rooms != 1 or not archer.is_dead():
		return {"accepted":false,"soul_awarded":false}
	if not run.clear_archer():
		echo.hide_hit_wake()
		archer.set_physics_process(false)
		_pending = archer
		_end_late_badge(_hint,"SAVE FAILED   /   RETRYING")
		return {"accepted":false,"soul_awarded":false}
	archer.set_physics_process(true)
	_pending = null
	layout.bridge_gate.call("set_closed",false)
	echo.clear()
	_checkpoint()
	return {"accepted":true,"soul_awarded":true}

func _checkpoint() -> void:
	_arena.hud.flash("CHECKPOINT   /   "+run.checkpoint_name(run.local_checkpoint()).to_upper(),1.4)
	if _arena.logger != null:
		_arena.logger.log_checkpoint(run.local_checkpoint())

func _say(beat: StringName) -> void:
	if _said.has(beat):
		return
	_said[beat] = true
	for row: Dictionary in Story.lines(beat):
		subs.say(row.speaker,row.text,2.4)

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
	var scene := (load(NerissaChapter.ENDING) as PackedScene).instantiate()
	_arena.get_tree().paused = true
	layer.add_child(scene)
	scene.connect("finished",func() -> void:
		_arena.get_tree().paused = false
		layer.queue_free()
		_arena._on_encounter_completed())

func cleared() -> bool:
	return run.chapter_complete

func unique_kills() -> int:
	return int(run.rooms == 2) + leg.kills()

func local_checkpoint() -> String:
	return run.local_checkpoint()

func recover_fall(body: Node3D) -> void:
	if leg.owns(body):
		leg.recover(body)
		return
	if post.owns(body):
		post.recover(body)
		return
	body.global_position = ARCHER_ANCHOR if body == archer else trial.mask_spot()
	body.set_meta(&"veyr_ground",0.0)
	body.reset_physics_interpolation()


func _companion_status() -> void:
	match trial.phase:
		Trial.Phase.RING: _late_context("Whip · memory","Cross the real broken gap",false,&"")
		Trial.Phase.HAND: _late_context("Take his hand" if CharacterRegistry.companion_is_kane else "Take her hand","Reach Kagari on foot",false,&"")
		Trial.Phase.RESETTING: _late_context("Memory reforming","Wait for the real shore",false,&"")
		Trial.Phase.FINISHED: _end_late_badge(_hint)
		_: _show_late_badge(companion.command_state())

func music_boss_id() -> String:
	return "nerissa" if is_instance_valid(boss) and not boss.subdued else ""

func include_earlier_maps(summary: Dictionary) -> void:
	if summary.get("outcome") == "DEFEAT" and leg.active():
		summary["defeat_tip"] = leg.defeat_tip()
