extends RefCounted
## No Seal IX. World consequences are monotone. rooms records the current dramatic
## replay; a voluntary replay does not re-arm the Cradle or issue another order.
const Store:=preload("res://game/campaign/garden/logic/run_store.gd")
const DEFAULT_SAVE_PATH:="user://throne_r01.cfg"
const FIRST_MAP:=11
const COMPLETE:="Throne.PartI.Complete"
const ENDING_ACK:=COMPLETE
const CP:=["M11_EIGHT","M11_DUEL","M11_WINGS","M11_ORDER","M11_RETREAT","M11_QUIET"]
const NAMES:=["Eight earned grooves","Before the throne","Stone wings","Awaiting your order","The withdrawal","Part I complete"]
var rooms:=0
var withdrawal_ordered:=false
var cradle_released:=false
var part_i_complete:=false
var chapter_complete:bool:
	get: return rooms==5
var ending_pending:bool:
	get: return rooms==4
var crown_held:bool:
	get: return rooms>=3
var save_error:Error=OK
var _store:Store
var _loaded:=false
var _blocked:Error=OK
func _init(path:String="")->void:
	_store=Store.new(path,"throne","Throne R01")
	_loaded=path.is_empty()
func _snapshot()->Dictionary:
	return {"rooms":rooms,"withdrawal_ordered":withdrawal_ordered,"cradle_released":cradle_released,"part_i_complete":part_i_complete}
func _restore(s:Dictionary)->void:
	rooms=s.rooms
	withdrawal_ordered=s.withdrawal_ordered
	cradle_released=s.cradle_released
	part_i_complete=s.part_i_complete
func _valid(s:Dictionary)->bool:
	if typeof(s.get("rooms"))!=TYPE_INT or s.rooms<0 or s.rooms>5: return false
	for k:String in ["withdrawal_ordered","cradle_released","part_i_complete"]:
		if typeof(s.get(k))!=TYPE_BOOL: return false
	if s.withdrawal_ordered!=s.cradle_released or (s.part_i_complete and not s.withdrawal_ordered): return false
	if s.rooms>=4 and not s.withdrawal_ordered: return false
	if not s.part_i_complete and s.withdrawal_ordered and s.rooms!=4: return false
	return s.rooms!=5 or s.part_i_complete
func load_save()->Error:
	var record:=_store.read()
	_loaded=true
	save_error=record.error
	if save_error==OK:
		if _valid(record.state): _restore(record.state)
		else: save_error=ERR_FILE_CORRUPT
	_blocked=OK if save_error in [OK,ERR_FILE_NOT_FOUND] else save_error
	return save_error
func _commit(s:Dictionary)->bool:
	if not _loaded: load_save()
	save_error=_blocked if _blocked!=OK else _store.write(s)
	if save_error==OK: _restore(s)
	return save_error==OK
func start_new()->bool:
	if not _loaded: load_save()
	if rooms in [3,4] and not part_i_complete: return false
	var s:=_snapshot()
	s.rooms=0
	return _commit(s)
func _next(from:int,to:int)->bool:
	if rooms!=from: return false
	var s:=_snapshot()
	s.rooms=to
	return _commit(s)
func pass_gate()->bool: return _next(0,1)
func break_stone()->bool: return _next(1,2)
func take_crown()->bool: return _next(2,3)
func order_withdrawal()->bool:
	if rooms!=3: return false
	var s:=_snapshot()
	s.rooms=4
	s.withdrawal_ordered=true
	s.cradle_released=true
	return _commit(s)
func finish_ending()->bool:
	if rooms==5 and part_i_complete: return true
	if rooms!=4 or not withdrawal_ordered or not cradle_released: return false
	var s:=_snapshot()
	s.rooms=5
	s.part_i_complete=true
	return _commit(s)
func local_checkpoint()->String: return CP[rooms]
static func checkpoint_name(id:String)->String:
	var idx:=CP.find(id)
	return NAMES[idx] if idx>=0 else ""
func has_entitlement(id:String)->bool: return id==COMPLETE and part_i_complete
func set_aside_unreadable_save()->bool:
	if _blocked==OK: return false
	var source:String=_store.read().get("source","")
	if source.is_empty(): return false
	save_error=DirAccess.rename_absolute(source,"%s.unreadable-%d-%d"%[source,Time.get_unix_time_from_system(),Time.get_ticks_usec()])
	if save_error==OK: _blocked=OK
	return save_error==OK
