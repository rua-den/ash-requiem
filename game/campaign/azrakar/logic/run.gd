extends RefCounted
## Surrender is not rescue. A cold reopen there never rewinds the fight or synthesizes a held guard.
const Store := preload("res://game/campaign/garden/logic/run_store.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
const DEFAULT_SAVE_PATH := "user://azrakar_r01.cfg"
const SEAL_VIII := "Azrakar.Seal.VIII"
const ENDING_ACK := "Azrakar.Ending.Acknowledged"
const FIRST_MAP := 10
const CP := ["M10_PILLARS","M10_SLAB","M10_GATE","M10_SURRENDER","M10_COVER"]
const NAMES := ["Fossil pillars","Memory slab","Eight sockets","Dropped weapon","Sheltered soldier"]
const LEG_CPS := ["M10_LEG1","M10_LEG2","M10_LEG3"]
const LEG_NAMES := ["Falling palms","Held road","Broken relief"]
## Steps of the slope road cleared (0..Leg.STEPS).
var leg := 0
var rooms := 0
var ladder := false
var surrender_side := 0
var seal := false
var ending_ack := false
var ending_pending := false
var chapter_complete := false
var save_error: Error = OK
var _loaded := false
var _blocked: Error = OK
var _store: Store

func _init(path: String = "") -> void:
	_store = Store.new(path, "azrakar", "Azrakar R01")
	_loaded = path.is_empty()

func _snapshot() -> Dictionary:
	return {"rooms":rooms,"surrender_side":surrender_side,"ladder":ladder,"seal":seal,"ending_ack":ending_ack,"ending_pending":ending_pending,"chapter_complete":chapter_complete,"leg":leg}

func _restore(s: Dictionary) -> void:
	surrender_side = s.surrender_side
	ladder = s.ladder
	rooms = s.rooms
	seal = s.seal
	ending_ack = s.ending_ack
	ending_pending = s.ending_pending
	chapter_complete = s.chapter_complete
	leg = Leg.read_progress(s, rooms > 0 or chapter_complete)

func _valid(s: Dictionary) -> bool:
	if typeof(s.get("rooms")) != TYPE_INT or s.rooms < 0 or s.rooms > 4:
		return false
	if typeof(s.get("surrender_side"))!=TYPE_INT or (s.rooms<3 and s.surrender_side!=0) or (s.rooms>=3 and s.surrender_side not in [-1,1]): return false
	for k: String in ["ladder","seal","ending_ack","ending_pending","chapter_complete"]:
		if typeof(s.get(k)) != TYPE_BOOL:
			return false
	if not Leg.valid_progress(s, s.rooms > 0 or s.chapter_complete):
		return false
	return (s.rooms != 4 or s.chapter_complete) and (not s.ladder or s.rooms >= 1) and (not s.ending_ack or s.seal) and (not s.ending_pending or s.chapter_complete) and (not s.chapter_complete or (s.seal and s.rooms == 4))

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
	s.ladder = false
	s.surrender_side = 0
	s.chapter_complete = false
	s.ending_pending = false
	s.leg = 0
	return _commit(s)

## One step of the slope road, in order.
func accept_leg(step: int) -> bool:
	if step != leg or leg >= Leg.STEPS:
		return false
	var s := _snapshot()
	s.leg = step + 1
	return _commit(s)

func cross_pillars() -> bool:
	return rooms == 0 and _next_room(1)

func read_slab() -> bool:
	return rooms == 1 and _next_room(2)

func _next_room(next: int) -> bool:
	var s := _snapshot()
	s.rooms = next
	s.leg = Leg.STEPS  # progress in the abyss proves the road to it is behind
	return _commit(s)

func open_ladder() -> bool:
	if rooms < 1 or ladder: return false
	var s := _snapshot()
	s.ladder = true
	return _commit(s)

func subdue(side: int = -1) -> bool:
	if rooms != 2 or side not in [-1,1]: return false
	var s := _snapshot()
	s.rooms = 3
	s.leg = Leg.STEPS
	s.surrender_side = side
	return _commit(s)

func save_soldier() -> bool:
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
	return seal if id == SEAL_VIII else ending_ack if id == ENDING_ACK else false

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
