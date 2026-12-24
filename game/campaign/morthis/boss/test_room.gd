extends "res://game/campaign/morthis/foes/test_room.gd"
## Morthis without the route (run this scene with F6): the grey room with him in it and a stub that raises the strings
## he asks for. At the last knot, U (Kagari's button) marks it and the arrow flies three seconds later.

const MORTHIS := preload("res://game/campaign/morthis/boss/morthis.tscn")
const HESITATION_TICKS := 180

@export var with_boss := true
var boss: AshMorthis
var _mark_left := -1
## Filled by the signals, for the smoke.
var subdued_count := 0
var knots := 0

func _ready() -> void:
	demo = false
	super._ready()
	if with_boss:
		add_boss()
		if get_tree().current_scene == self:
			place_player(Vector3(0, 0, 6))
			boss.begin()

## A fresh Morthis, set up as the route does it.
func add_boss(extra := 0) -> AshMorthis:
	boss = MORTHIS.instantiate() as AshMorthis
	boss.setup(player, director, 900, 1.0, Vector3.ZERO)
	boss.extra_strings = extra
	boss.string_spots = [Vector3(-4, 0, -1), Vector3(4, 0, -1), Vector3(-5, 0, 3), Vector3(5, 0, 3)]
	add_child(boss)
	boss.global_position = Vector3(0, 0, -5)
	boss.wants_string.connect(_on_wants_string)
	boss.phase_changed.connect(func(p: int) -> void: note("phase %d" % p))
	boss.opened.connect(func() -> void: note("open"))
	boss.attack_started.connect(func(a: StringName) -> void: note("attack %s" % a))
	boss.last_knot.connect(func(_at: Vector3) -> void:
		knots += 1
		note("last knot"))
	boss.subdued.connect(func(_who: AshMorthis) -> void:
		subdued_count += 1
		note("subdued")
		enemies.erase(boss)
		player.set_target_candidates(enemies))
	enemies.append(boss)
	player.set_target_candidates(enemies)
	return boss

func remove_boss() -> void:
	if boss != null:
		enemies.erase(boss)
		boss.queue_free()
		boss = null
	_mark_left = -1

func _on_wants_string(at: Vector3, kind: String, tag: String) -> void:
	note("string %s %s" % [kind, tag])
	var raised := spawn("pike" if kind == "lancer" else "puppet", at)
	boss.string_raised(raised)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _mark_left > 0:
		_mark_left -= 1
		if _mark_left == 0 and boss != null:
			boss.knot_cut()

## Kagari's mark, stubbed: the hesitation, then the arrow.
func mark_knot() -> void:
	if boss != null and boss.state == AshMorthis.State.LAST_KNOT and _mark_left < 0:
		_mark_left = HESITATION_TICKS

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("character_ability"):
		mark_knot()
