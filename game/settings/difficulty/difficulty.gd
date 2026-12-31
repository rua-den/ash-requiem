class_name AshDifficulty
extends RefCounted
## The player's difficulty as enemy multipliers. Normal changes nothing. Attack timing, telegraphs, recovery,
## movement, encounter composition and AI are the same on every level.

const TABLE: AshDifficultyTable = preload("res://game/settings/difficulty/difficulty_table.tres")
const DEFAULT_ID := &"normal"

static func levels() -> Array[AshDifficultyLevel]:
	return TABLE.levels

## Position of the saved level; an unknown saved id reads as Normal.
static func index() -> int:
	var wanted := GameSettings.difficulty()
	var fallback := 0
	for i in TABLE.levels.size():
		if TABLE.levels[i].id == wanted:
			return i
		if TABLE.levels[i].id == DEFAULT_ID:
			fallback = i
	return fallback

static func current() -> AshDifficultyLevel:
	return TABLE.levels[index()]

static func enemy_hp() -> float:
	return current().enemy_hp

static func enemy_damage() -> float:
	return current().enemy_damage

## Call once, right after an enemy's pool has its authored size. Health thresholds scale by enemy_hp() as well.
static func scale_receiver(receiver: HitReceiver) -> void:
	var factor := enemy_hp()
	if factor == 1.0:
		return
	receiver.max_health *= factor
	receiver.reset_health()
