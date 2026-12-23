extends SceneTree

# Style score model smoke (P6-F01). Run:
#   godot --headless --path . --script res://tests/playtest/style_smoke.gd

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001

func _flat_config() -> StyleConfig:
	# Neutral modifiers so event weights can be asserted exactly.
	var c := StyleConfig.new()
	c.novelty_repeat_penalty = 0.0
	c.variety_per_distinct = 0.0
	c.pressure_per_event = 0.0
	c.farm_step = 0.0
	c.issen_passive_scale = 1.0
	c.damage_rank_drop = 0
	c.idle_accel_multiplier = 1.0
	c.loop_matches = c.loop_window + 1  # never a loop
	return c

## Plays a varied, active script for `seconds`; returns the highest rank index reached.
func _play_varied(m: StyleMeter, seconds: int) -> int:
	var moves: Array[StringName] = [&"light_opener_hit", &"light_follow_hit", &"light_finish_hit", &"heavy_neutral_hit", &"dash_attack_hit", &"heavy_finish_hit"]
	var targets: Array[StringName] = [&"a", &"b", &"c"]
	var best := 0
	for i in seconds * 4:
		m.record(&"hit", moves[i % moves.size()], targets[(i / 2) % targets.size()])
		m.advance(5)
		if i % 4 == 1:
			m.record(&"dodge")
		elif i % 6 == 3:
			m.record(&"issen_true")
		elif i % 10 == 7:
			m.record(&"perfect_guard")
		elif i % 12 == 11:
			m.record(&"kill")
		m.advance(10)
		best = maxi(best, m.rank_index)
	return best

func _sequence(m: StyleMeter) -> void:
	m.record(&"hit", &"light_opener_hit")
	m.advance(20)
	m.record(&"hit", &"light_follow_hit")
	m.advance(20)
	m.record(&"issen_true")
	m.advance(30)
	m.record(&"dodge")
	m.record(&"hit", &"heavy_finish_hit")
	m.record(&"kill")
	m.advance(40)
	m.record(&"damage_taken")
	m.advance(300)
	m.record(&"perfect_guard")

func _run() -> void:
	SkillSandbox.use_requested_profile()
	var c := StyleConfig.new()
	_check(c.rank_names.size() == c.rank_thresholds.size() and c.rank_names.size() == c.decay_per_second_by_rank.size(), "config tables line up")

	# Event-to-score.
	var m := StyleMeter.new(_flat_config())
	m.record(&"hit", &"a")
	_check(_near(m.points, 10.0), "hit scores its weight")
	m.record(&"kill")
	_check(_near(m.points, 35.0), "kill adds its weight")
	m.record(&"issen_true")
	_check(_near(m.points, 125.0), "true issen adds its weight")
	_check(_near(m.totals["precision"], 90.0), "precision total tracks issen")
	m.record(&"damage_taken")
	_check(_near(m.points, 65.0) and m.combo == 0, "damage subtracts points and resets combo")
	_check(m.record(&"bogus").is_empty() and _near(m.points, 65.0), "unknown event scores nothing")
	m.reset()
	m.record(&"damage_taken")
	_check(_near(m.points, 0.0), "points never go negative")
	var base := StyleMeter.new(_flat_config())
	base.record(&"issen_true")
	var dfl := StyleMeter.new(_flat_config())
	dfl.record(&"issen_deflect")
	var grd := StyleMeter.new(_flat_config())
	grd.record(&"perfect_guard")
	var plain := StyleMeter.new(_flat_config())
	plain.record(&"hit", &"a")
	_check(base.points > dfl.points and dfl.points > grd.points and grd.points > plain.points, "precision outscores a plain hit")

	# Rank boundaries (inclusive thresholds).
	for i in c.rank_thresholds.size():
		var t: float = c.rank_thresholds[i]
		_check(c.rank_index_for(t) == i, "rank %s at threshold" % c.rank_names[i])
		if i > 0:
			_check(c.rank_index_for(t - 0.01) == i - 1, "rank below %s threshold" % c.rank_names[i])
	var r := StyleMeter.new(_flat_config())
	_check(r.rank_name() == "D", "starts at D")
	for i in 10:
		r.record(&"hit", &"a")
	_check(_near(r.points, 100.0) and r.rank_name() == "C", "exactly 100 points is rank C")
	r.record(&"damage_taken")
	_check(r.rank_name() == "D", "damage can drop a rank")
	var cap := StyleMeter.new(_flat_config())
	for i in 100:
		cap.record(&"issen_chain")
	_check(cap.points <= cap.config.max_points and cap.rank_name() == "SS", "score is capped at the top rank")

	# Novelty: repeating one move scores less than varying.
	var rep := StyleMeter.new()
	var var_m := StyleMeter.new()
	var moves: Array[StringName] = [&"light_opener_hit", &"light_follow_hit", &"light_finish_hit", &"heavy_neutral_hit", &"dash_attack_hit", &"heavy_finish_hit"]
	for i in 6:
		rep.record(&"hit", &"light_opener_hit")
		rep.advance(10)
		var_m.record(&"hit", moves[i])
		var_m.advance(10)
	_check(var_m.points > rep.points, "varied moves outscore one repeated move")
	var first: Dictionary = rep.breakdown()[0]
	var last: Dictionary = rep.breakdown()[5]
	_check(float(last["novelty"]) < float(first["novelty"]) and float(last["novelty"]) >= rep.config.novelty_floor, "repeat novelty drops but respects the floor")
	_check(float(var_m.breakdown()[5]["variety"]) > float(rep.breakdown()[5]["variety"]), "variety bonus grows with distinct moves")
	_check(float(rep.breakdown()[5]["pressure"]) > float(rep.breakdown()[0]["pressure"]), "pressure grows with sustained events")

	# Decay and the combo window.
	var d := StyleMeter.new(_flat_config())
	d.record(&"issen_true")
	d.record(&"hit", &"a")
	_check(d.combo == 2, "combo counts events")
	var before := d.points
	d.advance(d.config.decay_grace_ticks)
	_check(_near(d.points, before), "no decay inside the grace window")
	_check(d.combo == 2, "combo survives until its window closes")
	d.advance(60)
	_check(d.points < before and _near(d.totals["decayed"], before - d.points), "points decay after the grace window")
	_check(d.combo == 0, "combo resets after the combo window")
	d.advance(100000)
	_check(_near(d.points, 0.0) and d.rank_name() == "D", "idle decay bottoms out at zero, rank D")
	var step_a := StyleMeter.new(_flat_config())
	var step_b := StyleMeter.new(_flat_config())
	step_a.record(&"issen_true")
	step_b.record(&"issen_true")
	step_a.advance(300)
	for i in 300:
		step_b.advance(1)
	_check(_near(step_a.points, step_b.points), "advance(n) equals n single ticks")

	# Deterministic replay.
	var a := StyleMeter.new()
	var b := StyleMeter.new()
	_sequence(a)
	_sequence(b)
	_check(_near(a.points, b.points) and a.rank_name() == b.rank_name() and a.combo == b.combo, "replay: same score, rank and combo")
	_check(a.breakdown() == b.breakdown() and a.explain() == b.explain(), "replay: identical breakdown")
	_check(a.snapshot() == b.snapshot(), "replay: identical snapshot")
	a.reset()
	_sequence(a)
	_check(a.snapshot() == b.snapshot(), "reset then replay matches a fresh meter")

	# Breakdown explains itself.
	var rows := b.breakdown()
	_check(rows.size() == 8 and rows[2]["event"] == &"issen_true" and bool(rows[2]["precision"]), "breakdown lists events with precision flag")
	var sum := 0.0
	for row in rows:
		sum += float(row["delta"])
	_check(_near(sum, float(b.totals["gained"]) - float(b.totals["lost"])), "breakdown deltas sum to gained minus lost")
	_check(b.explain().contains("issen_true") and b.explain().contains("novelty"), "explain text names factors")
	var capped := StyleMeter.new()
	for i in 200:
		capped.record(&"hit", &"a")
	_check(capped.breakdown().size() == capped.config.log_limit, "breakdown log is bounded")

	# P6-F02 anti-exploit proofs.
	_check_issen_kill_credit()
	var top := StyleConfig.new().rank_names.size() - 1
	var spam := StyleMeter.new()
	var spam_best := 0
	for i in 60 * 8:
		spam.record(&"hit", &"light_opener_hit", &"dummy")
		spam.advance(7)
		spam_best = maxi(spam_best, spam.rank_index)
	_check(spam_best < top - 1 and spam.rank_index < top, "single-move spam cannot sustain top rank")
	var farm := StyleMeter.new()
	var f0: Dictionary = farm.record(&"hit", &"m", &"dummy")
	for i in 6:
		farm.advance(20)
		farm.record(&"hit", &"m", &"dummy")
	var f1: Dictionary = farm.breakdown()[6]
	_check(float(f1["farm"]) < float(f0["farm"]) and float(f1["farm"]) >= farm.config.farm_floor, "same target+move farming earns diminishing points")
	farm.advance(farm.config.farm_window_ticks + 1)
	_check(float(farm.record(&"hit", &"m", &"dummy")["farm"]) == 1.0, "farm penalty recovers after the window")
	var other := StyleMeter.new()
	other.record(&"hit", &"m", &"dummy")
	other.record(&"hit", &"m", &"dummy2")
	_check(float(other.breakdown()[1]["farm"]) == 1.0, "a different target is not farmed")

	var varied := StyleMeter.new()
	var varied_best := _play_varied(varied, 40)
	_check(varied_best == top, "varied active play reaches top rank (best %d)" % varied_best)

	var idle := StyleMeter.new()
	_play_varied(idle, 40)
	var idle_rank := idle.rank_index
	idle.advance(60 * 15)
	_check(idle.rank_index < idle_rank, "inactivity drops rank")
	_check_idle_acceleration()

	var hurt := StyleMeter.new()
	_play_varied(hurt, 40)
	var hurt_rank := hurt.rank_index
	hurt.record(&"damage_taken")
	_check(hurt.rank_index < hurt_rank and hurt.combo == 0, "damage drops rank and resets combo")
	hurt.reset()
	_check(hurt.snapshot() == StyleMeter.new().snapshot() and hurt.record(&"hit", &"m", &"dummy")["farm"] == 1.0, "reset clears farm and decay state")

	var passive := StyleMeter.new()
	var active := StyleMeter.new()
	for i in 10:
		passive.advance(300)
		passive.record(&"issen_true")
	for i in 10:
		active.advance(60)
		active.record(&"hit", StringName("m%d" % i), &"a")
		active.record(&"issen_true")
		active.advance(60)
		active.record(&"hit", StringName("n%d" % i), &"b")
	_check(float(passive.breakdown()[9]["issen"]) < 1.0 and active.totals["gained"] > passive.totals["gained"], "passive issen waiting earns less than active varied play")

	print("STYLE_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

## The death notification is synchronous: kill Style is posted before the Issen that caused it.
func _check_issen_kill_credit() -> void:
	var cfg := StyleConfig.new()
	var counter_kills: Array[StringName] = [&"issen_true", &"issen_deflect", &"issen_execute"]
	for cause: StringName in counter_kills:
		var waiting := StyleMeter.new(cfg)
		var kill := waiting.record(&"kill", cause)
		_check(_near(kill["base"], cfg.event_weights[&"kill"]) and kill["move"] == &"kill",
			"%s still gets ordinary kill credit" % cause)
		var strike := waiting.record(&"issen_true")
		_check(_near(strike["issen"], cfg.issen_passive_scale), "%s cannot prime its own Issen" % cause)
		waiting.advance(1)
		_check(_near(waiting.record(&"issen_chain")["issen"], cfg.issen_passive_scale),
			"%s cannot prime the next defensive link either" % cause)

	var active := StyleMeter.new(cfg)
	active.record(&"hit", &"light_opener_hit")
	active.advance(cfg.issen_active_window_ticks)
	active.record(&"kill", &"issen_true")
	_check(_near(active.record(&"issen_true")["issen"], 1.0), "real recent offense still earns full Issen")
	active.advance(1)
	_check(_near(active.record(&"issen_true")["issen"], cfg.issen_passive_scale),
		"counter kill does not extend the genuine offense window")
	var ordinary := StyleMeter.new(cfg)
	ordinary.record(&"kill", &"heavy_finish_hit")
	_check(_near(ordinary.record(&"issen_true")["issen"], 1.0), "a non-Issen kill still counts as activity")


## Compare only acceleration: all three meters replay the same authored scoring history.
## The delayed config comes from the real Slow Embers B fork.
func _check_idle_acceleration() -> void:
	var base_config := StyleConfig.new()
	var plain_config := StyleConfig.new()
	plain_config.idle_accel_multiplier = 1.0
	var owned := SkillProfile.new()
	owned.unlocked["pyre_slow_embers"] = "b"
	var applied := SkillApplier.apply(owned, [], {&"style": base_config})
	var delayed_config := applied[&"style"] as StyleConfig
	_check(delayed_config.idle_accel_ticks == base_config.idle_accel_ticks + 60
		and delayed_config.idle_accel_multiplier == base_config.idle_accel_multiplier
		and delayed_config.decay_grace_ticks == base_config.decay_grace_ticks,
		"Slow Embers B shifts only the authored acceleration threshold")

	var stock := StyleMeter.new(base_config)
	var plain := StyleMeter.new(plain_config)
	var delayed := StyleMeter.new(delayed_config)
	var meters: Array[StyleMeter] = [stock, plain, delayed]
	for meter in meters:
		meter.record(&"hit", &"style_idle_probe")
		meter.record(&"dodge")
		meter.record(&"perfect_guard")
		meter.record(&"issen_true")
		meter.record(&"kill")
		meter.advance(base_config.idle_accel_ticks - 1)
	_check(stock.snapshot() == plain.snapshot() and delayed.snapshot() == plain.snapshot(),
		"same scoring history decays alike before the acceleration threshold")
	for meter in meters:
		meter.advance(1)
	_check(stock.snapshot() == plain.snapshot() and delayed.snapshot() == plain.snapshot(),
		"acceleration does not start on the threshold tick")

	var before := stock.points
	var per_tick := base_config.decay_per_second_by_rank[stock.rank_index] / StyleMeter.TICKS_PER_SECOND
	for meter in meters:
		meter.advance(1)
	_check(before - stock.points > before - plain.points
		and _near(before - stock.points, per_tick * base_config.idle_accel_multiplier)
		and _near(before - plain.points, per_tick)
		and delayed.snapshot() == plain.snapshot(),
		"first tick past the threshold applies authored multiplier, but not with Slow Embers B or multiplier 1.0")

	var until_delayed_threshold := delayed_config.idle_accel_ticks - delayed.tick
	delayed.advance(until_delayed_threshold)
	plain.advance(until_delayed_threshold)
	_check(delayed.snapshot() == plain.snapshot(), "Slow Embers B remains unaccelerated through its later boundary")
	before = delayed.points
	per_tick = base_config.decay_per_second_by_rank[delayed.rank_index] / StyleMeter.TICKS_PER_SECOND
	delayed.advance(1)
	plain.advance(1)
	_check(delayed.points < plain.points
		and _near(before - delayed.points, per_tick * base_config.idle_accel_multiplier)
		and _near(before - plain.points, per_tick),
		"Slow Embers B resumes accelerated decay one tick after its later threshold")

	delayed.record(&"hit", &"style_idle_resume")
	before = delayed.points
	delayed.advance(1)
	_check(_near(delayed.points, before), "a fresh scoring event restarts the ordinary grace window")
