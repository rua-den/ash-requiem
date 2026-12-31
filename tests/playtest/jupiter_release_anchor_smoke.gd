extends SceneTree
## Actual Lab jump/attack inputs and the existing synchronous bow_shot log,
## which fires after BowArrow.spawn sets world transform and before any flight.
## Run --fixed-fps 20, 30 and 60. Sample after the real render-process callback,
## even headless: no presenter calls, fake arrow, forced action or teleport.

const ARENA := preload("res://game/playtest/playtest_arena.tscn")

class AfterFrame extends Node:
	signal finished(delta: float)
	func _process(delta: float) -> void:
		finished.emit(delta)

var _arena: Node
var _player: Node
var _after: AfterFrame
var _releases: Dictionary = {}
var _arrows: Dictionary = {}
var _checks: int = 0
var _failures: Array[String] = []
var _frame: int = 0
var _last_delta: float = 0.0
var _contacts: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, why: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(why)
		print("FAIL ", why)

func _key(action: String, down: bool) -> void:
	var code: Key = InputSettings.current_key(StringName(action))
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _on_weapon_log(kind: String, data: Dictionary) -> void:
	if kind != "bow_shot":
		return
	var volley: Dictionary = {"action":str(data.action),"expected":int(data.arrows),"actual":0,"ids":[],"aimed":bool(data.aimed)}
	for arrow: BowArrow in get_nodes_in_group(BowArrow.GROUP):
		var id: int = arrow.get_instance_id()
		if _arrows.has(id):
			continue
		_check(arrow.age_ticks == 0,"weapon log captures true spawn before flight")
		var forward: Vector3 = -arrow.global_basis.z
		var flat: Vector3 = Vector3(forward.x,0.0,forward.z).normalized()
		_arrows[id] = {"origin":arrow.global_position,"flat":flat,"index":arrow.arrow_index,"instance":arrow.instance_id,
			"glow":arrow.spec.glow,"snap_seen":false,"wake_seen":false,"wake_sampled":false,"max_count":0,"offset_m":-1.0,
			"arc_error_m":-1.0,"first_age":-1}
		volley.ids.append(id)
		volley.actual += 1
		_releases[arrow.instance_id] = volley
	_check(volley.actual == volley.expected and volley.expected > 0, "actual release log and live arrow count agree")
	print("JUPITER_RELEASE action=",volley.action," arrows=",volley.actual," aimed=",volley.aimed)

func _watch() -> void:
	for arrow: BowArrow in get_nodes_in_group(BowArrow.GROUP):
		var id: int = arrow.get_instance_id()
		if not _arrows.has(id):
			continue
		var row: Dictionary = _arrows[id]
		var wake: AshTrailRibbon = arrow.get_node_or_null("Trail/Wake") as AshTrailRibbon
		var snap: AshTrailRibbon = arrow.get_node_or_null("Trail/Snap") as AshTrailRibbon
		if wake != null:
			row.wake_sampled = row.wake_sampled or wake.count > 0
			row.wake_seen = row.wake_seen or wake.visible
		if snap == null or not snap.visible:
			continue
		if not row.snap_seen:
			row.snap_seen = true
			row.first_age = arrow.age_ticks
			row.max_count = snap.count
			var radius: float = AshArrowTrail.SNAP_RADIUS * (1.0 + 0.6 * clampf(float(row.glow)-1.0,0.0,1.0))
			var sample: Vector4 = snap._points[snap._head]
			var actual: Vector3 = Vector3(sample.x,sample.y,sample.z) - (row.flat as Vector3).rotated(Vector3.UP,AshArrowTrail.SNAP_HALF_ANGLE)*radius
			row.offset_m = actual.distance_to(row.origin)
			# All still-live arc controls must reconstruct the same launch point
			# and heading. Read the real shader's ordered ring, newest first.
			var error: float = 0.0
			for j: int in snap.count:
				var index: int = AshArrowTrail.SNAP_POINTS-1-j
				var k: float = float(index)/float(AshArrowTrail.SNAP_POINTS-1)
				var expected: Vector3 = (row.origin as Vector3) + (row.flat as Vector3).rotated(Vector3.UP,
					lerpf(-AshArrowTrail.SNAP_HALF_ANGLE,AshArrowTrail.SNAP_HALF_ANGLE,k))*radius
				var v: Vector4 = snap._points[(snap._head+j)%AshTrailRibbon.MAX_POINTS]
				error=maxf(error,Vector3(v.x,v.y,v.z).distance_to(expected))
			row.arc_error_m=error
		row.max_count=maxi(row.max_count,snap.count)

func _run() -> void:
	IsolatedUserConfig.begin("jupiter_release_anchor")
	InputSettings.reset_to_defaults()
	PlaytestSession.mode=PlaytestSession.Mode.LAB
	PlaytestSession.fixed_seed=43
	PlaytestSession.intro_seen=true
	PlaytestSession.tutorial=false
	PlaytestSession.endless=false
	seed(43)
	_check(CharacterRegistry.select(&"ronin") and WeaponRegistry.save_loadout([&"bow"]), "ordinary Kane Jupiter loadout")
	_arena=ARENA.instantiate()
	root.add_child(_arena)
	current_scene=_arena
	_after=AfterFrame.new()
	_after.process_priority=100000
	root.add_child(_after)
	for i: int in 360:
		await _after.finished
		if _arena.ready_ok:
			break
	_check(_arena.ready_ok and _arena.grunts.size()==5, "normal authored practice arena")
	if not _arena.ready_ok:
		quit(1)
		return
	_player=_arena.player
	_player.weapon_log.connect(_on_weapon_log)
	for enemy: Node in _arena.grunts:
		if enemy.has_signal("hit_taken"):
			enemy.hit_taken.connect(func(_body: Node, event: Dictionary) -> void:
				if float(event.get("damage",0.0))>0.0:
					_contacts+=1)
	for i: int in 120:
		_frame=i
		if i==20:
			_key("jump",true)
		if i==22:
			_key("jump",false)
		if i in [25,65,95]:
			_key("attack",true)
		if i in [27,67,97]:
			_key("attack",false)
		_last_delta=await _after.finished
		_watch()
	var air: int = 0
	var ground: int = 0
	for volley: Dictionary in _releases.values():
		var count: int = 0
		var wakes: int = 0
		if volley.action=="air_light_1":
			air+=1
			_check(volley.actual==3,"real aerial shot has three independent arrows")
		elif volley.action=="bow_light":
			ground+=1
			_check(volley.actual==1 and volley.aimed,"actual soft-aim ground shot")
		for id: int in volley.ids:
			var row: Dictionary=_arrows[id]
			count+=int(row.snap_seen)
			wakes+=int(row.wake_sampled)
			_check(row.snap_seen==(row.index==0),"only projectile zero draws the release snap")
			if row.index==0:
				_check(row.offset_m>=0.0 and row.offset_m<0.002 and row.arc_error_m>=0.0 and row.arc_error_m<0.002,
					"release arc at original launch origin and yaw, not render-time projectile")
			_check(row.wake_sampled,"each actual projectile keeps its own flight wake")
			print("JUPITER_SAMPLE instance=",row.instance," index=",row.index," age=",row.first_age,
				" snap=",row.snap_seen," points=",row.max_count," origin_error_m=",row.offset_m,
				" arc_error_m=",row.arc_error_m," wake_samples=",row.wake_sampled," wake_visible=",row.wake_seen)
		_check(count==1 and wakes==volley.expected,"one release effect per volley, wake per arrow")
	_check(air>=1 and ground>=1 and _contacts>0,"native aerial and ground release, real accepted target damage")
	print("JUPITER_RELEASE_ANCHOR checks=",_checks," failures=",_failures," render_delta=",_last_delta," air=",air," ground=",ground," contacts=",_contacts)
	IsolatedUserConfig.end()
	quit(0 if _failures.is_empty() else 1)
