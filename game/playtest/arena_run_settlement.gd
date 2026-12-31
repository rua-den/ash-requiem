extends RefCounted
## Run-end settlement of the playtest arena: folds the last style reading into the run stats, builds the summary the
## results screen shows and adds the Vow and skill-tree economy lines. It only reads combat state and writes the
## summary Dictionary (and, for normal combat, the saved profile); the arena stays the owner of `finished` and `results`.

## The scored encounter whose payout numbers scale the Combat Lab's Cinders and Mastery.
const LAB_ENCOUNTER_PATH := "res://game/playtest/encounter/combat_lab.tres"

var _stats: AshRunStats
var _style: StyleMeter
var _mastery: MasteryTracker
## With `defer_writes` the combat summary is ready at once; disk writes are queued off the kill frame.
## Economy is reported only after `flush_writes()` actually saves the award.
var defer_writes := false
## False for a fighter only the dev flag offers: no records, Cinders or Mastery.
var banks_progress := true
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
## Mastery at the loss rate, without a Results screen. Other modes and Training do nothing.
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
		summary["defeat_tip"] = "Dodge through the incoming bolt."
	elif not attack.is_empty():
		summary["defeat_reason"] = "DEFEATED BY ENEMY STRIKE"
		summary["defeat_tip"] = "Watch the enemy swing, then dodge or guard."
	else:
		summary["defeat_reason"] = "DEFEATED"
		summary["defeat_tip"] = "Watch the enemy swing, then dodge or guard."

## Vows taken this run go into the summary and the loadout hash. With none or in Training nothing is added.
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

## Local best-score board (never in practice or Campaign): enters a qualifying run into the
## Lab or Endless board and adds `summary["record"]` = {board, place, is_new_best, best_before, best}.
func _settle_records(summary: Dictionary) -> void:
	if not banks_progress or PlaytestSession.is_training() or PlaytestSession.is_campaign():
		return
	var board := RunRecords.BOARD_ENDLESS if PlaytestSession.endless else RunRecords.BOARD_LAB
	var record := RunRecords.settle(board, summary, String(CharacterRegistry.selected()), _pending_writes if defer_writes else null)
	if not record.is_empty():
		summary["record"] = record

## Skill tree economy for normal runs: banks Cinders and Mastery into the saved profile and adds
## the report to the results summary. Training and the tutorial do not read or write progression.
func _settle_economy(summary: Dictionary, souls: AshSoulDirector, enemies_alive: int, won: bool) -> void:
	if souls != null:
		_mastery.observe_souls(souls.rules.souls, enemies_alive)  # a soul that landed this very frame
	if not banks_progress or not SkillRuntime.active():
		return
	var profile := SkillRuntime.current_profile()
	# Freeze this run's award without touching the active profile on the kill frame.
	var staged := SkillProfile.new()
	staged.cinders = profile.cinders
	staged.mastery_xp = profile.mastery_xp.duplicate()
	var bank_rank := _style.banking_rank(String(summary.get("rank", "D")))
	var lab := _scored_lab()
	var xp_permille: Dictionary = {} if lab == null else {SkillNode.Style.EDGE: lab.edge_xp_permille,
		SkillNode.Style.VIGIL: lab.vigil_xp_permille, SkillNode.Style.PYRE: lab.pyre_xp_permille}
	var report := _mastery.settle(staged, won, bank_rank, null, VowRun.multiplier(), xp_permille)
	if report.is_empty():
		return
	if lab != null:
		_apply_encounter_payout(lab, report, staged, profile.cinders, won, bank_rank)
	var target := SkillProfile.config_path
	if defer_writes:
		_pending_writes.append(func() -> void: _commit_economy(profile, staged, target, report, summary))
	else:
		_commit_economy(profile, staged, target, report, summary)

## The encounter whose payout applies: only the scored Combat Lab, so null in Endless, Campaign and practice.
func _scored_lab() -> AshEncounterDef:
	if PlaytestSession.mode != PlaytestSession.Mode.PLAY or PlaytestSession.endless:
		return null
	return load(LAB_ENCOUNTER_PATH) as AshEncounterDef

## Re-banks the scored Lab's Cinders at the encounter's payout.
func _apply_encounter_payout(lab: AshEncounterDef, report: Dictionary, staged: SkillProfile, balance_before: int, won: bool, bank_rank: String) -> void:
	var bank := CinderBanking.bank(_mastery.absorbed_base_value, won, bank_rank, VowRun.multiplier(), lab.cinder_permille)
	staged.cinders = balance_before + int(bank["total"])
	bank["balance"] = staged.cinders
	report["cinders"] = bank

func _commit_economy(profile: SkillProfile, staged: SkillProfile, target: String, report: Dictionary, summary: Dictionary) -> void:
	var previous_cinders := profile.cinders
	var previous_mastery := profile.mastery_xp
	profile.cinders = staged.cinders
	profile.mastery_xp = staged.mastery_xp
	# Use the original profile's write policy (in particular, synthetic fixtures cannot save).
	var error := profile.save(target)
	if error != OK:
		profile.cinders = previous_cinders
		profile.mastery_xp = previous_mastery
		summary["progression_save_failed"] = true
		push_warning("Could not save the run's skill progress (error %d). No award was applied." % error)
		return
	summary["economy"] = report
