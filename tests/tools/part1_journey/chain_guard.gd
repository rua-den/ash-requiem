extends RefCounted
## Optional QA continuations must never target the player's profile, or overwrite a prior receipt.
static func safe_outputs(chapter: String, scratch: String, report: String) -> bool:
	var home := OS.get_environment("ASH_PART1_TEST_HOME").simplify_path()
	if not home.is_absolute_path() or home.length() < 11 or home != OS.get_environment("HOME").simplify_path(): return false
	if home != OS.get_environment("XDG_DATA_HOME").simplify_path() or not OS.get_user_data_dir().simplify_path().begins_with(home + "/"): return false
	var dest := home.path_join("part1-harness")
	return FileAccess.file_exists(home.path_join(".ash-part1-test")) and scratch.simplify_path() == dest and DirAccess.dir_exists_absolute(dest) and report.simplify_path() == dest.path_join(chapter + ".json") and not FileAccess.file_exists(report)

## Compare an optional caller-pinned handoff digest to the test file actually read at entry.
static func expected(name: String, actual: String) -> bool:
	if actual.length() != 64: return false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name + "=") and arg.get_slice("=",1).to_lower() != actual: return false
	return true

static func native_paths() -> bool:
	return VeyrChapter.save_path == VeyrChapter.Run.DEFAULT_SAVE_PATH and GardenChapter.save_path == GardenChapter.Run.DEFAULT_SAVE_PATH and MorthisChapter.save_path == MorthisChapter.Run.DEFAULT_SAVE_PATH
