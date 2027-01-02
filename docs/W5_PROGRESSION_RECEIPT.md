# W5: settled progression receipt (T3a → T3b)

Read `summary.get("progression_receipt", {})` from the same summary passed to `AshResultsScreen.show_results`. The arena creates one snapshot after deferred persistence and chapter-style settlement, before showing Results. Dictionaries and arrays in it are recursively read-only. Disk, signals, live mastery observer and current slot ownership are **not** presentation inputs. Reopening the same summary must show the same values, without settling again.

| Field | Meaning |
|---|---|
| `mode`, `chapter`, `run_id`, `outcome` | Actual mode (campaign, lab = scored, endless, training, combat_lab = practice, tutorial), chapter ID or empty, campaign run ID when available or transient arena instance ID, VICTORY/DEFEAT. Not a save key. Rematch has its own finish path. |
| `weapon_unlocks: Array[StringName]` | First durably committed unlock IDs in this attempt. T3a only produces `gauntlets` (Moon) on Varkhan's first Seal I. Source copy: Varkhan / Seal I; location: Campaign → Weapons. A prior Seal, F6 preview, or cold replay of the outro is not a new unlock. |
| `weapon_mastery: Dictionary` | Weapon ID → `{xp_before, xp_after, xp_delta, rank_before, rank_after}` integers for successful writes. Includes connected maps for the same chapter run. No ownership transfer to the view. |
| `chapter_cinders: int`, `chapter_best: Dictionary` | Actual positive Cinders paid by this chapter settlement; a new saved chapter best as `{rank, best}`, or empty. Results' legacy chapter display may show its running reward total; do not use that as a fresh payout. |
| `score_cinders: int`, `style_mastery: Dictionary`, `record: Dictionary` | Actual scored-mode Cinders; positive skill-tree XP entries by style (`xp, total, rank_before, rank`); existing committed board placement (`board, place, is_new_best, best_before, best`), else empty. A protected newer Lab board has no placement, delta or save error; the current Endless board can still advance. Separate from weapon XP and chapter rewards. |
| `failed: Array[StringName]` | Failed components: `weapon_mastery`, `economy`, `chapter_reward`, `chapter_style`, `record`. A failure is not a reward. An independent write can still succeed. Existing pending mastery retry/exit stays responsible for persistence; never retry from UI or mutate a frozen receipt. |
| `has_delta: bool` | True iff at least one genuine committed change exists. Failure-only/empty receipts add no progression page; preserve failure status and the intended route. |

No new entitlement, persistent receipt, profile field, payout or reward tier. Successful progress survives closing the game; a presentation receipt is deliberately session-only. T3b owns the Next/Continue page and navigation; T3a does not introduce an extra screen.
