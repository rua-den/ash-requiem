# ADR-0028: Campaign work up to the Kagari stage before P7 closes

**Status:** ACCEPTED (2026-12-23, by direct owner instruction, quoted below). Nothing reaches players until `CampaignBook.GARDEN_OPEN` is switched on.
**Related:** [Garden R01 plan](../campaign/garden-r01/PLAN.md), [Veyr R03](../campaign/veyr-r03/README.md), [story](../story/README.md), [PROJECT_CHARTER.md](../PROJECT_CHARTER.md).

## Context
The charter lists campaign, cinematics and further bosses as non-goals before P7 passes. The owner already had the Veyr chapter built under that text. On 2026-12-23 the owner instructed: "gọi advisor để discuss thêm về plan dài và tiếp tục chạy mở mở map qua thêm cho tới stage Kagari nha" (discuss the long plan with the advisors and keep opening maps up to the Kagari stage).

## Decision
1. Build two maps after Veyr, the Kagari boss, Seal II and the skippable rebirth scene, as the plan describes. The orchestrator's reading, told to the owner the same day: this ends with the Kagari stage. The companion, later bosses, the Hub, the economy, voice and new films stay out.
2. P7 stays open and unchanged. Its gate, the scored 3-WAVE CHALLENGE, its records and rewards are not touched by this work.
3. The Garden has its own save file. The Veyr save format does not change.
4. New third-party assets still need a known permissive licence and the owner's approval from pictures.

## Alternatives
- Wait for P7: rejected by the owner's instruction.
- Extend the Veyr save and route classes: rejected, because older builds reject a new schema and a Replay could wipe Veyr progress.

## Consequences
- P7 evidence stays valid only while the scored mode is identical; scored bot runs are compared at each shared-code merge.
- More code and test time: the Garden smokes are capped at 120 s summed.
- Rollback: leave the flag off, or remove `game/campaign/garden/` and the chapter book.
