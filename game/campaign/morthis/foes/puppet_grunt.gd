class_name AshPuppetGrunt
extends AshGrunt
## A dead soldier held up by a string (Morthis plan 2.1): fights like a grunt, but only a cutting hit ends it. The
## string rules live in puppet_strings.gd; this file only forwards to them (puppet_lancer.gd is its twin).

signal went_slack(body)
signal rose(body)
signal cut(body)

const Strings := preload("res://game/campaign/morthis/foes/puppet_strings.gd")

var _strings := Strings.new(self)
## (Vector3) -> bool: true where strings are loose (Kagari's zone).
var still_query: Callable:
	get:
		return _strings.still_query
	set(value):
		_strings.still_query = value
## Plate 0730: cannot be cut from below.
var uncuttable: bool:
	get:
		return _strings.uncuttable
	set(value):
		_strings.uncuttable = value
## () -> Vector3: where its string runs to.
var thread_anchor: Callable:
	get:
		return _strings.anchor
	set(value):
		_strings.anchor = value

func _ready() -> void:
	super._ready()
	_strings.build()

func reset_for_reuse() -> void:
	super.reset_for_reuse()
	_strings.reset()

# ---- strings ----------------------------------------------------------------

func set_holder(h: Node) -> void:
	_strings.set_holder(h)

func is_slack() -> bool:
	return _strings.slack

## Ticks before it stands again (0 when it is not slack).
func slack_ticks_left() -> float:
	return _strings.slack_left if _strings.slack else 0.0

## Sags without being cut and stays down `ticks` (plate 0730 while its keeper kneels).
func drop(ticks: float) -> void:
	_strings.fall()
	_strings.slack_left = ticks

## Stands up now (the toll).
func rise_now() -> void:
	_strings.rise()

## Lies down for good, no soul.
func let_go() -> void:
	_strings.let_go()

## The tug: flung down a drawn lane toward `to` after `tell_ticks`.
func fling(to: Vector3, tell_ticks: float, damage: float) -> bool:
	return _strings.fling(to, tell_ticks, damage)

func is_flung() -> bool:
	return _strings.flung

func adjust_campaign_hit(payload: Dictionary) -> Dictionary:
	return _strings.adjust(payload)

# ---- the living contracts, strung -------------------------------------------

func get_state_label() -> String:
	if _strings.slack:
		return "slack"
	if _strings.flung:
		return "flung"
	return super.get_state_label()

func get_threat() -> Dictionary:
	if not _strings.slack and not _strings.flung:
		return super.get_threat()
	var seconds := _strings.fling_seconds_to_strike()
	return {"threatening": seconds >= 0.0, "seconds_to_strike": seconds,
		"in_cue": seconds >= 0.0 and seconds <= Strings.TUNING.fling_cue_ticks / 60.0, "unblockable": false, "position": global_position}

func presentation_info() -> Dictionary:
	var info := super.presentation_info()
	if _strings.slack and not air.airborne:
		info["phase"] = "dead" # it drops as the dead do; unlike them it stays, strung
	elif _strings.flung:
		info["phase"] = "airborne"
	return info

func stagger(seconds: float) -> void:
	if _strings.slack:
		return
	_strings._stop_fling()
	super.stagger(seconds)

func grapple_response(puller: Node3D, event: Dictionary) -> StringName:
	if _strings.slack or _strings.flung:
		return &"none"
	return super.grapple_response(puller, event)

func _on_hit(event: Dictionary) -> void:
	var was_slack: bool = _strings.slack
	super._on_hit(event)
	if _strings.flung and air.airborne:
		_strings._stop_fling()  # launched off its lane: the air has it now
	if was_slack and state != State.DEAD:
		# Only plate 0730 survives a cut: it stays down and its rise starts over.
		state = State.STAGGER
		return
	_strings.after_hit(event)

func _physics_process(delta: float) -> void:
	_strings.present(delta * 60.0)
	if state != State.DEAD and _strings.slack:
		_strings.tick_slack(delta)
	elif state != State.DEAD and _strings.flung:
		_strings.tick_fling(delta)
	else:
		super._physics_process(delta)

func _apply_visuals() -> void:
	super._apply_visuals()
	if _strings.slack:
		_strings.apply_slack_look()

func _die() -> void:
	if state == State.DEAD:
		return
	var let_down: bool = _strings.let_down
	_strings.on_die()
	super._die()
	if not let_down:
		cut.emit(self)
