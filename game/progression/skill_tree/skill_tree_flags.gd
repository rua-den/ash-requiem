class_name SkillTreeFlags
extends RefCounted
## The skill tree is post-v1 supplementary progression (docs/adr/0027). Nothing in gameplay reads it while this is false.

## Smoke-time override (debug builds only, never in an exported release): ASH_SKILL_TREE_MAX=a or b switches the tree on
## with every node owned (fork A or fork B everywhere) so the existing balance smokes can run against a maxed profile.
const SMOKE_ENV := "ASH_SKILL_TREE_MAX"

static var enabled := smoke_override() != &""

static func smoke_override() -> StringName:
	if not OS.is_debug_build():
		return &""
	var value := OS.get_environment(SMOKE_ENV)
	return StringName(value) if value == "a" or value == "b" else &""
