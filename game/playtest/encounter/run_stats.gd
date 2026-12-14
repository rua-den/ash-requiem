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
var defeat_attack := ""
var defeat_damage := 0.0
var defeat_tick := -1

func reset() -> void:
	best_rank_index = 0
	best_rank = "D"
	max_combo = 0
	issen = {"true": 0, "deflect": 0, "chain": 0}
	damage_taken = 0.0
	hits_taken = 0
	kills = 0
	defeat_attack = ""
	defeat_damage = 0.0
	defeat_tick = -1

## Pass a StyleMeter.snapshot() after every style event and once at the end.
func observe_style(snapshot: Dictionary) -> void:
	var idx := int(snapshot.get("rank_index", 0))
	if idx > best_rank_index:
		best_rank_index = idx
		best_rank = String(snapshot.get("rank", best_rank))
	max_combo = maxi(max_combo, int(snapshot.get("best_combo", snapshot.get("combo", 0))))

func on_damaged(result: Dictionary) -> void:
	if String(result.get("outcome", "")) == "hit":
		var damage := float(result.get("damage", 0.0))
		if damage > 0.0:
			damage_taken += damage
			hits_taken += 1
		# The player emits this event before `died`; require the complete fatal
		# result so a stale/preceding hit can never become the defeat reason.
		if damage > 0.0 and result.has("health") and is_zero_approx(float(result.get("health", 1.0))):
			defeat_damage = damage
			defeat_attack = String(result.get("attack", ""))
			defeat_tick = int(result.get("tick", -1))

func on_issen(kind: String) -> void:
	if issen.has(kind):
		issen[kind] = int(issen[kind]) + 1

func on_kill() -> void:
	kills += 1

func summary(clear_time: float, outcome: String) -> Dictionary:
	return {"outcome": outcome, "rank": best_rank, "max_combo": max_combo,
		"issen_true": int(issen["true"]), "issen_deflect": int(issen["deflect"]), "issen_chain": int(issen["chain"]),
		"damage_taken": damage_taken, "hits_taken": hits_taken, "time": clear_time, "kills": kills,
		"defeat_attack": defeat_attack, "defeat_damage": defeat_damage, "defeat_tick": defeat_tick}
