class_name AshSoulDirector
extends Node
## Glue between the arena, the player and AshSoulRules. Spawns pickups on enemy death, feeds the rules the
## player's absorb press each physics tick, roots the player during the short wind-up and credits each soul's
## reward when it arrives.

signal absorbed(souls: int, heal: float)
signal absorb_started
signal absorb_lost(reason: String)
## Telemetry only (playtest log): nothing in combat listens to these.
signal soul_dropped(soul_id: int, value: int, enemy_id: int, live: int)
## `cause` is "timeout" or "cap" (evicted by a newer soul).
signal soul_expired(soul_id: int, cause: String, live: int)
## A fresh absorb press that started nothing: "absorbing", "busy" or "no_soul".
signal absorb_refused(reason: String)
## Offered souls reached their taker (Morthis).
signal offered(souls: int, value: int)

const TUNING_PATH := "res://game/souls/soul_tuning.tres"
const EDGE_WINDOW_TICKS := 8

var rules: AshSoulRules
var player: Node
var tick := 0
var _pickups: Dictionary = {}
var _taker: Node3D

func _init() -> void:
	rules = AshSoulRules.new(SkillRuntime.soul_tuning(load(TUNING_PATH) as AshSoulTuning))

## Call when a wave starts (re-arms the once-per-wave Issen-kill heal).
func begin_wave() -> void:
	rules.begin_wave()

func bind_player(p_player: Node) -> void:
	player = p_player
	if player != null and player.has_signal("damaged"):
		player.connect("damaged", _on_player_damaged)

## Switches offering on for this run: holding absorb past the wind-up sends the souls to `taker` (a Node3D with
## offer_ticks(), can_take_offer() and offer(value)). Works on a copy of the tuning; null switches it off again.
func offer_to(taker: Node3D) -> void:
	_taker = taker
	rules.tuning = rules.tuning.duplicate() as AshSoulTuning
	rules.tuning.offer_ticks = int(taker.call("offer_ticks")) if taker != null else 0

## Call from the arena's enemy-death listener.
func on_enemy_died(enemy: Node3D) -> void:
	# Enemies are recycled by AshEnemyPool: consume the flags so the next life does not inherit them.
	var pulled := enemy.has_meta(&"chain_pulled")
	var issen_kill := enemy.has_meta(&"issen_kill")
	var no_cinder := enemy.has_meta(AshSoulRules.NO_CINDER)
	enemy.remove_meta(&"chain_pulled")
	enemy.remove_meta(&"issen_kill")
	enemy.remove_meta(AshSoulRules.NO_CINDER)
	var lifetime_bonus := rules.tuning.chain_pull_soul_lifetime_ticks if pulled else 0
	var value := rules.value_for(enemy is AshElite)
	var before := _grounded_ids()
	var id := rules.spawn(enemy.global_position, value, tick, lifetime_bonus, issen_kill, no_cinder)
	var enemy_id: Variant = enemy.get("stable_id")
	soul_dropped.emit(id, value, int(enemy_id) if enemy_id != null else -1, rules.souls.size())
	_report_gone(before, [], "cap")
	_sync_pickups()

func _physics_process(_delta: float) -> void:
	tick += 1
	if player == null or not is_instance_valid(player):
		return
	var motor := player.get_node_or_null("Motor") as Node3D
	var collector: Node = player.get("collector")
	if motor == null or collector == null:
		return
	var now := int(collector.get("collector_tick"))
	var pressed := false
	while not collector.consume_edge(&"absorb_souls", "pressed", now - EDGE_WINDOW_TICKS, now).is_empty():
		pressed = true
	var held: bool = collector.get_held(&"absorb_souls")
	var was_absorbing := rules.absorbing
	var can_act := _can_act(was_absorbing)
	var grounded := _grounded_ids()
	rules.can_offer = is_instance_valid(_taker) and bool(_taker.call("can_take_offer"))
	var result := rules.step(tick, motor.global_position, pressed, held, can_act)
	_report_gone(grounded, result["ids"], "timeout")
	if pressed and String(result["event"]) != "started":
		absorb_refused.emit("absorbing" if was_absorbing else ("busy" if not can_act else "no_soul"))
	match String(result["event"]):
		"started":
			absorb_started.emit()
		"lost":
			absorb_lost.emit("lost")
	if int(result["souls"]) > 0:
		_apply_reward(float(result["heal"]))
		absorbed.emit(int(result["souls"]), float(result["heal"]))
	if int(result["offered"]) > 0:
		if is_instance_valid(_taker):
			_taker.call("offer", int(result["offered_value"]))
		offered.emit(int(result["offered"]), int(result["offered_value"]))
	_set_rooted(rules.absorbing)
	_sync_pickups(motor.global_position)

## Ids of souls still on the ground: the only ones the rules can expire or evict.
func _grounded_ids() -> Array[int]:
	var ids: Array[int] = []
	for soul in rules.souls:
		if int(soul["arrive_tick"]) < 0:
			ids.append(int(soul["id"]))
	return ids

## Reports the grounded souls of `before` that are gone and were not collected (`arrived`).
func _report_gone(before: Array[int], arrived: Array, cause: String) -> void:
	if before.is_empty():
		return
	var live: Dictionary = {}
	for soul in rules.souls:
		live[int(soul["id"])] = true
	for id in before:
		if not live.has(id) and not arrived.has(id):
			soul_expired.emit(id, cause, rules.souls.size())

func _can_act(was_absorbing: bool) -> bool:
	if player == null or bool(player.call("is_dead")):
		return false
	if was_absorbing:
		return true
	var label := String(player.call("get_state_label"))
	return label == "idle" or label == "move"

func _on_player_damaged(result: Dictionary) -> void:
	if String(result.get("outcome", "")) == "hit" and rules.interrupt():
		_set_rooted(false)
		absorb_lost.emit("hit")

func _apply_reward(heal: float) -> void:
	var hp := float(player.get("health"))
	player.set("health", minf(hp + heal, float(player.get("max_health"))))

func _set_rooted(value: bool) -> void:
	if player != null and is_instance_valid(player):
		player.set("absorbing", value)

func _sync_pickups(target: Vector3 = Vector3.INF) -> void:
	var live: Dictionary = {}
	var progress := rules.absorb_progress(tick)
	for soul in rules.souls:
		var id := int(soul["id"])
		live[id] = true
		var pickup: AshSoulPickup = _pickups.get(id)
		if pickup == null:
			pickup = AshSoulPickup.new()
			pickup.soul_id = id
			add_child(pickup)
			pickup.global_position = soul["pos"]
			_pickups[id] = pickup
		var left := float(int(soul["expire_tick"]) - tick) / float(maxi(rules.tuning.lifetime_ticks, 1))
		var flight := rules.flight_progress(soul, tick)
		if flight >= 0.0 and target != Vector3.INF:
			var goal := _taker.global_position if soul.get("offer", false) and is_instance_valid(_taker) else target
			pickup.fly(soul["pos"], goal, flight, rules.tuning.flight_curve)
		else:
			pickup.present(left, progress, tick)
	for id in _pickups.keys():
		if not live.has(id):
			(_pickups[id] as Node).queue_free()
			_pickups.erase(id)
