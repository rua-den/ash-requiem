extends RefCounted
## Case and subdual are separate commits: a restart after the fight returns to the closed courier case.
const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const DEFAULT_SAVE_PATH := "user://nocthar_r01.cfg"
const SEAL_VII := "Nocthar.Seal.VII"
const ENDING_ACK := "Nocthar.Ending.Acknowledged"
const FIRST_MAP := 9
const CP := ["M9_LAMP","M9_COLUMNS","M9_LIFT","M9_CASE","M9_CASE_OPEN"]
const NAMES := ["Lamp hall","Column gallery","Last lift","Courier case","Unsealed case"]
const LEG_CPS := ["M9_LEG1","M9_LEG2","M9_LEG3"]
const LEG_NAMES := ["Dark lamps","Column alley","Lamp square"]
## Steps of the lamp street cleared (0..Leg.STEPS).
var leg := 0
var rooms := 0
var balcony := false
var seal := false
var ending_ack := false
var ending_pending := false
var chapter_complete := false
var save_error: Error = OK
var _loaded := false
var _blocked: Error = OK
var _store: Store

func _init(path: String = "") -> void:
	_store = Store.new(path, "nocthar", "Nocthar R01")
	_loaded = path.is_empty()

func _snapshot() -> Dictionary:
	return {"rooms":rooms,"balcony":balcony,"seal":seal,"ending_ack":ending_ack,"ending_pending":ending_pending,"chapter_complete":chapter_complete,"leg":leg}

func _restore(s: Dictionary) -> void:
	balcony = s.balcony
	rooms = s.rooms
	seal = s.seal
	ending_ack = s.ending_ack
	ending_pending = s.ending_pending
	chapter_complete = s.chapter_complete
	leg = Leg.read_progress(s, rooms > 0 or chapter_complete)

func _valid(s: Dictionary) -> bool:
	if typeof(s.get("rooms")) != TYPE_INT or s.rooms < 0 or s.rooms > 4:
		return false
	for k: String in ["balcony","seal","ending_ack","ending_pending","chapter_complete"]:
		if typeof(s.get(k)) != TYPE_BOOL:
			return false
	if not Leg.valid_progress(s, s.rooms > 0 or s.chapter_complete):
		return false
	return (s.rooms != 4 or s.chapter_complete) and (not s.balcony or s.rooms >= 1) and (not s.ending_ack or s.seal) and (not s.ending_pending or s.chapter_complete) and (not s.chapter_complete or (s.seal and s.rooms == 4))

func load_save() -> Error:
	var record := _store.read()
	_loaded = true
	save_error = record.error
	if save_error == OK:
		if _valid(record.state):
			_restore(record.state)
		else:
			save_error = ERR_FILE_CORRUPT
	_blocked = OK if save_error in [OK,ERR_FILE_NOT_FOUND] else save_error
	return save_error

func _commit(s: Dictionary) -> bool:
	if not _loaded:
		load_save()
	save_error = _blocked if _blocked != OK else _store.write(s)
	if save_error == OK:
		_restore(s)
	return save_error == OK

func start_new() -> bool:
	if not _loaded:
		load_save()
	var s := _snapshot()
	s.rooms = 0
	s.balcony = false
	s.chapter_complete = false
	s.ending_pending = false
	s.leg = 0
	return _commit(s)

## One step of the lamp street, in order.
func accept_leg(step: int) -> bool:
	if step != leg or leg >= Leg.STEPS:
		return false
	var s := _snapshot()
	s.leg = step + 1
	return _commit(s)

func read_lamp() -> bool:
	return rooms == 0 and _next_room(1)

func clear_columns() -> bool:
	return rooms == 1 and _next_room(2)

func _next_room(next: int) -> bool:
	var s := _snapshot()
	s.rooms = next
	s.leg = Leg.STEPS # a room of the vault proves the street to it is behind
	return _commit(s)

func read_balcony() -> bool:
	if rooms < 1 or balcony: return false
	var s := _snapshot()
	s.balcony = true
	return _commit(s)

func subdue() -> bool:
	return rooms == 2 and _next_room(3)

func open_case() -> bool:
	if rooms != 3 or chapter_complete:
		return false
	var s := _snapshot()
	s.rooms = 4
	s.leg = Leg.STEPS
	s.seal = true
	s.chapter_complete = true
	s.ending_pending = true
	return _commit(s)

func finish_ending() -> bool:
	if not chapter_complete:
		return false
	if not ending_pending:
		return true
	var s := _snapshot()
	s.ending_pending = false
	s.ending_ack = true
	return _commit(s)

func local_checkpoint() -> String:
	return LEG_CPS[leg] if leg < Leg.STEPS else CP[rooms]

static func checkpoint_name(id: String) -> String:
	var step := LEG_CPS.find(id)
	if step >= 0:
		return LEG_NAMES[step]
	var idx := CP.find(id)
	return NAMES[idx] if idx >= 0 else ""

func has_entitlement(id: String) -> bool:
	return seal if id == SEAL_VII else ending_ack if id == ENDING_ACK else false

func set_aside_unreadable_save() -> bool:
	if _blocked == OK:
		return false
	var source: String = _store.read().get("source","")
	if source.is_empty():
		return false
	save_error = DirAccess.rename_absolute(source,"%s.unreadable-%d-%d" % [source,Time.get_unix_time_from_system(),Time.get_ticks_usec()])
	if save_error == OK:
		_blocked = OK
	return save_error == OK
