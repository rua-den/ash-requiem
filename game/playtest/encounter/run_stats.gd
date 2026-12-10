class_name AshRunStats
extends RefCounted
## Per-run metrics for the results screen. Fed by the arena's existing signal handlers; read-only view of combat.

var best_rank_index := 0
var best_rank := "D"
var max_combo := 0
var issen := {"true": 0, "deflect": 0, "chain": 0}
var damage_taken := 0.0
var hits_taken := 0
var kills := 0

func reset() -> void:
	best_rank_index = 0
	best_rank = "D"
	max_combo = 0
	issen = {"true": 0, "deflect": 0, "chain": 0}
	damage_taken = 0.0
	hits_taken = 0
	kills = 0

## Pass a StyleMeter.snapshot() after every style event and once at the end.
func observe_style(snapshot: Dictionary) -> void:
	var idx := int(snapshot.get("rank_index", 0))
	if idx > best_rank_index:
		best_rank_index = idx
		best_rank = String(snapshot.get("rank", best_rank))
	max_combo = maxi(max_combo, int(snapshot.get("best_combo", snapshot.get("combo", 0))))

func on_damaged(result: Dictionary) -> void:
	if String(result.get("outcome", "")) == "hit":
		damage_taken += float(result.get("damage", 0.0))
		hits_taken += 1

func on_issen(kind: String) -> void:
	if issen.has(kind):
		issen[kind] = int(issen[kind]) + 1

func on_kill() -> void:
	kills += 1

func summary(clear_time: float, outcome: String) -> Dictionary:
	return {"outcome": outcome, "rank": best_rank, "max_combo": max_combo,
		"issen_true": int(issen["true"]), "issen_deflect": int(issen["deflect"]), "issen_chain": int(issen["chain"]),
		"damage_taken": damage_taken, "hits_taken": hits_taken, "time": clear_time, "kills": kills}
