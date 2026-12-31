extends SceneTree
## Actual Lab inputs; no combat/actor placement, forced actions, VFX calls or health overrides.
## Capture at fixed 60 Hz every native full frame, or use trace-only for headless
## parity. The separate perf mode explicitly instantiates a 12-foe stress fixture,
## never used for visual clips. All state under a marked disposable HOME.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const CASES := ["mars-center", "mars-flank", "jupiter-center", "jupiter-flank", "slam-hit", "slam-miss", "perf"]
const SAMPLE_TICKS := 300
var opts: Dictionary = {}
var arena: Node
var player: Node
var runner: ActionRunner
var held: Dictionary = {}
var up_at: Dictionary = {}
var edges: Array[Dictionary] = []
var events: Array[Dictionary] = []
var actions: Array[String] = []
var watched: Dictionary = {}
var hits: int = 0
var took: int = 0
var slam_landings: Array[int] = []
var frame_tick: int = 0
var output: String
var selected_case: String
var width: int
var height: int
var quality: int
var capture: bool
var stress: bool
var dry_stress: bool
var tag: String
var rows: FileAccess
var failures: Array[String] = []
var draw_samples: Array[float] = []
var physics_samples: Array[float] = []
var physics_await_samples: Array[float] = []
var initial_physics_tick: int = -1
var process_samples: Array[float] = []
var wall_samples: Array[float] = []
var live_samples: Array[float] = []
var stress_spawn_count: int = 0

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var p: PackedStringArray = arg.split("=", true, 1)
		if p.size() == 2:
			opts[p[0]] = p[1]
	call_deferred("_run")

func _ok(value: bool, detail: String) -> bool:
	if not value:
		failures.append(detail)
		print("FAIL ", detail)
	return value

func _safe_home() -> bool:
	var home: String = OS.get_environment("ASH_VFX_TEST_HOME").simplify_path()
	return home.is_absolute_path() and home.length() > 10 and home == OS.get_environment("HOME").simplify_path() \
		and home == OS.get_environment("XDG_DATA_HOME").simplify_path() \
		and OS.get_user_data_dir().simplify_path().begins_with(home + "/") \
		and FileAccess.file_exists(home.path_join(".ash-vfx-test"))

func _run() -> void:
	output = str(opts.get("out", ""))
	selected_case = str(opts.get("case", ""))
	width = int(opts.get("width", 1280))
	height = int(opts.get("height", 720))
	quality = int(opts.get("effects", 1))
	capture = opts.get("capture", "0") == "1"
	stress = selected_case == "perf"
	dry_stress = stress and opts.get("dry_stress","0")=="1"
	tag = selected_case
	if not _safe_home() or not output.is_absolute_path() or not CASES.has(selected_case) or quality not in [0, 1, 2]:
		push_error("vfx rework harness requires marked isolated HOME, absolute out=, supported case= and effects=")
		quit(2)
		return
	if capture and (stress or DisplayServer.get_name() == "headless"):
		push_error("Only gameplay cases may use capture=1 on a real graphical display")
		quit(2)
		return
	if stress and not dry_stress and DisplayServer.get_name() == "headless":
		push_error("Perf must measure rendered draw calls; headless is NOT perf evidence")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	if capture:
		DirAccess.make_dir_recursive_absolute(output.path_join("frames"))
	IsolatedUserConfig.begin("vfx_rework")
	InputSettings.reset_to_defaults()
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING if stress else PlaytestSession.Mode.LAB
	PlaytestSession.fixed_seed = int(opts.get("seed", 43))
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	VowRun.set_picked([])
	seed(PlaytestSession.fixed_seed)
	GameSettings.set_effects_level(quality)
	GameSettings.set_screen_shake_enabled(true)
	GameSettings.set_damage_numbers_enabled(true)
	GameSettings.set_camera_zoom(AshCombatCamera.ZOOM_DEFAULT)
	GameSettings.set_display({"window_mode":GameSettings.MODE_WINDOWED,"resolution":"%dx%d"%[width,height],
		"render_scale":1.0,"vsync":false,"max_fps":0})
	var weapon: StringName = &"chain_whip" if selected_case.begins_with("mars") else (&"bow" if selected_case.begins_with("jupiter") else &"katana")
	if stress:
		weapon = &"chain_whip"
	_ok(CharacterRegistry.select(&"ronin") and WeaponRegistry.save_loadout([weapon]), "ordinary Kane and selected owned weapon")
	arena = ARENA.instantiate()
	root.add_child(arena)
	current_scene = arena
	for i: int in 1200:
		await process_frame
		if arena.ready_ok:
			break
	if not _ok(arena.ready_ok, "actual normal arena ready"):
		quit(1)
		return
	player = arena.player
	runner = player.action_runner
	_ok(player.active_weapon().id == weapon and player._slot_count() == 1, "real saved loadout applies")
	player.aerial_event.connect(_aerial_event)
	player.melee_hits_confirmed.connect(_melee_event)
	player.damaged.connect(_damage_event)
	# The practice Lab has a real authored roster. Stress only fills the ordinary
	# training arena via public tutorial hook, with unchanged full-health active AI.
	if stress:
		_top_up()
	for i: int in 60:
		await physics_frame
	_watch()
	if not stress:
		_ok(arena.grunts.size() == 5, "real authored Lab roster")
	if capture or (stress and not dry_stress):
		_ok(root.size == Vector2i(width,height), "native window dimensions")
	_ok(is_equal_approx(GameSettings.render_scale(), 1.0), "100% render scale")
	rows = FileAccess.open(output.path_join("trace.jsonl"), FileAccess.WRITE)
	if rows == null:
		quit(2)
		return
	var ticks: int = SAMPLE_TICKS if stress else (360 if selected_case.ends_with("flank") else 300)
	if selected_case.begins_with("slam"):
		ticks = 240
	var start_usec: int = Time.get_ticks_usec()
	for i: int in ticks:
		await physics_frame
		frame_tick = i
		if initial_physics_tick < 0:
			initial_physics_tick=Engine.get_physics_frames()
		if not _ok(Engine.get_physics_frames()-initial_physics_tick == i,"one physics tick per source frame"):
			break
		var wall_start: int = Time.get_ticks_usec()
		if stress:
			_top_up()
			if not _ok(arena.grunts.size()==12,"12 actual foes at tick start"):
				break
		_watch()
		for code: Variant in up_at.keys():
			if int(up_at[code]) <= i:
				_key(String(code), false)
				up_at.erase(code)
		if stress:
			_stress_step(i)
		else:
			_drive(i)
		await process_frame
		var phys_ms: float = float(Time.get_ticks_usec()-wall_start)/1000.0
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		var frame_ms: float = float(Time.get_ticks_usec()-wall_start)/1000.0
		_sample()
		if capture:
			var image: Image = root.get_texture().get_image()
			if not _ok(image != null and image.get_size() == Vector2i(width,height) and image.save_jpg(output.path_join("frames/%06d.jpg"%i),0.95) == OK, "full native frame %d"%i):
				break
		if stress and not dry_stress:
			draw_samples.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
			physics_await_samples.append(phys_ms)
			physics_samples.append(float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))*1000.0)
			process_samples.append(float(Performance.get_monitor(Performance.TIME_PROCESS))*1000.0)
			wall_samples.append(frame_ms)
			live_samples.append(float(arena.grunts.size()))
		if player.is_dead():
			_ok(false, "player died; incomplete take/benchmark")
			break
	rows.close()
	_release_all()
	var summary: Dictionary = {"case":selected_case,"seed":PlaytestSession.fixed_seed,"effects":quality,"size":[width,height],"actual_window":[root.size.x,root.size.y],
		"ticks_requested":ticks,"ticks_observed":frame_tick+1,"duration_s":float(frame_tick+1)/60.0,"capture":capture,"stress":stress,
		"driver_actions":actions,"edges":edges,"events":events,"enemy_confirmed_hits":hits,"player_damage_events":took,"slam_landings":slam_landings,
		"camera_zoom":GameSettings.camera_zoom(),"render_scale":GameSettings.render_scale(),"fighter":str(CharacterRegistry.selected()),"weapon":str(weapon),
		"hp":player.health,"kills":arena.kills,"elapsed":arena.elapsed,"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),"api_version":RenderingServer.get_video_adapter_api_version(),"rendering_method":RenderingServer.get_current_rendering_method(),"rendering_driver":RenderingServer.get_current_rendering_driver_name(),"screen_shake":GameSettings.screen_shake_enabled(),"wall_elapsed_us":Time.get_ticks_usec()-start_usec}
	if stress and not dry_stress:
		summary["perf"] = {"engine_physics_ms":_stats(physics_samples),"physics_await_wall_ms":_stats(physics_await_samples),"engine_process_ms":_stats(process_samples),
			"frame_with_render_ms":_stats(wall_samples),"draw_calls":_stats(draw_samples),"alive_foes":_stats(live_samples),"spawn_count":stress_spawn_count}
		_ok(not draw_samples.is_empty() and _stats(draw_samples).p95 > 0.0 and _stats(live_samples).p95 == 12.0, "rendered 12-foe workload with draw calls")
		_ok(hits>0, "stress exercised real combat contacts")
	elif dry_stress:
		summary["perf"]="NOT_RUN_HEADLESS_DRY_INPUT_ONLY"
		_ok(hits>0,"dry stress actual combat contacts")
	elif selected_case=="slam-hit":
		_ok(slam_landings.size()==1 and slam_landings[0]>0 and hits>0,"actual Slam lands with accepted contact")
	elif selected_case=="slam-miss":
		_ok(slam_landings==[0],"actual Slam lands with zero accepted contacts")
	else:
		_ok(hits>0 and actions.size()>=2,"real selected weapon contacts and more than one action")
	summary["failures"] = failures
	var out_file: FileAccess = FileAccess.open(output.path_join("manifest.json"), FileAccess.WRITE)
	out_file.store_string(JSON.stringify(summary,"\t"))
	out_file.close()
	print("VFX_GAMEPLAY ",JSON.stringify(summary))
	IsolatedUserConfig.end()
	quit(0 if failures.is_empty() else 1)

func _key(action: String, pressed: bool) -> void:
	if bool(held.get(action,false)) == pressed:
		return
	held[action]=pressed
	var code: Key = InputSettings.current_key(StringName(action))
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	edges.append({"t":frame_tick,"action":action,"down":pressed,"key":int(code)})

func _tap(action: String, duration: int=2) -> void:
	_key(action,true)
	up_at[action]=frame_tick+duration

func _release_all() -> void:
	for action: Variant in held.keys():
		_key(String(action),false)
	up_at.clear()

func _steer(direction: Vector3) -> void:
	var off: Vector3=direction*Vector3(1,0,1)
	off=off.normalized()
	var r: float=off.dot(player.camera_right)
	var b: float=off.dot(player.camera_back)
	_key("move_right",r>0.38)
	_key("move_left",r< -0.38)
	_key("move_down",b>0.38)
	_key("move_up",b< -0.38)

func _walk(point: Vector3,tolerance: float=0.22) -> void:
	var off: Vector3=(point-player.motor.global_position)*Vector3(1,0,1)
	_steer(off if off.length()>tolerance else Vector3.ZERO)

func _drive(i: int) -> void:
	if selected_case.begins_with("slam"):
		if selected_case=="slam-hit" and i<88:
			_walk(Vector3(-3.0,0,-3.25))
		else:
			_steer(Vector3.ZERO)
		var jump_at: int=100 if selected_case=="slam-hit" else 42
		if i==jump_at:
			_tap("jump")
		if i==jump_at+12:
			_tap("slam")
		return
	var flank: bool=selected_case.ends_with("flank")
	var mars: bool=selected_case.begins_with("mars")
	var action_start: int=180 if flank else 72
	if i<action_start:
		if flank:
			if i<155:
				_walk(Vector3(-10.0,0,-4.6) if i>75 else Vector3(-7.0,0,-0.4))
			else:
				# Ordinary direction input to turn back toward the naturally chasing
				# western lancer, not a facing/target/position setter.
				var target: Node3D
				for enemy: Node3D in arena.grunts:
					if enemy is AshLancer and not enemy.is_dead():
						target=enemy
						break
				if target!=null:
					var off: Vector3=(target.global_position-player.motor.global_position)*Vector3(1,0,1)
					_steer(off if player.motor.facing.dot(off.normalized())<0.88 else Vector3.ZERO)
				else:
					_steer(Vector3.ZERO)
		elif mars:
			_walk(Vector3(-1.45,0,-2.0))
		else:
			_walk(Vector3(0,0,-0.9))
		return
	_steer(Vector3.ZERO)
	var age: int=i-action_start
	if mars:
		if age in [8,34,60,118]:
			_tap("attack")
		if age in [83,154]:
			_tap("heavy_attack")
	else:
		if age in [6,38,72]:
			_tap("attack")
		if age==(80 if flank else 110):
			_tap("heavy_attack",45 if flank else 62)
		if age==(155 if flank else 192):
			_tap("attack")

func _stress_step(i: int) -> void:
	_steer(Vector3(0,0,-1) if i%160<45 else Vector3.ZERO)
	if i%48==0:
		_tap("attack")
	if i%96==24:
		_tap("heavy_attack")
	if i%110==55:
		_tap("dodge")
	_key("guard",i%88>=70 and i%88<79)

func _top_up() -> void:
	while arena.grunts.size()<12:
		var angle: float=TAU*float(stress_spawn_count%12)/12.0
		var radius: float=4.7+float(stress_spawn_count%3)
		var p: Vector3=Vector3(cos(angle)*radius,0,sin(angle)*radius)
		var enemy: Node=arena.spawn_enemy(&"grunt",p)
		if not is_instance_valid(enemy):
			_ok(false,"stress spawn failed")
			break
		stress_spawn_count+=1

func _watch() -> void:
	for enemy: Node in arena.grunts:
		if not is_instance_valid(enemy):
			continue
		var id: int=int(enemy.stable_id)
		if watched.has(id):
			continue
		watched[id]=true
		if enemy.has_signal("hit_taken") and not enemy.hit_taken.is_connected(_enemy_hit):
			enemy.hit_taken.connect(_enemy_hit)

func _enemy_hit(body: Node,event: Dictionary) -> void:
	var amount: float=float(event.get("damage",0.0))
	if amount<=0:
		return
	hits+=1
	events.append({"t":frame_tick,"kind":"target_hit","target":int(body.stable_id),"serial":int(event.get("attack_instance",-1)),
		"style":str(event.get("style_event","")),"damage":amount,"before":event.get("health_before"),"after":event.get("health_after")})

func _damage_event(event: Dictionary) -> void:
	took+=1
	events.append({"t":frame_tick,"kind":"player_damage","attack":str(event.get("attack","")),"damage":event.get("damage"),"outcome":str(event.get("outcome","")),"health":event.get("health")})

func _melee_event(action: CombatAction, accepted: Array[Dictionary]) -> void:
	events.append({"t":frame_tick,"kind":"melee_confirmed","action":str(action.action_id),"hits":accepted.size()})

func _aerial_event(kind: StringName,data: Dictionary) -> void:
	if kind==&"slam_land":
		slam_landings.append(int(data.get("hits",0)))
	events.append({"t":frame_tick,"kind":str(kind),"hits":int(data.get("hits",-1))})

func _sample() -> void:
	var action: Dictionary=runner.snapshot()
	var id: String=str(action.action_id)
	if not id.is_empty() and not actions.has(id):
		actions.append(id)
	var enemies: Array[Dictionary]=[]
	for enemy: Node in arena.grunts:
		if is_instance_valid(enemy):
			var receiver: HitReceiver=enemy.get_node_or_null("HitReceiver")
			if receiver!=null:
				enemies.append({"id":int(enemy.stable_id),"hp":receiver.health,"hits":receiver.hit_count,"state":str(enemy.get_state_label()),"pos":_vec((enemy as Node3D).global_position)})
	var meter: Dictionary=arena.style_meter.snapshot()
	var cam: Camera3D=root.get_camera_3d()
	var row: Dictionary={"t":frame_tick,"physics_tick":Engine.get_physics_frames()-initial_physics_tick,"action":id,"phase":action.phase,"instance":action.instance_id,"action_tick":runner.elapsed_ticks,
		"player_pos":_vec(player.motor.global_position),"hp":player.health,"state":str(player.get_state_label()),"enemies":enemies,
		"style":meter.points,"rank":meter.rank,"combo":meter.combo,"kills":arena.kills,"time_scale":Engine.time_scale}
	if cam!=null:
		row["camera"]={"pos":_vec(cam.global_position),"rotation":_vec(cam.global_rotation),"size":cam.size}
	rows.store_line(JSON.stringify(row))

func _vec(v: Vector3) -> Array[float]:
	return [snappedf(v.x,0.0001),snappedf(v.y,0.0001),snappedf(v.z,0.0001)]

func _stats(samples: Array[float]) -> Dictionary:
	if samples.is_empty():
		return {"n":0,"p95":0.0}
	var v: Array[float]=samples.duplicate()
	v.sort()
	var total: float=0
	for x:float in v:
		total+=x
	return {"n":v.size(),"min":v[0],"median":v[v.size()/2],"p95":v[ceili(v.size()*0.95)-1],"max":v[-1],"mean":total/float(v.size())}
