class_name CinderBanking
extends RefCounted
## End-of-run Cinder income. Pure integer math, and deliberately blind to the skill tree: the only inputs are the
## base soul value absorbed, win or loss, the final style rank and the Vow multiplier.

## Cinders paid per point of base soul value (owner decision 2026-12-17, M1.5 pacing: grunt 3, elite 9). Healing still
## reads the soul value itself; this only scales what a run banks.
const CINDERS_PER_SOUL_VALUE := 3
const LOSS_PERMILLE := 500
const RANK_PERMILLE: Dictionary = {"S": 1250, "SS": 1250, "A": 1100}
const VOW_CAP_PERMILLE := 1500
## Hard cap on one run's banked Cinders.
const RUN_CAP := 200

## base_soul_value: sum of the BASE value (AshSoulTuning grunt/elite value) of every manually absorbed soul.
## vow_multiplier: VowSet.multiplier(...), re-capped here as a second line of defence.
## encounter_permille: AshEncounterDef.cinder_permille of the scored encounter (1000 = unscaled). Any absorbed soul
## banks at least 1 Cinder, so a scaled-down encounter never rounds a short run to nothing.
static func bank(base_soul_value: int, won: bool, style_rank: String, vow_multiplier: float = 1.0, encounter_permille: int = 1000) -> Dictionary:
	var base := maxi(base_soul_value, 0)
	var loss := 1000 if won else LOSS_PERMILLE
	var rank: int = int(RANK_PERMILLE.get(style_rank, 1000))
	var vow := clampi(roundi(vow_multiplier * 1000.0), 1000, VOW_CAP_PERMILLE)
	var scale := maxi(encounter_permille, 0)
	var total := mini(base * CINDERS_PER_SOUL_VALUE * loss * rank * vow * scale / 1000000000000, RUN_CAP)
	if base > 0 and scale > 0:
		total = maxi(total, 1)
	return {"base": base, "per_value": CINDERS_PER_SOUL_VALUE, "loss_permille": loss, "rank_permille": rank, "vow_permille": vow, "encounter_permille": scale, "total": total}
