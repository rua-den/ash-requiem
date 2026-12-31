extends "res://game/campaign/campaign_route.gd"
const Gate:=preload("res://game/campaign/throne/logic/seal_gate.gd")
const S:=preload("res://game/campaign/throne/logic/throne_plan.gd")
const Story:=preload("res://game/campaign/throne/story/throne_story.gd")
const Floor:=preload("res://game/campaign/throne/route/city_floor.gd")
const Royal:=preload("res://game/campaign/throne/boss/malachar.gd")
const Ward:=preload("res://game/campaign/throne/boss/local_ward.gd")
const Her:=preload("res://game/campaign/throne/route/throne_companion.gd")
const BODY:=preload("res://game/campaign/throne/boss/malachar.tscn")
var run:ThroneChapter.Run
var layout:=Floor.new()
var ward:=Ward.new()
var companion:=Her.new()
var subs:=AshCampaignSubtitles.new()
var boss:Royal
var proof:Gate.Verdict
var order_armed:=false
var commands:=0
var _arena:Node3D
var _hint:Label
var _said:Dictionary={}
var _retry:=0.0
var _pending:=&""
var _order_delay:=0.0
var _order_report: String = ""
var _report_started: bool = false
var _report_queued: bool = false
var _end:=-1.0
var _leaving:=false
var _blocked:=false
func _init(arena:Node3D,_stage:int)->void:
	_arena=arena
	run=ThroneChapter.for_map()
func encounter_from(_base:AshEncounterDef)->AshEncounterDef:
	var enc:=AshEncounterDef.new()
	enc.id=ThroneChapter.ID
	return enc
func build_art()->void:
	_arena.add_child(layout)
	layout.build()
	_read_gate()
	_sync()
func _read_gate()->bool:
	proof=Gate.inspect()
	layout.show_proof(proof)
	_blocked=not proof.ready()
	return not _blocked
func place_player(motor:CharacterBody3D)->Vector3:
	var at:Vector3=Floor.CP[0 if _blocked else run.rooms]
	motor.global_position=at+Vector3.UP*(AshPlayerAerial.STAND_HEIGHT+0.01)
	motor.reset_physics_interpolation()
	return motor.global_position
func start()->void:
	_arena.add_child(subs)
	subs.avoid(_arena.player.motor)
	subs.line_started.connect(func(speaker: String, line: String) -> void:
		if speaker == "SOLDIER" and line == _order_report: _report_started = true)
	subs.hold=func()->bool: return is_instance_valid(boss) and not boss.winged and not boss.submitted and boss.state==AshGrunt.State.WINDUP
	companion.bind_throne(_arena,_arena.player.motor.global_position+Vector3.RIGHT)
	_arena.souls.offer_to(companion)
	_arena.add_child(ward)
	ward.setup(_arena.player,companion,maxi(0,PlaytestSession.fixed_seed) if PlaytestSession.fixed_seed>=0 else _arena._rng.randi_range(0,90000))
	ward.opened.connect(func()->void:
		if is_instance_valid(boss): boss.set_window(true))
	ward.closed.connect(func()->void:
		if is_instance_valid(boss): boss.set_window(false))
	_hint=Label.new()
	_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override("outline_size",7)
	_arena.hud.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal=Control.GROW_DIRECTION_BOTH
	_hint.offset_top=74
	_mount_late_badge(_arena)
	if _blocked: return
	if run.rooms==3: _restore_crown()
	elif run.ending_pending:
		layout.finish_withdrawal()
		_end=0.1
	elif run.chapter_complete: _home()

func advance(delta:float)->void:
	var pressed: bool = _interaction.pressed()
	if _leaving or _arena.player.is_dead(): return
	if _end>=0:
		if run.withdrawal_ordered: layout.withdraw(delta)
		_end-=delta
		if _end<=0: _epilogue()
		return
	companion.step(delta)
	_retry=maxf(0,_retry-delta)
	if _blocked:
		_hint.text="The eight grooves are not ready.   /   "+_missing()+ "   /   %s Recheck" % AshCampaignInteract.label()
		if pressed and _retry<=0:
			_retry=0.5
			if _read_gate():
				_sync()
				if run.rooms==3 and not is_instance_valid(boss): _restore_crown()
				if run.ending_pending:
					layout.finish_withdrawal()
					_end=0.1
		return
	if _pending!=&"":
		if _retry<=0: _settle(_pending)
		return
	if companion.take_press() and run.rooms<2: companion.command()
	var foot:Vector3=_arena.player.motor.global_position
	match run.rooms:
		0:
			_hint.text="Approach the eight outer grooves"
			if foot.z<=S.GATE.z and _flat(foot,S.GATE)<2.6: _settle(&"gate")
		1:
			_hint.text="Walk to the king who holds the city shield"
			if foot.z< -28.0 and not is_instance_valid(boss):
				_body()
				_arena.wave=1
				layout.duel_door.call("set_closed",true)
				_say(&"shield")
			if is_instance_valid(boss): _hint.text=""
		2:
			if foot.z< -28.0 and not is_instance_valid(boss):
				_body()
				boss.set_wings()
				layout.duel_door.call("set_closed",true)
			_hint.text=CharacterRegistry.companion_text("Cross Kagari's one still pocket, then strike the king")
			if is_instance_valid(boss) and boss.global_position.distance_to(S.THRONE_CENTER)<=0.18:
				if not ward.running:
					ward.start()
					_say(&"ward")
				ward.advance(delta)
		3: _offer_order(delta,foot,pressed)
	if _pending!=&"":
		_end_late_badge(_hint,"CHECKPOINT NOT SAVED   /   RETRYING")
	elif _end<0: _companion_status()

func _offer_order(delta:float,foot:Vector3,pressed:bool)->void:
	_order_delay=maxf(0,_order_delay-delta)
	var distance: float = _flat(foot, S.ORDER_POINT)
	if distance <= 3.1 and not _report_queued:
		_report_queued = true
		subs.say("SOLDIER", _order_report, 1.8)
	var near:bool=distance<=1.65 and _arena.player.motor.is_on_floor()
	# The command station faces back to the returning ranks, not at the throne.
	var facing:Vector3=_arena.player.motor.facing
	var toward:=facing.dot(S.ORDER_FACING)>0.20
	if not near:
		order_armed=false
		_hint.text="The officer waits on the road back"
		return
	if not toward:
		order_armed=false
		_hint.text="Face the waiting ranks"
		return
	_hint.text=Story.ORDER_ACTION_LABEL
	if Input.is_action_pressed("ui_cancel"):
		order_armed=false
		return
	if not AshCampaignInteract.held() and not pressed and _order_delay<=0:
		order_armed=true
		_hint.text="%s   ·   %s" % [AshCampaignInteract.label(), Story.ORDER_ACTION_LABEL]
		return
	if not order_armed or _order_delay>0 or not pressed: return
	order_armed=false
	# Revalidate the eight real owners at the actual order; a click, held button,
	# load or retry never silently records the decision on a later frame.
	if not _read_gate() or not run.order_withdrawal():
		_order_delay=0.7
		_arena.hud.flash("Order not saved. Release and try again.",1.25)
		return
	commands+=1
	_sync()
	if not _report_started:
		subs.clear()
		subs.say("SOLDIER", _order_report, 1.8)
	elif subs.line() != _order_report:
		subs.clear()
	# The authorized E01 presenter voices the one order; do not repeat it over the first plate.
	_end_late_badge(_hint,"Withdrawal ordered")
	_end=1.9

func _body()->void:
	if is_instance_valid(boss): return
	boss=_arena._spawn_grunt(BODY,S.THRONE_CENTER) as Royal
	boss.rotation.y=PI
	boss.bind_city(layout.city)
	boss.set_meta(&"veyr_ground",0.0)
	subs.avoid(boss)
	boss.stone.connect(func(_body:Node3D)->void: _settle(&"wings"))
	boss.submitted_crown.connect(func(_body:Node3D)->void: _settle(&"crown"))
func _settle(event:StringName)->void:
	var ok:=_read_gate()
	if ok:
		match event:
			&"gate": ok=run.pass_gate()
			&"wings": ok=run.break_stone()
			&"crown": ok=run.take_crown()
			_: ok=false
	if not ok:
		_pending=event
		_retry=1
		_hint.text="CHECKPOINT NOT SAVED   /   RETRYING"
		return
	_pending=&""
	_sync()
	match event:
		&"gate": _say(&"grooves")
		&"wings":
			boss.set_wings()
			_say(&"stone")
		&"crown":
			ward.stop()
			_restore_crown()
			subs.clear()
			_say(&"crown")
	if _arena.logger!=null: _arena.logger.log_checkpoint(run.local_checkpoint())
	_arena.hud.flash("CHECKPOINT   /   "+run.checkpoint_name(run.local_checkpoint()).to_upper(),1.15)
func _restore_crown()->void:
	_body()
	boss.give_crown()
	_arena.grunts.erase(boss)
	_arena._refresh_candidates()
	layout.take_crown(_arena.player)
	layout.post.show()
	layout.duel_door.call("set_closed",false)
	order_armed=false
	_order_delay=0.75
	_order_report = _read_order_report()

func _read_order_report() -> String:
	var previous: GharothChapter.Run = GharothChapter.peek()
	if previous.save_error != OK or not previous.chapter_complete or not previous.has_entitlement(GharothChapter.Run.ENDING_ACK):
		return Story.order_report(Story.Road.UNKNOWN)
	return Story.order_report(Story.Road.REPAIRED if previous.road else Story.Road.WASHOUT)
func _sync()->void:
	layout.entrance.call("set_closed",_blocked or run.rooms==0)
	layout.duel_door.call("set_closed",false)
	layout.post.visible=not _blocked and run.rooms>=3
	layout.procession.visible=not _blocked and run.rooms>=3
	# The world flags persist across intentional replay. The visible ranks and shutter
	# follow this run's checkpoint, so its fresh order still has a visible consequence.
	layout.shutter.visible = run.rooms < 4
func _missing()->String:
	var failures:Array=proof.missing.duplicate()
	failures.append_array(proof.pending)
	failures.append_array(proof.unavailable)
	failures.append_array(proof.unreadable.keys())
	return ", ".join(PackedStringArray(failures))
func _say(beat:StringName)->void:
	if _said.has(beat): return
	_said[beat]=true
	for row:Dictionary in Story.lines(beat): subs.say(row.speaker,row.text,1.8)
func _flat(a:Vector3,b:Vector3)->float: return Vector2(a.x-b.x,a.z-b.z).length()
func _epilogue()->void:
	if _leaving: return
	if not run.ending_pending or not _read_gate():
		_end=-1
		_hint.text="Epilogue unavailable; the saved withdrawal has not changed."
		return
	_leaving=true
	_arena.get_tree().paused=false
	_arena.get_tree().change_scene_to_file(ThroneChapter.ENDING)
func _home()->void:
	_leaving=true
	_arena.get_tree().paused=false
	_arena.get_tree().change_scene_to_file(PlaytestSession.MENU_SCENE)
func cleared()->bool: return run.chapter_complete
func unique_kills()->int: return 0
func local_checkpoint()->String: return run.local_checkpoint()
func recover_fall(body:Node3D)->void:
	body.global_position=S.THRONE_CENTER
	body.reset_physics_interpolation()


func _companion_status() -> void:
	if run.rooms < 2:
		_show_late_badge(companion.command_state())
	elif run.rooms == 2:
		if ward.window: _late_context("Shelter held","Path open · strike the king",false,&"")
		elif ward.running and ward._visited: _late_context("Shelter reached","Walk toward the king",false,&"")
		else: _late_context("Kagari's ward","Cross the actual still pocket",false,&"")
	else:
		_end_late_badge()

func music_boss_id() -> String:
	return "malachar" if is_instance_valid(boss) and not boss.submitted else ""
