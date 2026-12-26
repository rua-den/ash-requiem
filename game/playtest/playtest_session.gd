class_name PlaytestSession
extends RefCounted

enum Mode { PLAY, TRAINING, LAB, CAMPAIGN }

const MENU_SCENE := "res://game/ui/main_menu.tscn"
const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const CAMPAIGN_INTRO_SCENE := "res://game/campaign/veyr_intro.tscn"

static var mode: int = Mode.PLAY
## PLAY runs the Combat Lab encounter unless this is set (endless waves).
static var endless := false
## Test mode: >= 0 seeds spawn positions deterministically.
static var fixed_seed := -1
## Only the first Combat Lab entry of the session receives Wave 1 coaching.
static var intro_seen := false
## Guided tutorial run: the arena runs an AshTutorialDirector instead of waves (set by the main menu, cleared by _start).
static var tutorial := false
## One-shot handoff from the Lab pause menu to the normal scored setup. Never persisted.
static var challenge_setup_pending := false

static func consume_challenge_setup() -> bool:
	var pending := challenge_setup_pending
	challenge_setup_pending = false
	return pending

static func is_lab() -> bool:
	return mode == Mode.LAB

static func is_campaign() -> bool:
	return mode == Mode.CAMPAIGN

## Both practice modes skip SkillRuntime, settlement and records; Tutorial remains TRAINING.
static func is_training() -> bool:
	return mode == Mode.TRAINING or is_lab()

static func mode_title(p_mode: int) -> String:
	match p_mode:
		Mode.TRAINING:
			return "TRAINING"
		Mode.LAB:
			return "COMBAT LAB"
		Mode.CAMPAIGN:
			var region := AshLateChapters.by_id(CampaignBook.chapter)
			if region != null:
				return region.mode_title
			if CampaignBook.in_morthis():
				return "CAMPAIGN · THE DEAD CITY"
			return "CAMPAIGN · GARDEN" if CampaignBook.in_garden() else "CAMPAIGN · VEYR"
	return "ENDLESS" if endless else "THE LAB"
