class_name AshWeaponDemo
extends Node3D
## "In hand" preview: the selected fighter holds a weapon and loops its real moves. Presentation only: the player
## scene is added with its simulation switched off; this node advances a preview-only ActionRunner clock, and the
## weapon clips, rigs, trails and body animators read it as they would in a fight. No input, hits, sound or saves.

## A move started (or a combo step): the shown title, the input actions that do it and the combo step.
signal move_changed(move: Dictionary, step: int)

const SHELL_NODES: Array[String] = ["HeatShimmer", "FrostAura"]

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
## Long enough for the preview camera to reframe for the next move before it starts.
const PAUSE_TICKS := 48
const FIRST_PAUSE_TICKS := 20
## A combo continues this far into the recovery of the current hit.
const CHAIN_RECOVERY_FRACTION := 0.35
const CHARGE_HOLD_TICKS := 45
const HOME := Vector3(0.0, 0.9, 0.0)

var player: Node
## Stand in the equipped idle stance only (fighter select): no moves are performed.
var idle_only := false
var weapon: WeaponDef
var moves: Array[Dictionary] = []
var move_index := 0
var step := 0
var _wait := FIRST_PAUSE_TICKS
var _held := 0

## The moves a weapon shows, in order. Each: title, note, ids (the actions of one performance), inputs (input actions
## held or pressed in order) and charge (the first action is held, then released into the second).
static func moves_for(def: WeaponDef) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if def == null:
		return out
	var chain: Array[StringName] = def.light_chain.duplicate()
	if chain.is_empty() and def.opener_id != &"":
		chain.append(def.opener_id)
	var ranged := def.is_ranged()
	if not chain.is_empty():
		var title := "Quick shot" if ranged else ("Light combo" if chain.size() > 1 else "Light attack")
		out.append({"title": title, "ids": chain, "inputs": ["attack"], "charge": false, "note": "%d hits" % chain.size() if chain.size() > 1 else ""})
	if def.charge_action_id != &"" and not def.charge_release_ids.is_empty():
		var release := def.charge_release_ids[mini(1, def.charge_release_ids.size() - 1)]
		out.append({"title": "Charged heavy", "ids": [def.charge_action_id, release] as Array[StringName], "inputs": ["heavy_attack"], "charge": true, "note": "hold"})
	elif def.neutral_heavy_id != &"":
		var grapple := def.grapple_action_ids.has(def.neutral_heavy_id)
		out.append({"title": "Grapple" if grapple else "Heavy attack", "ids": [def.neutral_heavy_id] as Array[StringName], "inputs": ["heavy_attack"], "charge": false, "note": ""})
	out.append({"title": "Launcher", "ids": [AshAerialMoveset.LAUNCHER] as Array[StringName], "inputs": ["launcher"], "charge": false, "note": ""})
	if def.dash_action_id != &"":
		out.append({"title": "Dash attack", "ids": [def.dash_action_id] as Array[StringName], "inputs": ["dodge", "attack"], "charge": false, "note": ""})
	return out

## Holds the figure on the dais at the end of every physics tick.
class HomePin extends Node:
	var motor: Node3D

	func _init() -> void:
		process_physics_priority = 100

	func _physics_process(_delta: float) -> void:
		motor.position = HOME

func _init() -> void:
	name = "WeaponDemo"
	# Ahead of the presenter and animators, so they read this tick's action.
	process_physics_priority = -100

## Builds (or re-dresses) the fighter. Call once inside the tree before equip().
func build(fighter: CharacterDef, skin: SkinDef) -> void:
	if player != null or fighter == null:
		return
	player = (load(PLAYER_SCENE) as PackedScene).instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	for path in ["PlayerInput", "MeleeHitbox"]:
		var node := player.get_node_or_null(path)
		if node != null:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	CharacterRegistry.apply_visual(player, fighter, skin)
	# Weapon nodes move the motor after this node's tick (a bow's backstep hop): put it back once they have run.
	var pin := HomePin.new()
	pin.motor = player.motor
	add_child(pin)
	var shield := player.get_node_or_null("Motor/GuardShield") as Node3D
	if shield != null:
		shield.visible = false

func equip(def: WeaponDef) -> bool:
	if player == null or def == null or def == weapon:
		return def == weapon
	for arrow in get_children():
		if arrow != player and not arrow is HomePin:
			arrow.queue_free()
	var loadout := WeaponLoadout.new()
	var slots: Array[WeaponDef] = [def, null]
	loadout.slots = slots
	if not player.set_loadout(loadout):
		return false
	weapon = def
	_hide_shells()
	moves = moves_for(def)
	move_index = 0
	step = 0
	_held = 0
	_wait = FIRST_PAUSE_TICKS
	_announce()
	return true

## Heat / frost shimmer shells read as solid tubes against the preview's dark backdrop. Layers, not visibility,
## because the rig toggles visibility itself.
func _hide_shells() -> void:
	for pattern in SHELL_NODES:
		for node in player.find_children(pattern, "MeshInstance3D", true, false):
			(node as MeshInstance3D).layers = 0

func current_move() -> Dictionary:
	return moves[move_index] if move_index < moves.size() else {}

func _announce() -> void:
	move_changed.emit(current_move(), step)

func _physics_process(_delta: float) -> void:
	if player == null or weapon == null or moves.is_empty() or not is_visible_in_tree():
		return
	var runner: ActionRunner = player.action_runner
	if runner.current_action == null:
		if idle_only:
			pass
		elif _wait > 0:
			_wait -= 1
		else:
			_start(runner, 0)
	else:
		_advance(runner)
	var snapshot: Dictionary = runner.snapshot()
	player.animation_driver.update(snapshot, 0.0)
	player._weapons.notify_action(snapshot)

func _start(runner: ActionRunner, at: int) -> void:
	var ids: Array = current_move()["ids"]
	step = at
	_held = 0
	if not runner.force_start(ids[at]):
		_finish(runner)
		return
	_announce()

func _advance(runner: ActionRunner) -> void:
	var move := current_move()
	var ids: Array = move["ids"]
	var action: CombatAction = runner.current_action
	var charging: bool = move["charge"] and step == 0
	if charging:
		var hold_tick := maxi(ceili(action.startup_seconds * ActionRunner.TICKS_PER_SECOND) - 1, 0)
		if runner.elapsed_ticks >= hold_tick:
			_held += 1
			var ratio := clampf(float(_held) / CHARGE_HOLD_TICKS, 0.0, 1.0)
			player._weapons.rigs_call("on_charge", [1 if ratio > 0.5 else 0, ratio])
			if _held >= CHARGE_HOLD_TICKS:
				player._weapons.rigs_call("on_charge", [0, 0.0])
				_start(runner, 1)
			return
	runner.elapsed_ticks += 1
	var active_end := action.startup_seconds + action.active_seconds
	var elapsed := float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
	var more := step + 1 < ids.size()
	if more and not move["charge"] and elapsed >= active_end + action.recovery_seconds * CHAIN_RECOVERY_FRACTION:
		_start(runner, step + 1)
	elif elapsed >= active_end + action.recovery_seconds:
		_finish(runner)

func _finish(runner: ActionRunner) -> void:
	runner.reset("preview")
	move_index = (move_index + 1) % moves.size()
	step = 0
	_wait = PAUSE_TICKS
	_announce()
