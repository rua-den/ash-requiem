extends RefCounted
## Only a resolved rescue persists. Positions, partial feeders and flying arrows never become a cold-start victory.
const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const DEFAULT_SAVE_PATH := "user://gharoth_r01.cfg"
const SEAL_VI := "Gharoth.Seal.VI"
const ENDING_ACK := "Gharoth.Ending.Acknowledged"
const FIRST_MAP := 8
const CP := ["M8_BRANCH","M8_CART","M8_GROVE","M8_SHELL"]
const NAMES := ["Forked roots","Ration cart","Supply road","Split shell"]
var rooms := 0
var guard_bits := 0
var road := false
const Source := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
var seal := false
var ending_ack := false
var ending_pending := false
var chapter_complete := false
var save_error: Error = OK
var _loaded := false
var _blocked: Error = OK
var _store: Store

func _init(path: String = "") -> void:
	_store = Store.new(path, "gharoth", "Gharoth R01")
	_loaded = path.is_empty()

func _snapshot() -> Dictionary:
	return {"rooms":rooms,"guard_bits":guard_bits,"road":road,"seal":seal,"ending_ack":ending_ack,"ending_pending":ending_pending,"chapter_complete":chapter_complete}

func _restore(s: Dictionary) -> void:
	guard_bits = s.guard_bits
	road = s.road
	rooms = s.rooms
	seal = s.seal
	ending_ack = s.ending_ack
	ending_pending = s.ending_pending
	chapter_complete = s.chapter_complete

func _valid(s: Dictionary) -> bool:
	if typeof(s.get("rooms")) != TYPE_INT or s.rooms < 0 or s.rooms > 3:
		return false
	if typeof(s.get("guard_bits")) != TYPE_INT or s.guard_bits not in [0,1,2,3] or (s.rooms < 1 and s.guard_bits != 0):
		return false
	for k: String in ["road","seal","ending_ack","ending_pending","chapter_complete"]:
		if typeof(s.get(k)) != TYPE_BOOL:
			return false
	return (not s.ending_ack or s.seal) and (not s.ending_pending or s.chapter_complete) and (not s.chapter_complete or (s.seal and s.rooms == 3))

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
	s.guard_bits = 0
	s.road = false
	s.chapter_complete = false
	s.ending_pending = false
	return _commit(s)

func clear_demo() -> bool:
	return rooms == 0 and _next_room(1)

func free_first_cart() -> bool:
	return rooms == 1 and _next_room(2)

func _next_room(next: int) -> bool:
	var s := _snapshot()
	s.rooms = next
	return _commit(s)

func claim_guard(index: int) -> bool:
	if rooms < 1 or index not in [0,1] or guard_bits & (1 << index): return false
	var s := _snapshot()
	s.guard_bits |= 1 << index
	return _commit(s)

func repair_road() -> bool:
	if rooms != 2 or road: return false
	var s := _snapshot()
	s.road = true
	return _commit(s)

func rescue_food(cuts: Dictionary, cleared_wheel: bool) -> bool:
	if rooms != 2 or not cleared_wheel or cuts.size() != 3: return false
	for key: StringName in Source.ROOTS:
		if cuts.get(key) != true: return false
	return _next_room(3)

func subdue() -> bool:
	if rooms != 3 or chapter_complete:
		return false
	var s := _snapshot()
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
	return "M8_STATION" if road and rooms == 2 else CP[rooms]

static func checkpoint_name(id: String) -> String:
	if id == "M8_STATION": return "Rescue station"
	var idx := CP.find(id)
	return NAMES[idx] if idx >= 0 else ""

func has_entitlement(id: String) -> bool:
	return seal if id == SEAL_VI else ending_ack if id == ENDING_ACK else false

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
