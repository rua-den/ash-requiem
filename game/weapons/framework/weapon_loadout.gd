class_name WeaponLoadout
extends Resource

@export var slots: Array[WeaponDef] = []
@export var active: int = 0

func active_def() -> WeaponDef:
	return slots[active] if active >= 0 and active < slots.size() else null

func other() -> int:
	return 1 - active

func is_valid() -> bool:
	if slots.size() != 2 or active < 0 or active > 1:
		return false
	for def in slots:
		if def == null:
			return false
	return true
