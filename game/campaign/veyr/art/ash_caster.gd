extends AshCaster
## Chapter-I ordinary skeleton C pilot. Only the existing model's local Skin
## head-bind presentation changes. Keep the native staff, clips, materials,
## lookset, receiver, bolt authority and inherited state machine.
const HEAD_SCALE := 0.62

func _build_visuals() -> void:
	super._build_visuals()
	model.head_scale = HEAD_SCALE
