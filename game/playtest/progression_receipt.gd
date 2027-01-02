extends RefCounted
## A display snapshot of committed transitions, never a second payout. Freezes nested values
## as well as their containers; no live profile, observer or mutable summary is shared with UI.
static func freeze(summary: Dictionary, observer: AshMasteryObserver, unlocks: Array[StringName],
		mode: String, run_id: String, chapter_cinders: int) -> Dictionary:
	var failures: Array[StringName] = []
	var weapons: Dictionary = observer.committed_rows() if observer != null else {}
	if observer != null and observer.has_pending():
		failures.append(&"weapon_mastery")
	var style: Dictionary = summary.get("chapter_style", {})
	var chapter_best := {}
	if style.get("style_unsaved", false):
		failures.append(&"chapter_style")
	elif style.get("is_new_best", false):
		chapter_best = {"rank": style.rank, "best": style.best}
	if style.get("reward_unsaved", false):
		failures.append(&"chapter_reward")
	if summary.get("progression_save_failed", false):
		failures.append(&"economy")
	var economy: Dictionary = summary.get("economy", {})
	var bank: Dictionary = economy.get("cinders", {})
	var cinders := int(bank.get("total", 0))
	var style_mastery := {}
	for id: String in economy.get("mastery", {}):
		var entry: Dictionary = economy.mastery[id]
		if int(entry.xp) > 0:
			style_mastery[id] = entry.duplicate(true)
	var record: Dictionary = summary.get("record", {})
	if record.get("save_failed", false):
		failures.append(&"record")
	var score: Dictionary = record.duplicate(true) if int(record.get("place", 0)) > 0 else {}
	var receipt := {"mode": mode, "run_id": run_id, "chapter": summary.get("chapter", &""),
		"outcome": summary.get("outcome", ""), "weapon_mastery": weapons, "weapon_unlocks": unlocks.duplicate(),
		"chapter_cinders": chapter_cinders, "chapter_best": chapter_best, "score_cinders": cinders,
		"style_mastery": style_mastery, "record": score, "failed": failures,
		"has_delta": not (weapons.is_empty() and unlocks.is_empty() and chapter_cinders == 0 and chapter_best.is_empty()
			and cinders == 0 and style_mastery.is_empty() and score.is_empty())}
	_lock(receipt)
	return receipt

static func _lock(value: Variant) -> void:
	if value is Dictionary:
		for item: Variant in value.values():
			_lock(item)
		value.make_read_only()
	elif value is Array:
		for item: Variant in value:
			_lock(item)
		value.make_read_only()
