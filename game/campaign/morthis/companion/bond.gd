class_name AshCompanionBond
extends RefCounted
## Kane and Kagari's Bond (design lock R04-09): a tier of 0..3 read from the chapter saves that already exist. It counts
## the chapters finished at her side after Morthis and writes nothing. The thresholds are in companion_tuning.tres.

const MAX_TIER := 3

## Chapters after Morthis whose seal their own save holds. A save that cannot be read counts as not finished.
static func chapters_cleared() -> int:
	var cleared := 0
	for pair: Array in [
		[BragorChapter.peek(), BragorChapter.Run.SEAL_IV],
		[NerissaChapter.peek(), NerissaChapter.Run.SEAL_V],
		[GharothChapter.peek(), GharothChapter.Run.SEAL_VI],
		[NoctharChapter.peek(), NoctharChapter.Run.SEAL_VII],
		[AzrakarChapter.peek(), AzrakarChapter.Run.SEAL_VIII],
		[ThroneChapter.peek(), ThroneChapter.Run.COMPLETE],
	]:
		var saved: RefCounted = pair[0]
		if int(saved.get(&"save_error")) == OK and bool(saved.call(&"has_entitlement", pair[1])):
			cleared += 1
	return cleared

static func tier_for(cleared: int, thresholds: PackedInt32Array) -> int:
	var tier := 0
	for needed: int in thresholds:
		if cleared >= needed:
			tier += 1
	return mini(tier, MAX_TIER)
