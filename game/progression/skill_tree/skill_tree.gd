class_name SkillTree
extends Resource
## The whole tree plus the hard budgets the validator enforces. Pure data.

const DEFAULT_PATH := "res://game/progression/skill_tree/data/skill_tree.tres"

static var _shared: SkillTree

static func shared() -> SkillTree:
	if _shared == null:
		_shared = load(DEFAULT_PATH) as SkillTree
		if _shared == null:
			_shared = SkillTree.new()
	return _shared

@export var nodes: Array[SkillNode] = []
## Cinder cost by tier (index 0 = tier 1).
@export var tier_costs: PackedInt32Array = PackedInt32Array([10, 20, 35, 50, 70, 120])
## Mastery rank needed by tier (index 0 = tier 1).
@export var tier_mastery_rank: PackedInt32Array = PackedInt32Array([0, 0, 0, 1, 2, 3])
## Mastery xp needed for rank 1, 2, 3 (rising slowly, persisted in the profile).
@export var mastery_xp_thresholds: PackedInt32Array = PackedInt32Array([100, 300, 750])
## "target.field" -> largest total |change| the tree may apply to it in the worst case (all styles maxed).
@export var field_limits: Dictionary = {}
## Worst-case total of every damage_mult increase (raised from 0.12 to 0.30 on 2026-12-17, ADR-0027 amendment; the tree uses 0.28).
@export var damage_budget := 0.30
## Fields counted against the shared Issen / guard window budget, and that budget in ticks.
@export var window_fields: PackedStringArray = PackedStringArray()
@export var window_budget := 2.0
## Worst-case total max_health added (10% of the smallest base health, 80).
@export var health_budget := 8.0
## A/B variants may differ in total power by at most this fraction of the larger one.
@export var fork_tolerance := 0.15

func find(node_id: StringName) -> SkillNode:
	for node in nodes:
		if node != null and node.id == node_id:
			return node
	return null

func max_rank() -> int:
	return mastery_xp_thresholds.size()

func nodes_of_style(style: SkillNode.Style) -> Array[SkillNode]:
	var out: Array[SkillNode] = []
	for node in nodes:
		if node.style == style:
			out.append(node)
	return out

func total_cost() -> int:
	var total := 0
	for node in nodes:
		total += node.cost
	return total
