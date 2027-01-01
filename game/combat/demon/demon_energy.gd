class_name AshDemonEnergy
extends RefCounted
## The Demon Energy meter: filled by fresh offence, Issen and absorbed souls; spent whole by the Ultimate.
## Deterministic and presentation-free. Nothing fills it over time, by defending, or by repeating one move.
## Kills pay through their souls, not their Style row (which cannot tell whether the Ultimate made them).

## Style events that are offence. Dodges and guards score Style but pay no energy.
const OFFENCE: Array[StringName] = [&"hit", &"issen_true", &"issen_deflect", &"issen_chain"]

var tuning: AshDemonTuning
var value := 0.0
## Corruption's bonus on every gain; 1 is the authored rate. Survives reset().
var gain_scale := 1.0

func _init(p_tuning: AshDemonTuning = null) -> void:
	tuning = p_tuning if p_tuning != null else AshDemonTuning.shared()

func reset() -> void:
	value = 0.0

func ratio() -> float:
	return clampf(value / maxf(tuning.max_energy, 1.0), 0.0, 1.0)

func is_full() -> bool:
	return value >= tuning.max_energy

func add(amount: float) -> void:
	value = clampf(value + maxf(amount, 0.0) * gain_scale, 0.0, tuning.max_energy)

## Empties a full meter. False (and nothing spent) below full.
func spend() -> bool:
	if not is_full():
		return false
	value = 0.0
	return true

## One StyleMeter breakdown row. `delta` already shrinks for a repeated chain; on top of that a stale move and an
## Issen waited for pay nothing, and neither does the Ultimate's own strike.
func on_style_row(row: Dictionary) -> void:
	var event: StringName = row.get("event", &"")
	if not OFFENCE.has(event) or String(row.get("move", &"")).begins_with("ultimate"):
		return
	if float(row.get("issen", 1.0)) < 1.0:
		return
	if event == &"hit" and float(row.get("novelty", 1.0)) < tuning.min_novelty:
		return
	add(float(row.get("delta", 0.0)) * tuning.energy_per_style_point)

func on_souls(count: int) -> void:
	add(maxi(count, 0) * tuning.energy_per_soul)
