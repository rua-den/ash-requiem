extends Node3D
## One authentic body per light cycle. A real shape can reach one shared HP ledger;
## hitting a projection never looks up the "right" actor and never returns combat credit.
signal wrong(slot: int)
signal struck(slot: int,loss: float)
signal gallery_cleared
signal yielded
signal lamps(value: float)
signal hit_taken(boss: Node, accepted: Dictionary)
const BossContact := preload("res://game/campaign/feedback/boss_contact.gd")
const RECEIVER_ID: int = 92900
const Form := preload("res://game/campaign/nocthar/boss/shade_form.gd")
const Plan := preload("res://game/campaign/nocthar/logic/vault_plan.gd")
const LIGHT := 272.0
const DIM := 40.0
const WINDUP := 46.0
const RANGE := 4.9
const HALF_WIDTH := 0.66
var forms: Array[Form] = []
var pool := HitReceiver.new()
var stable_id: int = RECEIVER_ID
var _health_panel: Control
var _health_meter: ProgressBar
var count := 0
var cycle := -1
var real_slot := -1
var correct := 0
var mistaken := 0
var read_cycle := -1
var active := false
var darkened := false
var finished := false
var attacking := false
var time := 0.0
var _hold := 0.0
var _seed := 0
var _last_paid := -1
var _player: Node
var _aim: Array[Vector3] = []
var _lanes: Array[Node3D] = []
var _answered := false
var _gallery := false
var lesson := Form.new()
var lesson_t := 0.0

func setup(player: Node,seed_value: int) -> void:
	_player = player
	_seed = seed_value
	pool.max_health = 145.0
	pool.receiver_id = RECEIVER_ID
	pool.team_id = 2
	add_child(pool)
	_build_health_panel()
	if player.has_signal(&"died"):
		player.connect(&"died", _health_panel.hide)
	var host: Node = get_parent()
	if host.has_method(&"bind_campaign_hit_source"):
		host.call(&"bind_campaign_hit_source", self)
	add_child(lesson)
	lesson.configure(-1,Callable())
	lesson.position = Plan.LAMP_HALL+Vector3(-0.9,0,-1.5)
	lesson.rotation.y = -PI/2
	for i in 3:
		var form := Form.new()
		add_child(form)
		form.configure(i,_contact)
		form.dark()
		forms.append(form)
		_aim.append(Vector3.FORWARD)

## One fixed encounter meter for the shared ledger. It never follows a form or
## changes on relight. The tutorial gallery deliberately has no paid health.
func _build_health_panel() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var panel: VBoxContainer = VBoxContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -148.0
	panel.offset_right = 148.0
	panel.offset_top = 19.0
	panel.offset_bottom = 55.0
	panel.add_theme_constant_override("separation", 3)
	var title: Label = Label.new()
	title.text = "N O C T H A R"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", AshUiTheme.serif())
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", AshUiTheme.INK)
	title.add_theme_color_override("font_outline_color", Color("261c1d"))
	title.add_theme_constant_override("outline_size", 4)
	panel.add_child(title)
	_health_meter = ProgressBar.new()
	_health_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_meter.show_percentage = false
	_health_meter.max_value = pool.max_health
	_health_meter.step = 0.0
	_health_meter.custom_minimum_size.y = 7.0
	_health_meter.add_theme_stylebox_override("background", AshUiTheme.style(Color("271c1d"), Color("796051"), 1, 1))
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color("a54641")
	_health_meter.add_theme_stylebox_override("fill", fill)
	panel.add_child(_health_meter)
	_health_panel = panel
	_health_panel.hide()

func lamp_step(delta: float) -> void:
	if lesson_t >= 1: return
	lesson_t = minf(1.0,lesson_t+AshGardenClock.ticks(delta)/66.0)
	lesson.position = (Plan.LAMP_HALL+Vector3(-0.9,0,-1.5)).lerp(Plan.LAMP_HALL+Vector3(0.7,0,-1.5),lesson_t)
	lesson.pose("Walk",fposmod(lesson_t*1.45,1.0))

func finish_lamp() -> void:
	lesson.position = Plan.LAMP_HALL+Vector3(0.7,0,-1.5)
	lesson.pose("Walk",0.47)
	lesson_t = 1.0

func begin(gallery: bool) -> void:
	_gallery = gallery
	active = true
	finished = false
	count = 2 if gallery else 3
	cycle = -1
	real_slot = -1
	_last_paid = -1
	read_cycle = -1
	pool.reset_health()
	_health_meter.value = pool.health
	_health_panel.visible = not gallery
	_clear_lanes()
	for i in 3:
		forms[i].dark()
		forms[i].position = Plan.COLUMNS+Vector3(-2.0 if i==0 else 2.0,0,-1.6) if gallery else Plan.heel_point(i)
	_relight()

func _relight() -> void:
	time = 0
	_hold = 0
	cycle += 1
	darkened = false
	attacking = false
	_answered = false
	read_cycle = -1
	# Real never switches while a cue, contact, punish or footstep is live.
	real_slot = posmod(_seed,count) if cycle == 0 else posmod(real_slot+1+(1 if count == 3 and posmod(cycle+_seed,3)==0 else 0),count)
	for i in count:
		var dir := (_player.motor.global_position-forms[i].global_position) as Vector3
		forms[i].rotation.y = atan2(-dir.x,-dir.z)
		forms[i].relight(i==real_slot)
		forms[i].emphasize(false)
	lamps.emit(1.0)

func observe() -> bool:
	if not active or finished or darkened: return false
	var eye: Vector3 = _player.motor.global_position+Vector3.UP*0.55
	var sole := forms[real_slot].global_position+Vector3.UP*0.16
	if eye.distance_to(sole)>8.8: return false
	if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,sole,1)).is_empty(): return false
	read_cycle = cycle
	forms[real_slot].emphasize(true)
	return true

func advance(delta: float) -> void:
	if not active or finished: return
	var ticks := AshGardenClock.ticks(delta)
	for i in count: forms[i].step(ticks)
	time += ticks
	if darkened:
		if time >= DIM: _relight()
		return
	var attack_at := 108.0
	if not _gallery and time >= attack_at and not _answered:
		if not attacking: _warn()
		_hold += ticks
		if _hold >= WINDUP:
			_attack()
			_clear_lanes()
			attacking = false
			_answered = true
	for i in count:
		if attacking: forms[i].pose("Sword_Attack",0.04+0.39*clampf(_hold/WINDUP,0,1))
		elif _answered and time < attack_at+WINDUP+25: forms[i].pose("Sword_Attack",lerpf(0.43,0.96,clampf((time-attack_at-WINDUP)/25,0,1)))
		else: forms[i].pose("Idle",0.20+0.33*fposmod(time/135,1.0))
	var lit_ticks := LIGHT+108.0 if _gallery and cycle==0 else LIGHT
	if time > lit_ticks-40: lamps.emit(lerpf(1.0,0.13,(time-(lit_ticks-40))/40.0))
	if time >= lit_ticks:
		for i in count: forms[i].dark()
		_clear_lanes()
		lamps.emit(0.08)
		attacking = false
		darkened = true
		time = 0

func _warn() -> void:
	attacking = true
	for i in count:
		var at := forms[i].global_position
		var dir: Vector3 = (_player.motor.global_position-at)*Vector3(1,0,1)
		if dir.length_squared() < 0.01: dir = Vector3.BACK
		_aim[i] = dir.normalized()
		forms[i].rotation.y = AshGardenShape.yaw_of(_aim[i])
		var lane := AshGardenShape.lane(RANGE,HALF_WIDTH,AshGardenShape.material(Color(0.83,0.71,0.56,0.41)))
		add_child(lane)
		lane.global_position = at+Vector3.UP*0.10
		lane.rotation.y = forms[i].rotation.y
		_lanes.append(lane)
func _attack() -> void:
	# The two empty lanes cut dust, not HP. There is no invisible attack outside this same drawn strip.
	var at := forms[real_slot].global_position
	var p: Vector3 = _player.motor.global_position-at
	var dir := _aim[real_slot]
	var along := p.dot(dir)
	if along >= 0.0 and along <= RANGE and absf(p.dot(Vector3(-dir.z,0,dir.x))) <= HALF_WIDTH and p.y < 1.8:
		_player.receive_enemy_attack({"damage":14.0,"attack":"nocthar_true_knife","attacker_position":at,"attacker_id":92900})
func _clear_lanes() -> void:
	for lane in _lanes:
		if is_instance_valid(lane): lane.queue_free()
	_lanes.clear()

func _contact(slot: int,payload: Dictionary) -> Dictionary:
	if not active or darkened or finished or slot < 0 or slot >= count or _player.is_dead(): return {}
	if slot != real_slot:
		mistaken += 1
		forms[slot].miss()
		wrong.emit(slot)
		return {}
	var serial := int(payload.get("attack_instance",-1))
	if serial == _last_paid: return {}
	_last_paid = serial
	correct += 1
	if _gallery:
		stop()
		gallery_cleared.emit()
		return {} # the column lesson is neither a kill nor an XP event
	# Shape IDs remain distinct for the swing query. Accepted combat events name
	# one actual keeper across every relight, so style/event consumers cannot
	# count him as a new fighter just because he now occupies another heel.
	var paid := payload.duplicate()
	paid.receiver_id = pool.receiver_id
	paid.make_read_only()
	var result := pool.apply_damage(paid)
	if result.is_empty(): return {}
	_health_meter.value = pool.health
	BossContact.present(self, forms[slot].global_position + Vector3.UP * 1.02, pool, result)
	struck.emit(slot,float(result.damage))
	if pool.health <= 0:
		stop()
		yielded.emit()
	return result

func stop() -> void:
	active = false
	finished = true
	attacking = false
	_health_panel.hide()
	_clear_lanes()
	for form in forms: form.dark()
	lamps.emit(1.0)
