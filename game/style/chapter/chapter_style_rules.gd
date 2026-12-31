extends Resource
## PROVISIONAL: the owner has locked R02-05 (Style Rank is aggregated per chapter) but not the formula or a reward.
## The whole formula lives here; no reward is granted.

@export var status := "PROVISIONAL"
## Added to the mean of the map ranks before rounding down: 0 rounds down, 0.5 rounds to the nearest rank.
@export_range(0.0, 0.99) var rounding_bias := 0.0

## `map_ranks` = the best Style rank index of each map of the chapter, not empty.
func aggregate(map_ranks: Array) -> int:
	var total := 0
	for rank: int in map_ranks:
		total += rank
	return floori(float(total) / map_ranks.size() + rounding_bias)
