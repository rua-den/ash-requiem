class_name SkillTreeFlags
extends RefCounted
## The skill tree is post-v1 supplementary progression (docs/adr/0027). Nothing in gameplay reads it while this is false.

## Smoke-time override (debug builds only, never in an exported release): ASH_SKILL_TREE_MAX=a or b switches the tree on
## with every node owned (fork A or fork B everywhere) so the existing balance smokes can run against a maxed profile.
const SMOKE_ENV := "ASH_SKILL_TREE_MAX"

static var enabled := smoke_override() != &""

static func editor_playtest_available() -> bool:
	return OS.has_feature("editor_runtime") and smoke_override() == &""

static func editor_playtest_opted_in() -> bool:
	return editor_playtest_available() and GameSettings.editor_skill_tree_playtest()

static func restore_editor_playtest() -> void:
	if editor_playtest_opted_in():
		enabled = true

static func set_editor_playtest(on: bool) -> void:
	if not editor_playtest_available():
		return
	enabled = on
	GameSettings.set_editor_skill_tree_playtest(on)

static func smoke_override() -> StringName:
	if not OS.is_debug_build():
		return &""
	var value := OS.get_environment(SMOKE_ENV)
	return StringName(value) if value == "a" or value == "b" else &""
