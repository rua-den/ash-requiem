class_name AshDifficulty
extends RefCounted
## The player's difficulty as enemy multipliers. Normal changes nothing. Encounter composition and AI choices are the
## same on every level. Timing is scaled where a body reads its own lengths, never through the clock.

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

## Walking speed of enemies and bosses. Lunges, dashes and projectiles keep their authored speed.
static func enemy_move_speed() -> float:
	return current().enemy_move_speed

## A whole wind-up (telegraph) in seconds. It is never cut below the table's floor, or below its authored length when
## that is already shorter.
static func windup(seconds: float) -> float:
	return _floored(seconds, TABLE.min_windup_ticks / 60.0)

## The same in ticks.
static func windup_ticks(ticks: float) -> float:
	return _floored(ticks, TABLE.min_windup_ticks)

## Time added to (or taken from) a wind-up that windup() already scaled: a held swing.
static func windup_extra(length: float) -> float:
	return length * current().enemy_windup

## The opening after an attack, in seconds or ticks.
static func recovery(length: float) -> float:
	return length * current().enemy_recovery

static func _floored(length: float, shortest: float) -> float:
	var factor := current().enemy_windup
	return length if factor == 1.0 else maxf(length * factor, minf(length, shortest))

## Call once, right after an enemy's pool has its authored size. Health thresholds scale by enemy_hp() as well.
static func scale_receiver(receiver: HitReceiver) -> void:
	var factor := enemy_hp()
	if factor == 1.0:
		return
	receiver.max_health *= factor
	receiver.reset_health()
