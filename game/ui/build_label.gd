extends RefCounted
## What the running build calls itself. The closed beta is the export preset that carries `close_beta`
## (export_presets.cfg "Windows Beta"); the editor and every other build stay development builds.

const BETA_FEATURE := "close_beta"

static func is_beta() -> bool:
	return OS.has_feature(BETA_FEATURE)

## The word beside the version number on the title screen.
static func title_tag(beta: bool = is_beta()) -> String:
	return "CLOSED BETA" if beta else "DEVELOPMENT BUILD"

## The small heading above PAUSED: the mode being played.
static func pause_kicker() -> String:
	if PlaytestSession.tutorial:
		return "tutorial"
	match PlaytestSession.mode:
		PlaytestSession.Mode.CAMPAIGN:
			return "campaign"
		PlaytestSession.Mode.TRAINING:
			return "training"
		PlaytestSession.Mode.LAB:
			return "combat lab"
	return "endless" if PlaytestSession.endless else "3-wave challenge"
