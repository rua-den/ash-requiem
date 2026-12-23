class_name EndlessVariety
extends Resource
## Which of an Endless wave's grunt slots go to the newer enemy kinds (numbers: endless_variety.tres). A row is
## {kind: count}. `opening` rows cover `first_wave` onwards one per wave, then `cycle` repeats. The rows only swap
## kinds: the body count, the elite waves and the spawn order stay the wave formula's. No randomness.

## Kind -> scene, for every kind the rows may name. ENTER LAB takes its practice enemies from here too.
@export var scenes: Dictionary[StringName, PackedScene] = {}
## Waves before this one are plain grunts (and elites).
@export var first_wave := 4
@export var opening: Array[Dictionary] = []
@export var cycle: Array[Dictionary] = []
## A wave always keeps at least this many plain grunts.
@export var min_grunts := 1

func row_for(wave: int) -> Dictionary:
	var index := wave - first_wave
	if index < 0:
		return {}
	if index < opening.size():
		return opening[index]
	return {} if cycle.is_empty() else cycle[(index - opening.size()) % cycle.size()]

## The newer kinds that replace grunts in `wave`, given the grunts the formula would spawn.
func kinds_for(wave: int, grunt_slots: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var room := maxi(grunt_slots - min_grunts, 0)
	var row := row_for(wave)
	for kind: StringName in row:
		for i in int(row[kind]):
			if out.size() < room:
				out.append(kind)
	return out

## Most bodies of `kind` any one wave asks for: the number to build before the fight.
func pool_size(kind: StringName) -> int:
	var most := 0
	for row: Dictionary in opening + cycle:
		most = maxi(most, int(row.get(kind, 0)))
	return most
