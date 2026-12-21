extends SceneTree

# Skill tree Pyre finish: Open Hand (fly speed), Greater Hold A (heal cap), absorb stays unlimited, the Ruinous Chain
# route bonus, and the "tree only buffs" rule for Pyre and Vigil nodes.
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

## Fields where smaller is better, mirrored from the validator.
func _benefit_sign(key: String) -> float:
	return -1.0 if SkillTreeValidator.LOWER_IS_BETTER.has(key) else 1.0

func _signature(res: Resource) -> Dictionary:
	var sig: Dictionary = {}
	for prop in res.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			sig[prop["name"]] = res.get(prop["name"])
	return sig

## Tick the farthest of 3 souls (2, 6, 12 m) arrives after one absorb.
func _arrival_tick(tuning: AshSoulTuning) -> int:
	var rules := AshSoulRules.new(tuning)
	for d: float in [2.0, 6.0, 12.0]:
		rules.spawn(Vector3(d, 0, 0), 1, 0)
	var last := 0
	for i in 600:
		var res := rules.step(1 + i, Vector3.ZERO, i == 0, true, true)
		if int(res["souls"]) > 0:
			last = i
	return last

## Total heal credited by one absorb of 6 elite souls.
func _total_heal(tuning: AshSoulTuning) -> float:
	var rules := AshSoulRules.new(tuning)
	for d in 6:
		rules.spawn(Vector3(3.0 + d, 0, 0), 3, 0)
	var heal := 0.0
	for i in 600:
		heal += float(rules.step(1 + i, Vector3.ZERO, i == 0, true, true)["heal"])
	return heal

## Applies every Pyre/Vigil node (each fork) alone and all together; no benefit-direction field may end worse than base.
func _check_no_regression(tree: SkillTree, shipped: AshSoulTuning) -> void:
	var base := {&"soul": shipped, &"style": StyleConfig.new(), &"character": load("res://game/characters/data/warden.tres")}
	var everything: Dictionary = {}
	for node in tree.nodes:
		if node.style != SkillNode.Style.EDGE:
			everything[node.id] = &"a"
	var profiles: Array[SkillProfile] = [_profile_with(everything)]
	var all_b: Dictionary = {}
	for node in tree.nodes:
		if node.style != SkillNode.Style.EDGE:
			all_b[node.id] = &"b"
	profiles.append(_profile_with(all_b))
	for node in tree.nodes:
		if node.style != SkillNode.Style.EDGE:
			for fork: StringName in ([&"a", &"b"] if node.has_fork() else [&""]):
				profiles.append(_profile_with({node.id: fork}))
	var compared := 0
	for profile in profiles:
		var out := SkillApplier.apply(profile, [], base)
		for key: StringName in [&"soul", &"style"]:
			for field: String in _signature(base[key]):
				var before: Variant = base[key].get(field)
				var after: Variant = out[key].get(field)
				if typeof(before) != TYPE_INT and typeof(before) != TYPE_FLOAT:
					continue
				compared += 1
				var better := (float(after) - float(before)) * _benefit_sign("%s.%s" % [key, field])
				_check(better >= -0.000001, "owning nodes never worsens %s.%s (%s -> %s)" % [key, field, before, after])
		for field: String in ["max_health", "dodge_invuln_ticks", "post_hit_invuln_ticks", "last_stand_heal", "dodge_distance_m"]:
			compared += 1
			_check(float(out[&"character"].get(field)) >= float(base[&"character"].get(field)) - 0.000001, "owning nodes never worsens character.%s" % field)
	_check(compared > 100, "no-regression sweep compared %d fields" % compared)


func _run() -> void:
	var tree := SkillTree.shared()
	var shipped: AshSoulTuning = load("res://game/souls/soul_tuning.tres")
	var all_souls: Array[int] = [20, 40, 75, 85, 120]
	_check(is_equal_approx(shipped.soul_flight_speed, 11.0) and is_equal_approx(shipped.max_heal_per_absorb, 15.0), "shipped flight speed 11 and heal cap 15")

	# flag OFF (defaults): every soul is pulled, at any distance, and the applier hands back the shared tuning
	_check(_absorb(shipped) == all_souls, "flag off pulls all 5 souls at any distance")
	SkillRuntime.profile = _profile_with({&"pyre_open_hand": &""})
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(SkillRuntime.soul_tuning(shipped) == shipped, "Training returns the tuning untouched")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	SkillRuntime.profile = null

	# flag ON, no absorb nodes: absorb identical to OFF (no finite base is ever introduced)
	var none := SkillApplier.apply(_profile_with({}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(_absorb(none) == all_souls, "tree on, no nodes: all 5 souls, same as off")
	_check(_signature(none) == _signature(shipped), "tree on, no nodes: soul tuning identical to off")
	var other := SkillApplier.apply(_profile_with({&"pyre_greater_hold": &"b", &"pyre_quicker_rite": &"a"}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(_absorb(other) == all_souls, "other Pyre nodes keep absorb unlimited")

	# Open Hand: souls fly 1.5 m/s faster; absorb still unlimited
	var open_hand := SkillApplier.apply(_profile_with({&"pyre_open_hand": &""}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(is_equal_approx(open_hand.soul_flight_speed, shipped.soul_flight_speed + 1.5), "Open Hand: fly speed +1.5 (%s)" % open_hand.soul_flight_speed)
	_check(_absorb(open_hand) == all_souls, "Open Hand: still pulls every soul")
	_check(_arrival_tick(open_hand) < _arrival_tick(shipped), "Open Hand: the far soul arrives sooner")

	# Greater Hold A: heal cap per absorb +2 (15 -> 17); B leaves it alone
	var hold_a := SkillApplier.apply(_profile_with({&"pyre_greater_hold": &"a"}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(is_equal_approx(hold_a.max_heal_per_absorb, 17.0), "Greater Hold A: heal cap 17 (%s)" % hold_a.max_heal_per_absorb)
	_check(_absorb(hold_a) == all_souls, "Greater Hold A: still pulls every soul")
	_check(_total_heal(hold_a) > _total_heal(shipped), "Greater Hold A: a big absorb heals more")
	var hold_b := SkillApplier.apply(_profile_with({&"pyre_greater_hold": &"b"}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(is_equal_approx(hold_b.max_heal_per_absorb, 15.0) and hold_b.max_live_souls == shipped.max_live_souls + 2, "Greater Hold B: +2 live souls, heal cap unchanged")
	_check(is_equal_approx(shipped.soul_flight_speed, 11.0) and is_equal_approx(shipped.max_heal_per_absorb, 15.0), "applier never mutates the shared tuning")

	# stacking with Richer Souls B (+2 cap) and Quicker Rite B (+2 speed) still lands both
	var stacked := SkillApplier.apply(_profile_with({&"pyre_open_hand": &"", &"pyre_quicker_rite": &"b", &"pyre_richer_souls": &"b", &"pyre_greater_hold": &"a"}), [], {&"soul": shipped})[&"soul"] as AshSoulTuning
	_check(is_equal_approx(stacked.soul_flight_speed, 14.5) and is_equal_approx(stacked.max_heal_per_absorb, 19.0), "stacked: speed 14.5, heal cap 19")

	# nodes: buyable, numbers, and the fields are gone
	for id: StringName in [&"pyre_open_hand", &"pyre_greater_hold"]:
		var node := tree.find(id)
		_check(not node.pending_field and not node.any_pending() and SkillRuntime.is_buyable_kind(node), "%s is buyable" % id)
	_check(tree.find(&"pyre_open_hand").effects[0].field == &"soul_flight_speed" and tree.find(&"pyre_open_hand").effects[0].value == 1.5, "Open Hand is +1.5 flight speed")
	_check(tree.find(&"pyre_greater_hold").fork_a[0].field == &"max_heal_per_absorb" and tree.find(&"pyre_greater_hold").fork_a[0].value == 2.0, "Greater Hold A is +2 heal cap")
	var props: Array[String] = []
	for prop in AshSoulTuning.new().get_property_list():
		props.append(String(prop["name"]))
	_check(not props.has("absorb_range_m") and not props.has("max_souls_per_absorb"), "no finite absorb range / count fields exist")
	_check(SkillTreeValidator.validate(tree).is_empty(), "tree validates")

	# budget rule: no Pyre or Vigil node (either fork) leaves any field worse than not owning it
	var checked := 0
	for node in tree.nodes:
		if node.style == SkillNode.Style.EDGE:
			continue
		for fork: StringName in ([&"a", &"b"] if node.has_fork() else [&""]):
			for effect in node.effects_for(fork):
				_check(SkillTreeValidator.benefits_player(effect), "%s/%s %s moves toward the player's benefit" % [node.id, fork, effect.limit_key()])
				checked += 1
	_check(checked >= 20, "covered %d Pyre/Vigil effects" % checked)
	_check_no_regression(tree, shipped)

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
