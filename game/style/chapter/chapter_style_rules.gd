extends Resource
## PROVISIONAL: the owner has locked R02-05 (Style Rank is aggregated per chapter and pays a chapter achievement
## reward) but not the formula or the reward. Both live here.

@export var status := "PROVISIONAL"
## Added to the mean of the map ranks before rounding down: 0 rounds down, 0.5 rounds to the nearest rank.
@export_range(0.0, 0.99) var rounding_bias := 0.0

## Cinders one chapter has paid in total once its best rank is this index (D, C, B, A, S, SS). A better rank later pays
## only the difference; a rank past the end of the list pays the last entry.
@export var cinder_rewards: Array[int] = [0, 0, 0, 20, 40, 80]

## `map_ranks` = the best Style rank index of each map of the chapter, not empty.
func aggregate(map_ranks: Array) -> int:
	var total := 0
	for rank: int in map_ranks:
		total += rank
	return floori(float(total) / map_ranks.size() + rounding_bias)

func cinder_reward(rank: int) -> int:
	return 0 if cinder_rewards.is_empty() else cinder_rewards[clampi(rank, 0, cinder_rewards.size() - 1)]
