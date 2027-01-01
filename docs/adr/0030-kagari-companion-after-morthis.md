# ADR-0030: Kagari as a companion after Morthis (design lock R04)

**Status:** PROVISIONAL. Design lock [R04-01..09](../ASH_REQUIEM_DESIGN_LOCK.md) is the owner's; the numbers and the damage, credit and interrupt rules below were chosen by an agent so the slice can be played, and the owner has not accepted them.
**Related:** [ADR-0029](0029-morthis-chapter-and-companion.md).

## Where it applies
The campaign chapters after Morthis (IV to the finale), and only while the companion is Kagari. Morthis keeps ADR-0029 unchanged. When Kagari is the player (New Game+), Kane as companion behaves as before.

## What was already there (R04-03, -04, -06, -07)
One contextual command (STILL, then PULL inside it), the Still zone as a local time domain, the recharge, and Soul Offering shortening it: [companion.gd](../../game/campaign/morthis/companion/companion.gd).

## Added
| Rule | Choice |
| --- | --- |
| Bow (R04-01, -02, -05) | 6 damage every 2.5 s, on Kane's selected enemy, else the one nearest him, within 10 m and with no wall between. |
| Limits | Leaves at least 1 health. Never targets a boss (the list in `boss_limits.tres`), so no phase gate can be crossed. |
| Credit | Health only, not a hit event: no Style, souls, Demon Energy, Mastery or kill, and no flinch. The playtest log writes `ally_hit`. |
| Struck (R04-08) | An enemy swing, caster bolt or archer arrow through her spot stops her for 0.75 s: the draw or cast drops and a forming Still breaks with no recharge owed. Then 1.5 s in which she cannot be stopped again. |
| Bond (R04-09) | Tier 1, 2, 3 after 1, 3, 5 chapters finished after Morthis, read from those chapters' seals. Tier 1: recharge x0.85. Tier 2: Still lasts 1 s longer. Tier 3: two arrows per draw. Her card shows the tier. |

Every number and switch is in [companion_tuning.tres](../../game/campaign/morthis/companion/companion_tuning.tres). All of it runs on simulation ticks with no random draw. No save format changes.

## Not covered
- Boss hazards that are not a swing, bolt or arrow (palms, feathers, knives, ink echoes, slams by custom boss scripts) do not stop her.
- Her bow does nothing in a fight that has only a boss.
