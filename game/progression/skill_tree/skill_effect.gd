class_name SkillEffect
extends Resource
## One numeric change to one real tuning field. Pure data: SkillApplier reads it, nothing here mutates anything.

enum Target { SOUL, STYLE, CHAIN_ISSEN, AERIAL, GUARD, ISSEN, WEAPON, CHARACTER, ALL_WEAPONS }
enum Op { ADD, MUL }

## SOUL = AshSoulTuning, STYLE = StyleConfig, CHAIN_ISSEN = AshChainIssenTuning, AERIAL = AshAerialTuning,
## GUARD and ISSEN = the guard / Issen fields of every WeaponDef, WEAPON = the WeaponDef named by the node's
## `weapon`, CHARACTER = the CharacterDef, ALL_WEAPONS = a WeaponDef field of every weapon (per-action offsets).
@export var target: Target = Target.SOUL
@export var field: StringName = &""
@export var op: Op = Op.ADD
@export var value := 0.0
## Bound on the RESULT: a ceiling for a positive change, a floor for a negative one. Required (finite) in the tree.
@export var cap := INF
## Element index when the field is a packed array (charge_level_ticks); -1 for scalar fields.
@export var index := -1
## Authored strength in "steps", used to compare Temper A/B variants.
@export var power := 1.0
## True when the plan's field does not exist yet: kept in data, skipped by the applier and every budget.
@export var pending_field := false
@export var note := ""

const TARGET_NAMES: Array[StringName] = [&"soul", &"style", &"chain_issen", &"aerial", &"guard", &"issen", &"weapon", &"character", &"all_weapons"]

func target_name() -> StringName:
	return TARGET_NAMES[target]

func limit_key() -> String:
	return "%s.%s" % [target_name(), field]

## Result of applying (op, value) to `old`, clamped by `cap` (ceiling when value moves up, floor when down).
static func combine(old: float, op_kind: Op, change: float, bound: float) -> float:
	var result := old + change if op_kind == Op.ADD else old * change
	var moves_up := result >= old
	if is_finite(bound):
		result = minf(result, bound) if moves_up else maxf(result, bound)
		# The cap never pushes a value past where it started (a floor above `old` is already satisfied).
		if moves_up and result < old:
			result = old
		elif not moves_up and result > old:
			result = old
	return result

## Signed size of the change in the field's own unit (ADD: value; MUL: the relative change times 1).
func signed_delta() -> float:
	return value if op == Op.ADD else value - 1.0
