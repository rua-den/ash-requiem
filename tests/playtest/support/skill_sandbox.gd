class_name SkillSandbox
extends RefCounted
## Explicit fixtures for test scripts, excluded by the normal export presets.
## Main never reads fixture switches or creates a synthetic progress profile.

class MaxProfile extends SkillProfile:
	# Synthetic unlocks and economy may be exercised, but never written, even to a custom path.
	func save(_path: String = "") -> int:
		return ERR_UNAUTHORIZED

static func maxed(fork: StringName = &"a", tree: SkillTree = null) -> SkillProfile:
	var skill_tree := tree if tree != null else SkillTree.shared()
	var result := MaxProfile.new()
	for node in skill_tree.nodes:
		result.unlocked[String(node.id)] = String(fork) if node.has_fork() else ""
	for style in [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]:
		result.add_mastery_xp(style, 1 << 20, skill_tree)
	return result

static func use_requested_profile() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "skill-fixture=a" or arg == "skill-fixture=b":
			SkillRuntime.profile = maxed(StringName(arg.get_slice("=", 1)))
			return
