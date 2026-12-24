extends AshGardenKagariReceiver
## The Garden boss' health gate, plus the strings: while any of them holds, a hit is refused (and said so).

signal refused(payload: Dictionary)

## () -> bool
var strung := Callable()

func apply_damage(payload: Dictionary) -> Dictionary:
	if strung.is_valid() and bool(strung.call()):
		refused.emit(payload)
		return {}
	return super.apply_damage(payload)
