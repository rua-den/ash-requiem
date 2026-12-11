class_name SkillNode
extends Resource
## One node of the shared skill tree. Tiers 2 to 4 carry a Temper fork (A or B, equal cost); other tiers carry `effects`.

enum Style { EDGE, VIGIL, PYRE }
const STYLE_NAMES: Array[StringName] = [&"edge", &"vigil", &"pyre"]

@export var id: StringName = &""
@export var style: Style = Style.EDGE
@export var tier := 1
@export var cost := 10
## All of these must be owned first.
@export var requires: Array[StringName] = []
## Weapon id for weapon-flavoured nodes (inert while the weapon is not equipped); empty = every weapon.
@export var weapon: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
## Used by nodes without a fork (tiers 1, 5, 6).
@export var effects: Array[SkillEffect] = []
@export var fork_a: Array[SkillEffect] = []
@export var fork_b: Array[SkillEffect] = []
## Style Mastery rank needed to buy this node (tier 4/5/6 = rank 1/2/3, lower tiers 0).
@export var mastery_rank_required := 0
## True when at least one effect targets a field that does not exist yet (kept in data, not applied).
@export var pending_field := false

func style_name() -> StringName:
	return STYLE_NAMES[style]

func has_fork() -> bool:
	return not fork_a.is_empty() or not fork_b.is_empty()

## Effects for the chosen fork (&"a" / &"b"); unforked nodes ignore the choice.
func effects_for(fork: StringName) -> Array[SkillEffect]:
	if not has_fork():
		return effects
	if fork == &"a":
		return fork_a
	if fork == &"b":
		return fork_b
	return []

func all_variants() -> Array:
	if has_fork():
		return [fork_a, fork_b]
	return [effects]

func any_pending() -> bool:
	for variant in all_variants():
		for effect: SkillEffect in variant:
			if effect.pending_field:
				return true
	return false
