class_name CinderBanking
extends RefCounted
## End-of-run Cinder income. Pure integer math, and deliberately blind to the skill tree: the only inputs are the
## base soul value absorbed, win or loss, the final style rank and the Vow multiplier.

const LOSS_PERMILLE := 500
const RANK_PERMILLE: Dictionary = {"S": 1250, "SS": 1250, "A": 1100}
const VOW_CAP_PERMILLE := 1500
## Hard cap on one run's banked Cinders.
const RUN_CAP := 200

## base_soul_value: sum of the BASE value (AshSoulTuning grunt/elite value) of every manually absorbed soul.
## vow_multiplier: VowSet.multiplier(...), re-capped here as a second line of defence.
static func bank(base_soul_value: int, won: bool, style_rank: String, vow_multiplier: float = 1.0) -> Dictionary:
	var base := maxi(base_soul_value, 0)
	var loss := 1000 if won else LOSS_PERMILLE
	var rank: int = int(RANK_PERMILLE.get(style_rank, 1000))
	var vow := clampi(roundi(vow_multiplier * 1000.0), 1000, VOW_CAP_PERMILLE)
	var total := mini(base * loss * rank * vow / 1000000000, RUN_CAP)
	return {"base": base, "loss_permille": loss, "rank_permille": rank, "vow_permille": vow, "total": total}
