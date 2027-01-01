extends RefCounted
## The required leg: three steps a chapter puts on the road in front of its first room. A chapter describes the steps
## in its own folder; this file owns their progress, enemy waves, gates, hazards, checkpoints and retry.
## First user: chapter IV (campaign/bragor/leg/casting_road.gd). A new chapter adds a leg without editing this folder.
##
## 1. RUN (logic/run.gd). The leg's progress is `leg` (0..STEPS = steps cleared), with no revision or schema change:
##        var leg := 0                                  # in _snapshot() as "leg"; start_new() writes 0
##        _valid(s):   Leg.valid_progress(s, moved_on)  # moved_on = s.rooms > 0 or s.chapter_complete
##        _restore(s): leg = Leg.read_progress(s, moved_on)
##        accept_leg(step: int) -> bool                 # only step == leg < STEPS; writes leg = step + 1
##        local_checkpoint() / static checkpoint_name() # name the step being played while leg < STEPS
##    EVERY write that can leave moved_on true must also write leg = STEPS (a room credit does: a kill inside the
##    chapter proves the road to it is behind Kane). Otherwise _valid refuses the whole write. It also means a smoke
##    that builds its save through those credits needs no change.
##
## 2. PLAN: one static func returning a Plan (floors, walls, three Steps, the ground past the last gate). Every
##    coordinate is (x, z) metres with floor height 0 unless the chapter builds its own ground. A Step clears when
##    all of these hold, then its gate opens and its checkpoint is saved:
##      - `foes`: woken by entering `wake`, all dead;
##      - `uses`: every required Use pulled (a Use may call its own wave, and one that is not `required` is a decoy);
##      - `after`: a second wave, sent once `foes` fell and every required Use is pulled, all dead;
##      - `until`: the chapter's own condition (e.g. roots cut), if set;
##      - `goal`: only for a step with none of foes, uses, after or until: Kane stands inside it.
##    A Use's prompt holds exactly one %s; its prop needs set_used(on). Floors are flat at height 0.
##    A step's hazards run only while it is the current step (stop() is also sent to steps not reached yet, so a
##    chapter that shows a cleared state reads run.leg). A hazard factory is func(host: Node3D, player: Node) -> Node;
##    it adds the node under `host` and returns it; the node has start_live() and stop().
##
## 3. ROUTE (extends campaign_route.gd):
##      _init          leg = Leg.new(arena, run, MyRoad.plan())
##      build_art      var road := leg.build(layout)        # floors, walls and gates; dress the returned node,
##                     and drop the chapter floor's own back wall: the last gate takes its place
##      place_player   leg.spawn_point() while leg.active()
##      start          leg.start()                          # after the player exists
##                     the chapter's opening words move to `left` (say them at once only when rooms == 0 and the
##                     leg is not active, e.g. a reload past the last gate)
##      advance        while leg.active(): objective = leg.advance(delta, foot, interact_pressed) and return;
##                     afterwards keep calling it once a tick, so `left` can fire
##      note_death     if leg.owns(body): return leg.note_death(body)
##      recover_fall   if leg.owns(body): leg.recover(body)
##      unique_kills   add leg.kills()
##      include_earlier_maps   on DEFEAT while leg.active(): summary.defeat_tip = leg.defeat_tip()
##
## Retry, death and a cold load restart the current step from its checkpoint: every body in it stands again and every
## Use is unpulled. A fall is the arena's own safe-spot recovery. Leg bodies drop souls that heal and feed Demon Energy
## but carry AshSoulRules.NO_CINDER, so Cinder income does not change.
## Smokes that are not about the leg: Leg.complete(run) before opening the arena (or leg.skip() in a live one).

signal cleared(step: int)
## Kane walked past the last gate after clearing the leg in this live arena.
signal left

const STEPS := 3
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const SAVE_RETRY := 1.0
const FLOOR_THICKNESS := 0.7

class Use:
	var at := Vector3.ZERO
	var reach := 2.2
	## Shown in reach; %s is the Interact binding.
	var prompt := "%s   ·   Use"
	## [[PackedScene, Vector3], ...] called by pulling it.
	var foes: Array = []
	var required := true
	## func(host: Node3D) -> Node3D with set_used(on: bool); presentation only.
	var prop: Callable

class Step:
	## Where Kane starts and retries this step (floor height).
	var spawn := Vector3.ZERO
	var wake := Rect2()
	var foes: Array = []
	var uses: Array[Use] = []
	var after: Array = []
	var until: Callable
	var goal := Rect2()
	var hazards: Array[Callable] = []
	var attackers := 2
	## Facing of woken bodies; PI looks back up the road toward +z.
	var yaw := PI
	## Middle of the gate at the far end of the step; no gate with width 0.
	var gate := Vector3.ZERO
	var gate_width := 0.0
	var hint := ""
	var fight_hint := ""
	var defeat_tip := ""

class Plan:
	var floors: Array[Rect2] = []
	var floor_color := Color("#4d4440")
	## [[centre, size], ...] solid boxes.
	var walls: Array = []
	var wall_color := Color("#362f32")
	var steps: Array[Step] = []
	## Ground past the last gate; entering it emits `left`.
	var beyond := Rect2()

var plan: Plan
var run: RefCounted
var gates: Array[StaticBody3D] = []
var hazards: Array = []  # per step, the nodes its factories built
var props: Array = []  # per step, one node (or null) per Use
var _arena: Node3D
var _host: Node3D
var _living: Dictionary = {}  # body -> home
var _used: Dictionary = {}  # Use index -> true
var _woke := false
var _answered := false
var _attackers := 1
var _kills := 0
var _saving := false
var _retry := 0.0
var _leaving := false
var _bolts_out := false

func _init(arena: Node3D, chapter_run: RefCounted, road: Plan) -> void:
	assert(road.steps.size() == STEPS)
	_arena = arena
	run = chapter_run
	plan = road

# ---- save rules, shared with each chapter's run -------------------------------

## A save from before the leg counts as past it once the chapter has moved on, and starts on it otherwise.
static func read_progress(state: Dictionary, moved_on: bool) -> int:
	return state.get("leg", STEPS if moved_on else 0)

static func valid_progress(state: Dictionary, moved_on: bool) -> bool:
	if not state.has("leg"):
		return true
	var value: Variant = state.leg
	return typeof(value) == TYPE_INT and value >= 0 and value <= STEPS and (not moved_on or value == STEPS)

## Marks every step cleared on a run, through its own transaction.
static func complete(chapter_run: RefCounted) -> bool:
	while chapter_run.leg < STEPS:
		if not chapter_run.accept_leg(chapter_run.leg):
			return false
	return true

# ---- the arena ----------------------------------------------------------------

func build(parent: Node3D) -> Node3D:
	_host = Node3D.new()
	_host.name = "RequiredLeg"
	parent.add_child(_host)
	for i: int in plan.floors.size():
		var area := plan.floors[i]
		var mid := area.get_center()
		_block("Floor%d" % i, Vector3(mid.x, -FLOOR_THICKNESS * 0.5, mid.y),
			Vector3(area.size.x, FLOOR_THICKNESS, area.size.y), plan.floor_color)
	for i: int in plan.walls.size():
		_block("Wall%d" % i, plan.walls[i][0], plan.walls[i][1], plan.wall_color)
	for index: int in STEPS:
		var step := plan.steps[index]
		gates.append(Bars.make(_host, "LegGate%d" % index, step.gate, step.gate_width, 1.15) if step.gate_width > 0.0 else null)
		var built: Array = []
		for use: Use in step.uses:
			built.append(use.prop.call(_host) if use.prop.is_valid() else null)
		props.append(built)
	_show_gates()
	return _host

func start() -> void:
	for step: Step in plan.steps:
		var built: Array = []
		for factory: Callable in step.hazards:
			built.append(factory.call(_host, _arena.player))
		hazards.append(built)
	_run_hazards()

func active() -> bool:
	return run.leg < STEPS

func spawn_point() -> Vector3:
	return plan.steps[mini(run.leg, STEPS - 1)].spawn

func defeat_tip() -> String:
	return plan.steps[mini(run.leg, STEPS - 1)].defeat_tip

func kills() -> int:
	return _kills

## The current step's living bodies.
func foes() -> Array:
	return _living.keys()

func used(index: int) -> bool:
	return _used.has(index)

## One tick. Returns the objective line, or "" once the leg is behind.
func advance(delta: float, foot: Vector3, use_pressed: bool) -> String:
	var flat := Vector2(foot.x, foot.z)
	if active() or _bolts_out:
		_recount_bolts()
	if not active():
		if _leaving and plan.beyond.has_point(flat):
			_leaving = false
			left.emit()
		return ""
	if _saving:
		_retry -= delta
		if _retry <= 0.0:
			_commit()
		if _saving:
			return "SAVE FAILED   /   RETRYING"
		return ""
	if _arena.player.is_dead():
		return ""
	var step := plan.steps[run.leg]
	if not _woke and not step.foes.is_empty() and step.wake.has_point(flat):
		_woke = true
		_send(step, step.foes)
	var prompt := _offer(step, foot, use_pressed)
	var first_wave_met := _woke or step.foes.is_empty()
	if not _answered and not step.after.is_empty() and first_wave_met and _pulled_all(step) and _living.is_empty():
		_answered = true
		_send(step, step.after)
	if _done(step, flat):
		_commit()
		return ""
	if not prompt.is_empty():
		return prompt
	if not _living.is_empty():
		return step.fight_hint
	var required := step.uses.filter(func(use: Use) -> bool: return use.required).size()
	if required > 1:
		return "%s   ·   %d/%d" % [step.hint, _pulled(step), required]
	return step.hint

## A campaign caster holds an attack turn for each bolt it looses and leaves the recount to the map. Without it
## two shots leave every later body unable to strike. Runs on until the last bolt of the road has gone.
func _recount_bolts() -> void:
	var bolts := 0
	for child: Node in _arena.get_children():
		if child is AshCasterBolt and not child.is_queued_for_deletion():
			bolts += 1
	_arena.director.reserved_threats = bolts
	_bolts_out = bolts > 0

func owns(body: Node) -> bool:
	return _living.has(body)

func note_death(body: Node) -> Dictionary:
	if not _living.has(body) or not body.is_dead():
		return {"accepted": false, "soul_awarded": false}
	_living.erase(body)
	# A body that burst by itself is no kill, and drops no soul that would take the flag off this pooled body.
	if body.has_meta(AshBurster.SELF_BURST):
		body.remove_meta(AshSoulRules.NO_CINDER)
	else:
		_kills += 1
	if _living.is_empty():
		_arena.director.max_attackers = _attackers
	return {"accepted": true, "soul_awarded": true}

func recover(body: Node3D) -> void:
	var home: Vector3 = _living[body]
	body.global_position = home
	body.set_meta(&"veyr_ground", home.y)
	body.reset_physics_interpolation()

## Clears the whole leg in a live arena (test and skip helper): stands its bodies down and saves it done.
func skip() -> bool:
	for body: Node in _living.keys():
		body.remove_meta(AshSoulRules.NO_CINDER)
		_arena.despawn_enemy(body)
	if not _living.is_empty():
		_arena.director.max_attackers = _attackers
	_living.clear()
	var done := complete(run)
	_show_gates()
	_run_hazards()
	return done

# ---- inside -------------------------------------------------------------------

func _pulled(step: Step) -> int:
	var count := 0
	for index: int in _used:
		if step.uses[index].required:
			count += 1
	return count

func _pulled_all(step: Step) -> bool:
	for index: int in step.uses.size():
		if step.uses[index].required and not _used.has(index):
			return false
	return true

## The prompt of the Use in reach; a press on the ground pulls it. None is offered while a wave stands.
func _offer(step: Step, foot: Vector3, pressed: bool) -> String:
	if not _living.is_empty():
		return ""
	for index: int in step.uses.size():
		var use := step.uses[index]
		if _used.has(index) or Vector2(foot.x - use.at.x, foot.z - use.at.z).length() > use.reach:
			continue
		if pressed and bool(_arena.player.motor.is_on_floor()):
			_used[index] = true
			var prop: Node = props[run.leg][index]
			if prop != null:
				prop.call("set_used", true)
			if not use.foes.is_empty():
				_send(step, use.foes)
			return ""
		return use.prompt % AshCampaignInteract.label()
	return ""

func _done(step: Step, flat: Vector2) -> bool:
	if not _living.is_empty() or not _pulled_all(step):
		return false
	if not step.foes.is_empty() and not _woke:
		return false
	if not step.after.is_empty() and not _answered:
		return false
	if step.until.is_valid():
		return bool(step.until.call())
	if step.foes.is_empty() and step.uses.is_empty() and step.after.is_empty():
		return step.goal.has_point(flat)
	return true

func _send(step: Step, wave: Array) -> void:
	if _living.is_empty():
		_attackers = _arena.director.max_attackers
		_arena.director.reset()
		_arena.player.begin_wave()
		_arena.souls.begin_wave()
	_arena.director.max_attackers = step.attackers
	for row: Array in wave:
		var at: Vector3 = row[1]
		var body: Node3D = _arena._spawn_grunt(row[0], at)
		body.set_meta(&"veyr_ground", at.y)
		body.set_meta(AshSoulRules.NO_CINDER, true)
		body.rotation.y = step.yaw
		_living[body] = at

## Publishes the step. The gate stays shut until the save is whole; a failed write is tried again.
func _commit() -> void:
	var index: int = run.leg
	_saving = true
	if not run.accept_leg(index):
		_retry = SAVE_RETRY
		return
	_saving = false
	_woke = false
	_answered = false
	_used.clear()
	_leaving = run.leg == STEPS
	_show_gates()
	_run_hazards()
	var at: String = run.local_checkpoint()
	_arena.hud.flash("CHECKPOINT   /   " + String(run.checkpoint_name(at)).to_upper(), 1.6)
	if _arena.logger != null:
		_arena.logger.log_checkpoint(at)
	cleared.emit(index)

func _show_gates() -> void:
	for index: int in gates.size():
		if gates[index] != null:
			gates[index].call("set_closed", run.leg <= index)

func _run_hazards() -> void:
	for index: int in hazards.size():
		for node: Node in hazards[index]:
			node.call("start_live" if index == run.leg else "stop")

func _block(label: String, at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	_host.add_child(body)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	var geometry := BoxMesh.new()
	geometry.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = geometry
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material_override = material
	body.add_child(mesh)
