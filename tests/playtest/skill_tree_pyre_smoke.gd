extends SceneTree

# Skill tree Pyre finish: absorb range / count (Open Hand, Greater Hold) and the Ruinous Chain route bonus.
#   godot --headless --path . --script res://tests/playtest/skill_tree_pyre_smoke.gd

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _profile_with(entries: Dictionary) -> SkillProfile:
	var profile := SkillProfile.new()
	for id: Variant in entries:
		profile.unlocked[String(id)] = String(entries[id])
	return profile

## 5 grounded souls at 2, 4, 7.5, 8.5, 12 m east of the origin, then one absorb to completion.
## Returns the ids that arrived at the player.
func _absorb(tuning: AshSoulTuning) -> Array[int]:
	var rules := AshSoulRules.new(tuning)
	var by_dist: Dictionary = {}
	for d: float in [12.0, 2.0, 8.5, 4.0, 7.5]:
		by_dist[rules.spawn(Vector3(d, 0, 0), 1, 0)] = d
	var arrived: Array[int] = []
	for i in 600:
		var res := rules.step(1 + i, Vector3.ZERO, i == 0, true, true)
		for id: Variant in res["ids"]:
			arrived.append(int(id))
	var dists: Array[int] = []
	for id in arrived:
		dists.append(roundi(float(by_dist[id]) * 10.0))
	dists.sort()
	return dists

func _run() -> void:
	var tree := SkillTree.shared()
	var shipped: AshSoulTuning = load("res://game/souls/soul_tuning.tres")
	_check(shipped.absorb_range_m == 0.0 and shipped.max_souls_per_absorb == 0, "shipped soul tuning is unlimited")

	# flag OFF (defaults): every soul is pulled
	_check(_absorb(shipped) == [20, 40, 75, 85, 120], "flag off pulls all 5 souls at any distance")
	var off := SkillApplier.apply_if_enabled(_profile_with({&"pyre_open_hand": &""}), [], {&"soul": shipped})
	_check(off[&"soul"] == shipped and (off[&"soul"] as AshSoulTuning).absorb_range_m == 0.0, "flag off returns the unlimited tuning untouched")

	# tree applied: Open Hand = 9 m, 3 souls (finite base 8 m / 3)
	var open_hand := SkillApplier.apply(_profile_with({&"pyre_open_hand": &""}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(is_equal_approx(open_hand.absorb_range_m, 9.0) and open_hand.max_souls_per_absorb == 3, "Open Hand: 9 m and base 3 souls")
	_check(_absorb(open_hand) == [20, 40, 75], "Open Hand 9 m / 3 souls pulls the 3 nearest (2, 4, 7.5 m)")

	var hold_a := SkillApplier.apply(_profile_with({&"pyre_greater_hold": &"a"}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(is_equal_approx(hold_a.absorb_range_m, 8.0) and hold_a.max_souls_per_absorb == 4, "Greater Hold A: base 8 m and 4 souls")
	_check(_absorb(hold_a) == [20, 40, 75], "Greater Hold A 8 m / 4 souls: the 8.5 m soul is out of range")

	var both := SkillApplier.apply(_profile_with({&"pyre_open_hand": &"", &"pyre_greater_hold": &"a"}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(is_equal_approx(both.absorb_range_m, 9.0) and both.max_souls_per_absorb == 4, "both nodes: 9 m and 4 souls")
	_check(_absorb(both) == [20, 40, 75, 85], "9 m / 4 souls pulls the 4 nearest (2, 4, 7.5, 8.5 m)")

	var hold_b := SkillApplier.apply(_profile_with({&"pyre_greater_hold": &"b"}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(hold_b.absorb_range_m == 0.0 and hold_b.max_souls_per_absorb == 0, "Greater Hold B leaves absorb unlimited")
	_check(shipped.absorb_range_m == 0.0 and shipped.max_souls_per_absorb == 0, "applier never mutates the shared tuning")

	# a lone far soul: nothing to pull, so the press does not start
	var rules := AshSoulRules.new(open_hand)
	rules.spawn(Vector3(20, 0, 0), 1, 0)
	_check(not rules.begin_absorb(Vector3.ZERO, 1, true, true), "no absorb starts with every soul out of range")

	# nodes: no pending leftovers, effect numbers
	for id: StringName in [&"pyre_open_hand", &"pyre_greater_hold"]:
		var node := tree.find(id)
		_check(not node.pending_field and not node.any_pending() and SkillRuntime.is_buyable_kind(node), "%s is buyable" % id)
	_check(tree.find(&"pyre_open_hand").effects[0].value == 1.0, "Open Hand is +1.0 m")
	_check(tree.find(&"pyre_greater_hold").fork_a[0].cap == 4, "Greater Hold A caps at 4 souls")
	_check(SkillTreeValidator.validate(tree).is_empty(), "tree validates")

	# route bonus: one kill's worth, crossing the C threshold from nothing
	var route := tree.find(&"edge_ruinous_chain").effects[0]
	_check(route.value == 30.0 and route.cap == 60.0, "route bonus is 30 with cap 60")
	var cfg := SkillApplier.apply(_profile_with({&"edge_ruinous_chain": &""}), [], {&"style": StyleConfig.new()})[&"style"] as StyleConfig
	_check(is_equal_approx(cfg.route_style_bonus, 30.0), "applied route bonus is 30")
	var plain := StyleMeter.new(StyleConfig.new())
	var ruled := StyleMeter.new(cfg)
	for move: StringName in [&"light_opener_hit", &"air_light_1_hit", &"slam_hit"]:
		plain.advance(6)
		ruled.advance(6)
		plain.record(&"hit", move, &"t")
		ruled.record(&"hit", move, &"t")
	_check(is_equal_approx(ruled.points - plain.points, 30.0), "route pays 30 points once (%s)" % (ruled.points - plain.points))

	print("SKILL_TREE_PYRE_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
