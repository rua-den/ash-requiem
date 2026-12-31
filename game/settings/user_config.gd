class_name UserConfig
extends RefCounted
## Single write gate for the player's real config files under user://. Test runs (headless display
## or launched with --script) must never touch them: tests redirect each registry's config_path to a
## throwaway file, and this gate refuses any write that still targets a real default path.

const PROTECTED_PATHS: PackedStringArray = [
	"user://input_settings.cfg",
	"user://character.cfg",
	"user://loadout.cfg",
	"user://skills.cfg",
	"user://records.cfg",
]

## Explicit opt-in for the rare tool that really must write the player's files in test mode.
static var allow_real_writes := false
static var blocked_count := 0
static var _warned := false

static func in_test_mode() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var args := OS.get_cmdline_args()
	return args.has("--script") or args.has("-s")

static func is_blocked(path: String) -> bool:
	return not allow_real_writes and PROTECTED_PATHS.has(path) and in_test_mode()

## ConfigFile.save with the safety net. Returns ERR_UNAUTHORIZED when the write was refused.
static func save(cfg: ConfigFile, path: String) -> int:
	if is_blocked(path):
		blocked_count += 1
		if not _warned:
			_warned = true
			push_warning("UserConfig: refused to write real user config '%s' in test mode (redirect config_path, see IsolatedUserConfig)" % path)
			print("UserConfig: BLOCKED write to real user config ", path)
		return ERR_UNAUTHORIZED
	# A file that no longer parses (cut short, hand-edited) is kept beside the one that replaces it.
	if FileAccess.file_exists(path) and ConfigFile.new().load(path) != OK:
		back_up(path)
	return cfg.save(path)

## Copies `path` to the first free backup name ("<path>.bak", ".bak2", ...). A backup with the same bytes already
## counts. False when no copy could be made.
static func back_up(path: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(path)
	var number := 1
	var backup := path + ".bak"
	while FileAccess.file_exists(backup):
		if FileAccess.get_file_as_bytes(backup) == bytes:
			return true
		number += 1
		backup = "%s.bak%d" % [path, number]
	return DirAccess.copy_absolute(path, backup) == OK
