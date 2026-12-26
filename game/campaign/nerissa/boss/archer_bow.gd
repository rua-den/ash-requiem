extends BowRig
## Use the actual Jupiter mesh as an enemy hand prop. Its player-hand correction
## and shooter are not another projectile authority; the archer owns its single arrow.
func _ready() -> void:
	super._ready()
	prepare_for_display()
