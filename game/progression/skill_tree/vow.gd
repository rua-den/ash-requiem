class_name Vow
extends Resource
## An optional pre-run handicap. It only ever makes the run harder and raises the Cinder multiplier by a flat step.

@export var id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
## Flat step added to the Cinder multiplier (0.1 = +10 percentage points).
@export var cinder_step := 0.1
## Tuning changes (soul fade, healing, guard chip), applied by SkillApplier after the tree.
@export var effects: Array[SkillEffect] = []
## Rules for systems that have no tuning resource yet (enemy speed, elite timing): rule key -> value.
@export var rules: Dictionary = {}
