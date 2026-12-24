# ADR-0029: Chapter III (Morthis), Kagari as companion, and deeper campaign combat

**Status:** ACCEPTED (2026-12-24, by direct owner instruction, quoted below). `CampaignBook.MORTHIS_OPEN` was turned on the same day, after the bot gate passed at `30b55dc4` (no human play yet).
**Related:** [Morthis R01 plan](../campaign/morthis-r01/PLAN.md), [ADR-0028](0028-campaign-to-the-kagari-stage.md), [story](../story/README.md).

## Context
ADR-0028 stopped at the Kagari stage and kept the companion and later bosses out. On 2026-12-24 the owner wrote: "game thiếu chiều sâu quá, gọi advisor lên discuss tăng chiều sâu cả cốt tuyện và combat, sau khi thu phục kagari thì làm tiếp chương sau đi" (the game lacks depth; have the advisors discuss deeper story and combat; after Kagari is won over, build the next chapter).

Three advisors read the code separately. They agree that the engine is deep enough but the campaign never asks for it: any hit ends any body, souls only heal, and nearly every line on screen is an instruction. A bot that never defends still beat the Garden 10 out of 10 times.

## Decision
1. Build chapter III as one map (stage 5) with one boss, Seal III and a short ending from the B03 plates.
2. Kagari is a companion the player commands, never controls. She deals no health damage: she holds, pulls and shoots knots; Kane finishes.
3. Three combat rules, in the Morthis chapter only: threads (the kind of finishing hit matters), Kagari's command, and offering souls to her instead of healing.
4. Story lines that carry motive are added to Veyr and the Garden as text only. No save format changes.
5. P7 stays open. The Lab, the scored 3-WAVE CHALLENGE, records and rewards stay identical; fixed-seed bot runs are compared at every merge that touches shared code.

## Alternatives
- Switch the skill tree or more weapons on in the campaign: rejected. It adds numbers and moves, not decisions.
- A true freeze by lowering `MIN_SPEED_SCALE`: rejected. A foe frozen inside its cue would give an endless True Issen.
- Companion arrows that damage: rejected. Her hits would feed Kane's style, kills and souls.

## Consequences
- Bragor, the Hub, the economy, voice, new films and new third-party assets stay out.
- Rollback: leave the flag off, or remove `game/campaign/morthis/` and its entries in the chapter book.
