class_name WeaponLoadout
extends Resource
## Two weapon slots and which one is active. A slot may be null when only one weapon is available.

@export var slots: Array[WeaponDef] = []
@export var active := 0

func active_def() -> WeaponDef:
	return slots[active] if active >= 0 and active < slots.size() else null

func other() -> int:
	return 1 - active if slots.size() == 2 else active

func is_valid() -> bool:
	if slots.is_empty() or slots.size() > 2:
		return false
	var ids_seen: Dictionary = {}
	var count := 0
	for def in slots:
		if def == null:
			continue
		if ids_seen.has(def.id):
			return false
		ids_seen[def.id] = true
		count += 1
	return count >= 1

func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for def in slots:
		if def != null:
			out.append(def.id)
	return out
