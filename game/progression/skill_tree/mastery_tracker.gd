class_name MasteryTracker
extends RefCounted
## Per-run economy bookkeeping for the skill tree (S5 groundwork). It only observes: the arena forwards combat
## events it already hears, nothing here writes back into combat.
##
## 1. Base soul value absorbed this run (what Cinders are computed from, never a tree-modified number).
## 2. Mastery xp per Style (DMC "mastery by use"): Edge = variety and aerial work, Vigil = perfect guards and Issen,
##    Pyre = absorbs while enemies are alive. Every source has a paid-events limit and every Style a per-run cap, so
##    repeating one action never pays more than a short burst.
##
## `settle()` turns both into Cinders and Mastery xp on a SkillProfile at the end of a run.

## Most xp one Style can earn in one run. With rank thresholds 100 / 300 / 750 a maxed run can reach rank 1 on its own but never rank 2.
const RUN_XP_CAP := 120

# Edge. Variety bucket: first use of each distinct move and each weapon. Aerial bucket: launcher, slam and air hits.
const DISTINCT_MOVE_XP := 3
const NEW_WEAPON_XP := 6
const VARIETY_CAP := 70
const AERIAL_HIT_XP := 1
## Paid aerial hits per distinct move: spamming one launcher stops paying after this many.
const AERIAL_HITS_PER_MOVE := 4
const AERIAL_CAP := 50

# Vigil.
const PERFECT_GUARD_XP := 5
const PERFECT_GUARD_PAID := 12
const ISSEN_STRIKE_XP := 4
const ISSEN_STRIKE_PAID := 8
const ISSEN_KILL_XP := 6
const ISSEN_KILL_PAID := 5

# Pyre: a soul that arrives while enemies are alive pays; with PRESSURE_ENEMIES or more alive it pays extra.
const ABSORB_SOUL_XP := 3
const PRESSURE_BONUS_XP := 2
const PRESSURE_ENEMIES := 3
const ABSORB_SOULS_PAID := 30

## Sum of the base value of every soul that reached the player, less those flagged NO_CINDER (the only input of Cinder
## income).
var absorbed_base_value := 0
var souls_absorbed := 0
var settled := false

var _xp: Dictionary = {SkillNode.Style.EDGE: 0, SkillNode.Style.VIGIL: 0, SkillNode.Style.PYRE: 0}
var _moves_seen: Dictionary = {}
var _weapons_seen: Dictionary = {}
var _aerial_by_move: Dictionary = {}
var _variety_xp := 0
var _aerial_xp := 0
var _perfect_guards := 0
var _issen_strikes := 0
var _issen_kills := 0
var _paid_souls := 0
## soul id -> {value, cinder, flying}; diffed every frame, so a soul that vanishes while in flight has arrived.
var _souls: Dictionary = {}

# --- event feed (all read-only observers) ---

## A player hit landed. `move` is the style event (light_opener_hit, launcher_hit, air_light_2_hit ...).
func on_hit(move: String) -> void:
	if move == "":
		return
	if not _moves_seen.has(move):
		_moves_seen[move] = true
		_variety_xp = mini(_variety_xp + DISTINCT_MOVE_XP, VARIETY_CAP)
	if is_aerial_move(move):
		var paid := int(_aerial_by_move.get(move, 0))
		if paid < AERIAL_HITS_PER_MOVE:
			_aerial_by_move[move] = paid + 1
			_aerial_xp = mini(_aerial_xp + AERIAL_HIT_XP, AERIAL_CAP)
	_sync_edge()

func on_weapon_used(weapon_id: StringName) -> void:
	if weapon_id == &"" or _weapons_seen.has(weapon_id):
		return
	_weapons_seen[weapon_id] = true
	_variety_xp = mini(_variety_xp + NEW_WEAPON_XP, VARIETY_CAP)
	_sync_edge()

func on_perfect_guard() -> void:
	if _perfect_guards < PERFECT_GUARD_PAID:
		_perfect_guards += 1
		_sync_vigil()

func on_issen() -> void:
	if _issen_strikes < ISSEN_STRIKE_PAID:
		_issen_strikes += 1
		_sync_vigil()

## An enemy died. `by_issen` is true when an Issen strike killed it.
func on_kill(by_issen: bool) -> void:
	if by_issen and _issen_kills < ISSEN_KILL_PAID:
		_issen_kills += 1
		_sync_vigil()

## Call once per physics frame with the live soul list (AshSoulRules.souls) and the enemies currently alive.
func observe_souls(live: Array, enemies_alive: int) -> void:
	var present: Dictionary = {}
	for soul: Dictionary in live:
		var id := int(soul["id"])
		present[id] = true
		_souls[id] = {"value": int(soul["value"]), "cinder": not bool(soul.get(AshSoulRules.NO_CINDER, false)), "flying": int(soul["arrive_tick"]) >= 0 or bool((_souls.get(id, {}) as Dictionary).get("flying", false))}
	for id: int in _souls.keys():
		if present.has(id):
			continue
		var gone: Dictionary = _souls[id]
		_souls.erase(id)
		if bool(gone["flying"]):
			_on_soul_arrived(int(gone["value"]), enemies_alive, bool(gone["cinder"]))

func _on_soul_arrived(value: int, enemies_alive: int, cinder: bool) -> void:
	if cinder:
		absorbed_base_value += maxi(value, 0)
	souls_absorbed += 1
	if enemies_alive <= 0 or _paid_souls >= ABSORB_SOULS_PAID:
		return
	_paid_souls += 1
	var gain := ABSORB_SOUL_XP + (PRESSURE_BONUS_XP if enemies_alive >= PRESSURE_ENEMIES else 0)
	_xp[SkillNode.Style.PYRE] = mini(int(_xp[SkillNode.Style.PYRE]) + gain, RUN_XP_CAP)

# --- classification ---

## Launchers, slams and everything fought in the air (air_*, *_air_*, gauntlet rise / dive).
static func is_aerial_move(move: String) -> bool:
	return move.begins_with("air_") or move.contains("_air_") or move.begins_with("launcher") or move.begins_with("slam") \
		or move.contains("_rise_") or move.contains("_dive_")

# --- xp ---

func _sync_edge() -> void:
	_xp[SkillNode.Style.EDGE] = mini(_variety_xp + _aerial_xp, RUN_XP_CAP)

func _sync_vigil() -> void:
	_xp[SkillNode.Style.VIGIL] = mini(_perfect_guards * PERFECT_GUARD_XP + _issen_strikes * ISSEN_STRIKE_XP + _issen_kills * ISSEN_KILL_XP, RUN_XP_CAP)

## Xp earned so far this run for one Style (already capped).
func run_xp(style: SkillNode.Style) -> int:
	return int(_xp[style])

# --- end of run ---

## `xp` scaled by `permille`, rounded to nearest; any earned xp awards at least 1.
static func scaled_xp(xp: int, permille: int) -> int:
	if xp <= 0 or permille <= 0:
		return 0
	return maxi((xp * permille + 500) / 1000, 1)

## Banks Cinders and awards Mastery on `profile`. Cinders come from the BASE soul value only, through CinderBanking;
## nothing about the profile's owned nodes is read. Returns the report the results screen prints:
## {cinders: CinderBanking.bank() + {balance}, mastery: {style name: {xp, total, rank_before, rank}}}.
## `vow_multiplier` is VowRun.multiplier() (1.0 without Vows). `xp_permille` maps a SkillNode.Style to the encounter's
## Mastery scale (absent = unscaled). Runs once per tracker; a second call returns an empty dictionary.
func settle(profile: SkillProfile, won: bool, style_rank: String, tree: SkillTree = null, vow_multiplier: float = 1.0,
		xp_permille: Dictionary = {}) -> Dictionary:
	if settled or profile == null:
		return {}
	settled = true
	var skill_tree := tree if tree != null else SkillTree.shared()
	var bank := CinderBanking.bank(absorbed_base_value, won, style_rank, vow_multiplier)
	profile.cinders += int(bank["total"])
	bank["balance"] = profile.cinders
	var mastery: Dictionary = {}
	for style: SkillNode.Style in [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]:
		var key := String(SkillNode.STYLE_NAMES[style])
		var before := profile.mastery_rank(style, skill_tree)
		var gained := scaled_xp(run_xp(style), int(xp_permille.get(style, 1000)))
		var rank := profile.add_mastery_xp(style, gained, skill_tree)
		mastery[key] = {"xp": gained, "total": int(profile.mastery_xp.get(key, 0)), "rank_before": before, "rank": rank}
	return {"cinders": bank, "mastery": mastery}
