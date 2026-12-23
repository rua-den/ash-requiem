class_name EndlessVariety
extends Resource
## Which of an Endless wave's grunt slots go to the newer enemy kinds (numbers and line-ups: endless_variety.tres).
## A row is {kind: count}. `opening` rows cover `first_wave` onwards one per wave, then `cycle` repeats: it holds the
## three acts, five waves each, so its length stays a multiple of the arena's elite period. The rows only swap kinds
## (and BODIES may thin a wave): the elite waves and the spawn order stay the wave formula's. No randomness.

## Row key, not an enemy kind: the most non-elite bodies of that wave (the light wave that opens an act).
const BODIES := &"bodies"

## Kind -> scene, for the kinds ENTER LAB also practises against: it builds its practice enemies from here.
@export var scenes: Dictionary[StringName, PackedScene] = {}
## Kind -> scene for the other kinds only Endless fields. Casters come from the arena's own caster scene.
@export var endless_scenes: Dictionary[StringName, PackedScene] = {}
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

## The non-elite bodies `wave` fields, given the grunts the formula would spawn.
func bodies_for(wave: int, grunt_slots: int) -> int:
	return mini(int(row_for(wave).get(BODIES, grunt_slots)), grunt_slots)

## The newer kinds that replace grunts in `wave`, given the grunts the formula would spawn.
func kinds_for(wave: int, grunt_slots: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var room := maxi(grunt_slots - min_grunts, 0)
	var row := row_for(wave)
	for kind: StringName in row:
		if kind == BODIES:
			continue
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
