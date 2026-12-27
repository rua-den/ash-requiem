extends RefCounted
## A recovery hint for someone who reached the abyss and then lost/damaged an
## earlier save. The normal title does not spoil the final destination on day one.
const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const NAMES := ["I Veyr","II Garden","III Morthis","IV Bragor","V Nerissa","VI Gharoth","VII Nocthar","VIII Azrakar"]

static func reached_last_region() -> bool:
	var abyss := AzrakarChapter.peek()
	if abyss.save_error == OK and abyss.has_entitlement(AzrakarChapter.Run.SEAL_VIII):
		return true
	var throne := ThroneChapter.peek()
	return throne.save_error != ERR_FILE_NOT_FOUND

static func explanation() -> String:
	if not reached_last_region():
		return ""
	var receipt := Gate.inspect()
	var rows: PackedStringArray = []
	for slot: int in Gate.IDS.size():
		var id := Gate.IDS[slot]
		if receipt.unreadable.has(id):
			rows.append("Restore the unreadable " + NAMES[slot] + " save.")
		elif id in receipt.pending:
			rows.append("Continue " + NAMES[slot] + " to finish its ending.")
		elif id in receipt.missing:
			rows.append("Missing seal: " + NAMES[slot] + ".")
		elif id in receipt.unavailable:
			rows.append("This install is missing the " + NAMES[slot] + " chapter.")
	return "\n".join(rows)
