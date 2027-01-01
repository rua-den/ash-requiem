extends RefCounted
## A forge run is the three steps of the casting road, two cleared rooms, an inspected blade mark, a subdued smith and
## an acknowledged ending. Store publishes the whole transition or nothing; Seal IV lasts across replays.
const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const DEFAULT_SAVE_PATH := "user://bragor_r01.cfg"
const SEAL_IV := "Bragor.Seal.IV"
const ENDING_ACK := "Bragor.Ending.Acknowledged"
const FIRST_MAP := 6
const ACTORS := [["sentry", "smith"], ["shield", "winder"]]
const CPS := ["M6_ENTRY", "M6_PRESS", "M6_ANVIL"]
const NAMES := ["Cold foundry", "Stamping press", "Scarred anvil"]
const LEG_CPS := ["M6_LEG1", "M6_LEG2", "M6_LEG3"]
const LEG_NAMES := ["Casting channels", "Casting floor", "Release sluice"]

## Steps of the casting road cleared (0..Leg.STEPS).
var leg := 0

var rooms := 0
var mark_seen := false
var seal := false
var ending_pending := false
var ending_ack := false
var chapter_complete := false
var save_error: Error = OK
var credited: Dictionary = {}
var _store: Store
var _read := false
var _blocked: Error = OK

func _init(path: String = "") -> void:
	_store = Store.new(path, "bragor", "Bragor R01")
	_read = path.is_empty()

func _snapshot() -> Dictionary:
	return {"rooms": rooms, "mark_seen": mark_seen, "seal": seal, "ending_pending": ending_pending, "ending_ack": ending_ack,
		"chapter_complete": chapter_complete, "credited": credited.duplicate(), "leg": leg}

func _valid(s: Dictionary) -> bool:
	if typeof(s.get("rooms")) != TYPE_INT or s.rooms < 0 or s.rooms > ACTORS.size() or typeof(s.get("credited")) != TYPE_DICTIONARY:
		return false
	for key: String in ["mark_seen", "seal", "ending_pending", "chapter_complete"]:
		if typeof(s.get(key)) != TYPE_BOOL:
			return false
	if typeof(s.get("ending_ack", false)) != TYPE_BOOL or (s.get("ending_ack", false) and not s.seal):
		return false
	if (s.mark_seen and s.rooms != 2) or (s.chapter_complete and not (s.mark_seen and s.seal)) or (s.ending_pending and not s.chapter_complete):
		return false
	if not Leg.valid_progress(s, s.rooms > 0 or s.chapter_complete):
		return false
	for id: Variant in s.credited:
		if typeof(id) != TYPE_STRING or typeof(s.credited[id]) != TYPE_BOOL or not s.credited[id]:
			return false
		if id not in ACTORS[0] + ACTORS[1] or (id in ACTORS[1] and s.rooms == 0):
			return false
	for room: int in s.rooms:
		for id: String in ACTORS[room]:
			if not s.credited.has(id):
				return false
	return true

func _restore(s: Dictionary) -> void:
	rooms = s.rooms
	mark_seen = s.mark_seen
	seal = s.seal
	chapter_complete = s.chapter_complete
	ending_pending = s.ending_pending
	ending_ack = s.get("ending_ack", false) or (s.chapter_complete and not s.ending_pending)
	credited = s.credited.duplicate()
	leg = Leg.read_progress(s, rooms > 0 or chapter_complete)

func load_save() -> Error:
	var record := _store.read()
	save_error = record.error
	if save_error == OK and not _valid(record.state):
		save_error = ERR_FILE_CORRUPT
	_read = true
	_blocked = OK if save_error in [OK, ERR_FILE_NOT_FOUND] else save_error
	if save_error == OK:
		_restore(record.state)
	return save_error

func _write(s: Dictionary) -> bool:
	if not _read:
		load_save()
	save_error = _blocked if _blocked != OK else _store.write(s)
	if save_error == OK:
		_restore(s)
	return save_error == OK

func start_new() -> bool:
	if not _read:
		load_save()
	return _write({"rooms": 0, "mark_seen": false, "seal": seal, "chapter_complete": false,
		"ending_pending": false, "ending_ack": ending_ack, "credited": {}, "leg": 0})

## One step of the casting road, in order.
func accept_leg(step: int) -> bool:
	if step != leg or leg >= Leg.STEPS:
		return false
	var s := _snapshot()
	s.leg = step + 1
	return _write(s)

## Room clear and the last credit commit together. Earlier partial credits survive a wipe,
## but enemies in a partial room all respawn and must all fall again for the door to open.
func accept_actor(room: int, id: String, last: bool) -> bool:
	if room != rooms or room < 0 or room >= ACTORS.size() or id not in ACTORS[room]:
		return false
	var s := _snapshot()
	s.credited[id] = true
	s.leg = Leg.STEPS  # a kill in the foundry proves the road to it is behind
	if last:
		for other: String in ACTORS[room]:
			if not s.credited.has(other):
				return false
		s.rooms += 1
	return _write(s)

func inspect_mark() -> bool:
	if rooms != 2:
		return false
	if mark_seen:
		return true
	var s := _snapshot()
	s.mark_seen = true
	return _write(s)

func subdue() -> bool:
	if not mark_seen or chapter_complete:
		return false
	var s := _snapshot()
	s.seal = true
	s.chapter_complete = true
	s.ending_pending = true
	return _write(s)

func finish_ending() -> bool:
	if not chapter_complete:
		return false
	if not ending_pending:
		return true
	var s := _snapshot()
	s.ending_pending = false
	s.ending_ack = true
	return _write(s)

func local_checkpoint() -> String:
	return LEG_CPS[leg] if leg < Leg.STEPS else CPS[rooms]

static func checkpoint_name(id: String) -> String:
	var step := LEG_CPS.find(id)
	if step >= 0:
		return LEG_NAMES[step]
	var i := CPS.find(id)
	return NAMES[i] if i >= 0 else ""

func has_entitlement(id: String) -> bool:
	return (id == SEAL_IV and seal) or (id == ENDING_ACK and ending_ack)

func set_aside_unreadable_save() -> bool:
	if _blocked == OK:
		return false
	var source: String = _store.read().get("source", "")
	if source.is_empty():
		return false
	save_error = DirAccess.rename_absolute(source, "%s.unreadable-%d-%d" % [source, Time.get_unix_time_from_system(), Time.get_ticks_usec()])
	if save_error == OK:
		_blocked = OK
	return save_error == OK
