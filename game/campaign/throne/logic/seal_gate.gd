extends RefCounted
## Read-only authority for the eight seal gate. The public entry point accepts no inventory,
## count, supplied receipt, state override, or save path. Each slot comes from its own fully
## validated chapter run. No throne scene or future chapter script is preloaded here.

const IDS: Array[String] = [
	"Veyr.Seal.I",
	"Garden.Seal.II",
	"Morthis.Seal.III",
	"Bragor.Seal.IV",
	"Nerissa.Seal.V",
	"Gharoth.Seal.VI",
	"Nocthar.Seal.VII",
	"Azrakar.Seal.VIII",
]
const ADAPTERS: Array[String] = [
	"res://game/campaign/veyr_chapter.gd",
	"res://game/campaign/garden/garden_chapter.gd",
	"res://game/campaign/morthis/morthis_chapter.gd",
	"res://game/campaign/bragor/bragor_chapter.gd",
	"res://game/campaign/nerissa/nerissa_chapter.gd",
	"res://game/campaign/gharoth/gharoth_chapter.gd",
	"res://game/campaign/nocthar/nocthar_chapter.gd",
	"res://game/campaign/azrakar/azrakar_chapter.gd",
]
const ACKS: Array[String] = [
	"", "",
	"Morthis.Ending.Acknowledged",
	"Bragor.Ending.Acknowledged",
	"Nerissa.Ending.Acknowledged",
	"Gharoth.Ending.Acknowledged",
	"Nocthar.Ending.Acknowledged",
	"Azrakar.Ending.Acknowledged",
]
const DEFERRED_III := "Morthis.Ending.Deferred"

class Receipt:
	var id: String
	var error: Error
	var owned: bool
	var acknowledged: bool
	func _init(p_id: String, p_error: Error = OK, p_owned: bool = false, p_ack: bool = false) -> void:
		id = p_id
		error = p_error
		owned = p_owned
		acknowledged = p_ack

class Verdict:
	## earned contains actual seal IDs, including an earned seal whose first ending
	## remains pending. Such a seal lights its slot but does not grant gate access.
	var earned: Array[String] = []
	var missing: Array[String] = []
	var pending: Array[String] = []
	var unavailable: Array[String] = []
	var unreadable: Dictionary[String, int] = {}
	var malformed: bool = false

	func ready() -> bool:
		return earned.size() == 8 and missing.is_empty() and pending.is_empty() \
			and unavailable.is_empty() and unreadable.is_empty() and not malformed

## Each invocation cold-reads its eight owners. Never cache a successful verdict across a
## scene, file error, replay, or user-requested save reset. Never write/migrate during a read.
static func inspect() -> Verdict:
	var receipts: Array[Receipt] = []
	for slot: int in IDS.size():
		receipts.append(_read_owner(slot))
	return _assess(receipts)

static func _read_owner(slot: int) -> Receipt:
	var id := IDS[slot]
	if not ResourceLoader.exists(ADAPTERS[slot]):
		return Receipt.new(id, ERR_UNAVAILABLE)
	var adapter := load(ADAPTERS[slot]) as GDScript
	if adapter == null:
		return Receipt.new(id, ERR_FILE_CORRUPT)
	var run: RefCounted
	if slot == 0:
		# Veyr predates peek(). Construct its normal owner against the current
		# chapter path; load_save validates the complete snapshot, not just one key.
		run = VeyrChapter.Run.new(VeyrChapter.save_path)
		run.call("load_save")
	else:
		# The fixed path is resolved only after the chapter is implemented. This
		# avoids a preload dependency from the gate to a future or current throne.
		run = adapter.call("peek") as RefCounted
	if run == null or not run.has_method("has_entitlement"):
		return Receipt.new(id, ERR_INVALID_DATA)
	var error: Error = int(run.get("save_error")) as Error
	if error != OK:
		return Receipt.new(id, error)
	var owned: bool = run.call("has_entitlement", id)
	if not owned:
		return Receipt.new(id, OK, false, false)
	var acknowledged := true
	if slot == 1:
		# Kagari's rebirth persists through Garden replay; a later pending
		# rebirth does not revoke the already-earned companion.
		acknowledged = run.get("kagari_reborn") == true
	elif slot == 2:
		# Same compatibility rule as BragorChapter.unlocked. The 0.8.6 save
		# can be an already-acknowledged replay without the new entitlement.
		# Modern first-ending Replay explicitly writes DEFERRED instead.
		acknowledged = bool(run.call("has_entitlement", ACKS[slot])) or \
			(not bool(run.get("ending_pending")) and not bool(run.call("has_entitlement", DEFERRED_III)))
	elif slot > 2:
		acknowledged = bool(run.call("has_entitlement", ACKS[slot]))
	return Receipt.new(id, OK, true, acknowledged)

## Deterministic classification, private so game entry always uses inspect().
## One position is bound to one owner; repeated or foreign ID receipts cannot
## substitute for a missing seal. More than eight receipts never opens the gate.
static func _assess(receipts: Array[Receipt]) -> Verdict:
	var result := Verdict.new()
	result.malformed = receipts.size() != IDS.size()
	for slot: int in IDS.size():
		var id := IDS[slot]
		if slot >= receipts.size() or receipts[slot] == null:
			result.missing.append(id)
			continue
		var receipt := receipts[slot]
		if receipt.id != id:
			result.malformed = true
			result.unreadable[id] = ERR_INVALID_DATA
			continue
		match receipt.error:
			OK:
				if receipt.owned:
					result.earned.append(id)
					if not receipt.acknowledged:
						result.pending.append(id)
				else:
					result.missing.append(id)
			ERR_FILE_NOT_FOUND:
				result.missing.append(id)
			ERR_UNAVAILABLE:
				result.unavailable.append(id)
			_:
				result.unreadable[id] = receipt.error
	return result
