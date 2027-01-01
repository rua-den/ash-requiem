extends RefCounted
## The three steps of the tide wharf, two local checkpoints and one earned seal. Reflection failures, arrow windows,
## rescue attempts, timeouts and physical HP are transient and never transact here.
const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const DEFAULT_SAVE_PATH := "user://nerissa_r01.cfg"
const SEAL_V := "Nerissa.Seal.V"
const ENDING_ACK := "Nerissa.Ending.Acknowledged"
const FIRST_MAP := 7
const CP := ["M7_SHORE","M7_TOWER","M7_MIRROR"]
const NAMES := ["Black shore","Sunken tower","Mirror causeway"]
const LEG_CPS := ["M7_LEG1","M7_LEG2","M7_LEG3"]
const LEG_NAMES := ["Broken pier","Winch wharf","Levee gate"]
## Steps of the tide wharf cleared (0..Leg.STEPS).
var leg := 0
var rooms := 0
var seal := false
var ending_ack := false
var ending_pending := false
var chapter_complete := false
var save_error: Error = OK
var _loaded := false
var _blocked: Error = OK
var _store: Store

func _init(path: String = "") -> void:
	_store = Store.new(path, "nerissa", "Nerissa R01")
	_loaded = path.is_empty()

func _snapshot() -> Dictionary:
	return {"rooms":rooms,"seal":seal,"ending_ack":ending_ack,"ending_pending":ending_pending,"chapter_complete":chapter_complete,"leg":leg}

func _restore(s: Dictionary) -> void:
	rooms = s.rooms
	seal = s.seal
	ending_ack = s.ending_ack
	ending_pending = s.ending_pending
	chapter_complete = s.chapter_complete
	leg = Leg.read_progress(s, rooms > 0 or chapter_complete)

func _valid(s: Dictionary) -> bool:
	if typeof(s.get("rooms")) != TYPE_INT or s.rooms < 0 or s.rooms > 2:
		return false
	for k: String in ["seal","ending_ack","ending_pending","chapter_complete"]:
		if typeof(s.get(k)) != TYPE_BOOL:
			return false
	if not Leg.valid_progress(s, s.rooms > 0 or s.chapter_complete):
		return false
	return (not s.ending_ack or s.seal) and (not s.ending_pending or s.chapter_complete) and (not s.chapter_complete or (s.seal and s.rooms == 2))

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
	s.leg = 0
	s.chapter_complete = false
	s.ending_pending = false
	return _commit(s)

## One step of the tide wharf, in order.
func accept_leg(step: int) -> bool:
	if step != leg or leg >= Leg.STEPS:
		return false
	var s := _snapshot()
	s.leg = step + 1
	return _commit(s)

func reach_tower() -> bool:
	return rooms == 0 and _next_room(1)

func clear_archer() -> bool:
	return rooms == 1 and _next_room(2)

func _next_room(next: int) -> bool:
	var s := _snapshot()
	s.rooms = next
	s.leg = Leg.STEPS  # the shore is behind the wharf
	return _commit(s)

func subdue() -> bool:
	if rooms != 2 or chapter_complete:
		return false
	var s := _snapshot()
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
	return seal if id == SEAL_V else ending_ack if id == ENDING_ACK else false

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
