extends KagariR34Model
## The R34 body worn by an enemy: no player behind it, so no weapon mounting, state clips or body poise. The model
## climbs its parents looking for `get_state_label`, which every enemy has, so it must be told there is no player.

func _find_player() -> Node:
	return null
