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
	if slots.size() != 2 or slots[0] == null or slots[1] == null:
		return false
	return slots[0].id != slots[1].id

func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for def in slots:
		if def != null:
			out.append(def.id)
	return out
