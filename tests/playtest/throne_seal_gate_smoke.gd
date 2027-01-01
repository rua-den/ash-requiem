extends SmokeBase
## Deterministic contract and authentic owner-read fixtures, not a campaign
## traversal or a substitute for the final physical throne-door acceptance.
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
var paths: Array[String] = []
var old_paths: Array[String] = []

func _run() -> void:
	_check_classifier()
	_check_existing_owner_readers()
	_finish("THRONE_SEAL_GATE_SMOKE")

func _good() -> Array[Gate.Receipt]:
	var receipts: Array[Gate.Receipt] = []
	for id: String in Gate.IDS:
		receipts.append(Gate.Receipt.new(id, OK, true, true))
	return receipts

func _check_classifier() -> void:
	var proof := Gate._assess(_good())
	_check(proof.ready() and proof.earned == Gate.IDS, "exact eight owner slots")
	for slot: int in Gate.IDS.size():
		var records := _good()
		records[slot] = Gate.Receipt.new(Gate.IDS[slot], ERR_FILE_NOT_FOUND)
		proof = Gate._assess(records)
		_check(not proof.ready() and proof.missing == [Gate.IDS[slot]], "missing %s holds gate" % Gate.IDS[slot])
		records[slot] = Gate.Receipt.new(Gate.IDS[slot], ERR_FILE_CORRUPT, true, true)
		proof = Gate._assess(records)
		_check(not proof.ready() and proof.unreadable.get(Gate.IDS[slot]) == ERR_FILE_CORRUPT,
			"corrupt %s cannot supply proof" % Gate.IDS[slot])
		records[slot] = Gate.Receipt.new(Gate.IDS[slot], OK, true, false)
		proof = Gate._assess(records)
		_check(not proof.ready() and proof.pending == [Gate.IDS[slot]], "first ending pending: %s" % Gate.IDS[slot])
		records[slot] = Gate.Receipt.new(Gate.IDS[(slot+1)%Gate.IDS.size()], OK, true, true)
		_check(not Gate._assess(records).ready(), "duplicate/foreign seal cannot fill %s" % Gate.IDS[slot])
	var extras := _good()
	extras.append(Gate.Receipt.new("Malachar.Seal.IX", OK, true, true))
	_check(not Gate._assess(extras).ready() and not Gate._assess(extras).earned.has("Malachar.Seal.IX"),
		"ninth seal never accepted")
	var wrong := _good()
	wrong[0] = Gate.Receipt.new("Veyr.VesperForgeShard", OK, true, true)
	_check(not Gate._assess(wrong).ready(), "chest entitlement never replaces a seal")

func _check_existing_owner_readers() -> void:
	# A retained seal in an otherwise fresh run is a valid replay snapshot
	# for these owners. Create only isolated fixtures, not the real profile.
	old_paths.assign([VeyrChapter.save_path, GardenChapter.save_path, MorthisChapter.save_path,
		BragorChapter.save_path, NerissaChapter.save_path, GharothChapter.save_path,
		NoctharChapter.save_path, AzrakarChapter.save_path])
	for i: int in 8:
		paths.append("user://throne-gate-%d-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec(), i])
	VeyrChapter.save_path = paths[0]
	GardenChapter.save_path = paths[1]
	MorthisChapter.save_path = paths[2]
	BragorChapter.save_path = paths[3]
	NerissaChapter.save_path = paths[4]
	GharothChapter.save_path = paths[5]
	NoctharChapter.save_path = paths[6]
	AzrakarChapter.save_path = paths[7]
	var absent := Gate.inspect()
	_check(not absent.ready() and absent.missing == Gate.IDS, "all eight actual owner files absent and no precreated proof")
	var v := VeyrChapter.Run.new(paths[0])
	var g := GardenChapter.Run.new(paths[1])
	var m := MorthisChapter.Run.new(paths[2])
	var b := BragorChapter.Run.new(paths[3])
	var n := NerissaChapter.Run.new(paths[4])
	var h := GharothChapter.Run.new(paths[5])
	var d := NoctharChapter.Run.new(paths[6])
	var a := AzrakarChapter.Run.new(paths[7])
	var runs: Array[RefCounted] = [v,g,m,b,n,h,d,a]
	# Legacy/retained replay snapshots from the five preceding chapter owners.
	for slot: int in 5:
		_check(Gate._read_owner(slot).error == ERR_FILE_NOT_FOUND, "missing actual owner %d" % slot)
		var run := runs[slot]
		var record: Dictionary = run.call("_snapshot")
		if slot <= 2:
			record.entitlements[Gate.IDS[slot]] = true
			if slot == 1:
				record.kagari_reborn = true
		else:
			record.seal = true
			record.ending_ack = true
		_check(run.get("_store").write(record) == OK, "isolated replay record %d" % slot)
		var before := FileAccess.get_sha256(paths[slot])
		var receipt := Gate._read_owner(slot)
		_check(receipt.error == OK and receipt.owned and receipt.acknowledged, "validated retained seal %d (III legacy)" % slot)
		_check(before == FileAccess.get_sha256(paths[slot]), "peek did not migrate/write %d" % slot)
	var verdict := Gate.inspect()
	_check(not verdict.ready() and verdict.earned.size() == 5 and verdict.missing == Gate.IDS.slice(5),
		"partial five-seal journey never opens final gate")
	# Exercise the actual later owners' state transactions instead of minting
	# their seals in a fixture. Physical game traversal is separately tested.
	var cuts: Dictionary = {}
	for key: StringName in h.Source.ROOTS:
		cuts[key] = true
	_check(h.start_new() and h.clear_demo() and h.free_first_cart() and h.rescue_food(cuts,true) and h.subdue(),
		"VI real store transactions reach first pending ending")
	_check(Gate.inspect().pending == [Gate.IDS[5]] and not ThroneChapter.unlocked(),
		"VI own seal is pending before first acknowledgement")
	_check(h.finish_ending() and h.start_new(), "VI own ending acknowledgement survives replay")
	_check(d.start_new() and d.read_lamp() and d.clear_columns() and d.subdue(), "VII owner subdues at unopened case")
	_check(Gate.inspect().missing.has(Gate.IDS[6]), "VII subdual alone cannot prove its exact seal")
	_check(d.open_case() and Gate.inspect().pending == [Gate.IDS[6]],
		"VII mandatory case alone leaves ending pending")
	_check(d.finish_ending() and d.start_new(), "VII own ending acknowledgement survives replay")
	_check(a.start_new() and a.cross_pillars() and a.read_slab() and a.subdue(-1),
		"VIII owner records the surrendered moment without a seal")
	_check(Gate.inspect().missing == [Gate.IDS[7]] and not ThroneChapter.unlocked(),
		"VIII zero-HP surrender cannot open the throne")
	_check(a.save_soldier(), "VIII own rescue transaction earns its seal")
	var first_eight := Gate.inspect()
	_check(first_eight.earned == Gate.IDS and first_eight.pending == [Gate.IDS[7]]
		and not first_eight.ready() and not ThroneChapter.unlocked(), "all eight seals present but first VIII ending pending")
	_check(a.finish_ending(), "VIII acknowledgement unlock step")
	_check(Gate.inspect().ready() and ThroneChapter.unlocked(), "all eight validated owner files open actual throne adapter")
	_check(a.start_new() and a.cross_pillars() and a.read_slab() and a.subdue(1) and a.save_soldier()
		and Gate.inspect().ready(), "VIII prior acknowledgement persists even through later pending replay")
	_check(a.finish_ending() and a.start_new(), "return VIII replay fixture to starting checkpoint")
	_check_all_owner_failures(runs)
	var raw: Dictionary = g.get("_store").read().state
	raw.entitlements = {}
	_check(g.get("_store").write(raw) == OK and Gate._read_owner(1).error == ERR_FILE_CORRUPT,
		"raw reborn flag without exact II seal fails normal owner validation")
	raw = v.get("_store").read().state
	raw.map = "7"
	_check(v.get("_store").write(raw) == OK and Gate._read_owner(0).error == ERR_FILE_CORRUPT,
		"raw seal with invalid map does not prove I")
	raw = m.get("_store").read().state
	raw.entitlements[MorthisChapter.Run.ENDING_DEFERRED] = true
	_check(m.get("_store").write(raw) == OK, "modern deferred III replay fixture")
	var deferred := Gate._read_owner(2)
	_check(deferred.error == OK and deferred.owned and not deferred.acknowledged, "first-ending replay did not acknowledge III")
	raw.entitlements.erase(MorthisChapter.Run.ENDING_DEFERRED)
	raw.entitlements[MorthisChapter.Run.ENDING_ACK] = true
	_check(m.get("_store").write(raw) == OK and Gate._read_owner(2).acknowledged, "durable III ack")
	raw.entitlements["Fake.Seal.VIII"] = true
	_check(m.get("_store").write(raw) == OK and Gate._read_owner(2).error == ERR_FILE_CORRUPT, "foreign ID corrupts validated III snapshot")
	raw = n.get("_store").read().state
	raw.rooms = 2
	raw.leg = 3
	raw.ending_ack = false
	raw.chapter_complete = true
	raw.ending_pending = true
	_check(n.get("_store").write(raw) == OK, "first pending V ending fixture")
	var pending := Gate._read_owner(4)
	_check(pending.error == OK and pending.owned and not pending.acknowledged, "sealing V before ending cannot open final gate")
	raw.ending_ack = true
	_check(n.get("_store").write(raw) == OK and Gate._read_owner(4).acknowledged,
		"previous acknowledgement survives pending replay")
	VeyrChapter.save_path = old_paths[0]
	GardenChapter.save_path = old_paths[1]
	MorthisChapter.save_path = old_paths[2]
	BragorChapter.save_path = old_paths[3]
	NerissaChapter.save_path = old_paths[4]
	GharothChapter.save_path = old_paths[5]
	NoctharChapter.save_path = old_paths[6]
	AzrakarChapter.save_path = old_paths[7]
	for path: String in paths:
		DirAccess.remove_absolute(path)


func _hashes() -> Dictionary[String,String]:
	var result: Dictionary[String,String] = {}
	for path: String in paths:
		result[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
	return result

## Exercise all actual chapter readers one by one under the real eight-ID
## gate, never the classifier alone. Temporary missing/malformed files are
## deliberately produced only in this isolated fixture and restored exactly.
func _check_all_owner_failures(runs: Array[RefCounted]) -> void:
	var original := _hashes()
	_check(Gate.inspect().ready() and ThroneChapter.unlocked() and _hashes() == original,
		"positive full-owner reads never write any of the eight files")
	for i: int in 8:
		var id := Gate.IDS[i]
		var path := paths[i]
		var held := path + ".held"
		var saved := DirAccess.rename_absolute(path,held)
		_check(saved == OK, "isolate missing owner %s" % id)
		if saved != OK:
			continue
		var before := _hashes()
		var proof := Gate.inspect()
		_check(not proof.ready() and not ThroneChapter.unlocked() and proof.missing == [id]
			and proof.earned.size() == 7 and proof.unreadable.is_empty(), "real missing owner denies gate: %s" % id)
		_check(_hashes() == before and FileAccess.get_sha256(held) == original[path],
			"missing read creates nothing and touches no other owner: %s" % id)
		_check(DirAccess.rename_absolute(held,path) == OK and _hashes() == original,
			"restore exact original missing-owner bytes: %s" % id)
		var store: Variant = runs[i].get("_store")
		var record: Dictionary = store.read().state
		record["map" if i < 3 else "rooms"] = "not an integer"
		saved = DirAccess.rename_absolute(path,held)
		_check(saved == OK, "isolate original before malformed fixture: %s" % id)
		if saved != OK:
			continue
		_check(store.write(record) == OK, "write deliberately malformed owner snapshot: %s" % id)
		before = _hashes()
		proof = Gate.inspect()
		_check(not proof.ready() and not ThroneChapter.unlocked() and proof.unreadable.get(id) == ERR_FILE_CORRUPT
			and proof.unreadable.size() == 1 and proof.earned.size() == 7 and proof.missing.is_empty(),
			"real malformed typed snapshot denies gate by correct owner: %s" % id)
		_check(_hashes() == before and FileAccess.get_sha256(held) == original[path],
			"corrupt read does not overwrite the invalid file or any other owner: %s" % id)
		_check(DirAccess.remove_absolute(path) == OK and DirAccess.rename_absolute(held,path) == OK
			and Gate.inspect().ready() and _hashes() == original, "byte-exact restore reopens real gate: %s" % id)
