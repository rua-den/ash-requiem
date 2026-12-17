extends RefCounted
## Run-end settlement of the playtest arena: folds the last style reading into the run stats, builds the summary the
## results screen shows and adds the Vow and skill-tree economy lines. It only reads combat state and writes the
## summary Dictionary (and, flag-gated, the saved profile); the arena stays the owner of `finished` and `results`.

var _stats: AshRunStats
var _style: StyleMeter
var _mastery: MasteryTracker
## With `defer_writes` the summary is complete at once but the disk writes (records.cfg, skills.cfg) are queued;
## the arena calls `flush_writes()` a frame later so the kill frame carries no file I/O.
var defer_writes := false
var _pending_writes: Array = []

func _init(stats: AshRunStats, style: StyleMeter, mastery: MasteryTracker) -> void:
	_stats = stats
	_style = style
	_mastery = mastery

## Runs the queued writes (no-op when none).
func flush_writes() -> void:
	var queued := _pending_writes
	_pending_writes = []
	for write in queued:
		(write as Callable).call()

## The summary for `outcome` ("VICTORY" / "DEFEAT") after `elapsed` seconds. `enemies_alive` is the live enemy count.
func summarize(outcome: String, elapsed: float, player: Node, souls: AshSoulDirector, enemies_alive: int) -> Dictionary:
	_stats.observe_style(_style.snapshot())
	var summary := _stats.summary(elapsed, outcome)
	_note_vows(summary, player)
	_settle_economy(summary, souls, enemies_alive, outcome == "VICTORY")
	return summary

## Endless run left from Pause: enters the wave, kills and time reached into the Endless board and banks Cinders and
## Mastery at the loss rate (flag-gated like any run), without a Results screen. Other modes and Training do nothing.
func record_abandoned(elapsed: float, wave: int) -> void:
	if not PlaytestSession.endless or PlaytestSession.is_training():
		return
	_stats.observe_style(_style.snapshot())
	var summary := _stats.summary(elapsed, "ABANDONED")
	summary["wave"] = wave
	_settle_records(summary)
	_settle_economy(summary, null, 0, false)

## Adds the last wave, the local-records block and readable defeat copy after the arena has settled the run.
func add_defeat_context(summary: Dictionary, wave: int) -> void:
	summary["wave"] = wave
	_settle_records(summary)
	if String(summary.get("outcome", "")) != "DEFEAT":
		return
	var attack := String(summary.get("defeat_attack", ""))
	if attack == "caster_bolt":
		summary["defeat_reason"] = "DEFEATED BY CASTER BOLT"
		summary["defeat_tip"] = "Dodge through the red bolt cue."
	elif not attack.is_empty():
		summary["defeat_reason"] = "DEFEATED BY ENEMY STRIKE"
		summary["defeat_tip"] = "Read the attack cue, then dodge or guard."
	else:
		summary["defeat_reason"] = "DEFEATED"
		summary["defeat_tip"] = "Read the attack cue, then dodge or guard."

## Vows taken this run go into the summary and the loadout hash. With none (flag off, Training) nothing is added.
func _note_vows(summary: Dictionary, player: Node) -> void:
	var vow_ids := VowRun.ids()
	if vow_ids.is_empty():
		return
	var slots: Array[String] = []
	var loadout: Variant = player.get("weapon_loadout") if player != null else null
	if loadout is WeaponLoadout:
		for def in (loadout as WeaponLoadout).slots:
			slots.append(String(def.id) if def != null else "")
	var base := "%s|%s" % [CharacterRegistry.selected(), ",".join(slots)]
	summary["vows"] = vow_ids
	summary["vow_multiplier"] = VowRun.multiplier()
	summary["loadout_hash"] = VowRun.loadout_hash(base)

## Local best-score board (independent of the skill tree flag, never in Training): enters a qualifying run into the
## Lab or Endless board and adds `summary["record"]` = {board, place, is_new_best, best_before, best}.
func _settle_records(summary: Dictionary) -> void:
	if PlaytestSession.is_training():
		return
	var board := RunRecords.BOARD_ENDLESS if PlaytestSession.endless else RunRecords.BOARD_LAB
	var record := RunRecords.settle(board, summary, String(CharacterRegistry.selected()), _pending_writes if defer_writes else null)
	if not record.is_empty():
		summary["record"] = record

## Skill tree economy (flag-gated, never in Training): banks Cinders and Mastery into the saved profile and adds
## the report to the results summary. With the flag off nothing is read or written.
func _settle_economy(summary: Dictionary, souls: AshSoulDirector, enemies_alive: int, won: bool) -> void:
	if souls != null:
		_mastery.observe_souls(souls.rules.souls, enemies_alive)  # a soul that landed this very frame
	if not SkillRuntime.active():
		return
	var profile := SkillRuntime.current_profile()
	var report := _mastery.settle(profile, won, String(summary.get("rank", "D")), null, VowRun.multiplier())
	if report.is_empty():
		return
	if defer_writes:
		var target := SkillProfile.config_path
		_pending_writes.append(func() -> void: profile.save(target))
	else:
		profile.save()
	summary["economy"] = report
