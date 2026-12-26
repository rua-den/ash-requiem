# ASH REQUIEM · Dot · Part I to the last order
Owner direction: 26 Dec 2026, 11:52 ICT. This is the Dot entry for this campaign, not the Codex team. Continue on verified live main; do not restart Veyr, rewrite Codex prompts or touch another coordinator's unmerged work. Initial audited main: `486cc3d3004e2c3cf380a8ef5c2995e8b00ef0e3`, 0.8.6. At that base the normal menu leads through Veyr, Garden and Morthis. Three of eight leaders are implemented; the throne is not playable. No newly verified player or physical-device results are implied.

## Six active lanes (model: gpt-6.2-astra)
| Dot lane | Effort | Ownership |
|---|---|---|
| OC | ultra | Real F5/menu/results integration, contracts, ordered commits, one integration branch per milestone, Linux release gates, push/merge. |
| Advisor | ultra | Independently inspect canon and scope against player-visible state; jointly plan and review with OC. Merge authorized; coordinate with OC so there is never a second writer. |
| Design / story / world | max | Regional clues, encounter teaching and resolution, authored dialogue, story data and canon ledger. No save writes. |
| UI/UX / visual | max | Region-specific silhouettes, terrain, boss tells, presentation-only cues, native rendering/legibility. |
| Development | high | Campaign routing, regional mechanics, save transaction and deterministic runtime; never a second combat engine. |
| Independent QA | ultra | Black-box player inputs, negative gates, cold retry, canonical suite, native images and final GO/HOLD on exact candidate. |

gauMilo reports, not a seventh lane. Workers use separate local worktrees with disjoint files and hand their local SHAs to OC. Keep at most two heavy Godot jobs on the shared host. Linux Godot 4.8 only. Windows, physical controller and human acceptance are NOT_RUN rather than blocking or PASS. Preserve Codex's model/effort list and its prompt unchanged. Preserve scored Lab, user settings, prior campaign slots and author license evidence. No release/tag or force push.

## Road to playable Part I
Six milestones follow the story bible, not the number of plates or files. Each one starts from the last verified main. Status at handoff creation: **0/6 new milestones accepted; 3/8 existing leaders; 0/1 throne fight; 0/1 commanded retreat; 0/1 epilogue.** Track each denominator separately. Planning, art, an injected outcome or a green smoke alone never increments a player milestone.

| Gate | Player action and irreversible consequence | Not accepted as a substitute |
|---|---|---|
| IV · Bragor, Foundry | After Morthis and his ending, reach a lived-in working foundry, learn its hammer/repair rhythm, ask Kagari to pull the **chain**, personally open three armor sections and subdue Bragor. Earn Seal IV once; recognize the shared forge mark on Vesper/0730 on the way to the Cradle. | Damage sponge, pulling boss, save flag granted from menu. |
| V · Nerissa | Exit the false Veyr memory through the physical cue with Kagari, resist the false sword, win the encounter and earn V once. Missing the cue resets only the local attempt. | Timer or skip button awards the seal. |
| VI · Gharoth | Interrupt three military supply roots using Kane close and Kagari at distance; preserve the civilian ration/evacuation route, subdue Gharoth, earn VI once. | Killing all NPCs or destroying civilian supplies. |
| VII · Nocthar | Read the real body's planted heel among projections without relying on colour alone; discover the ignored peace petition and earn VII once. | Duplicate enemies sharing one HP bar with no readable distinction. |
| VIII · Azrakar | Confront what Tur did in the war; protect the surrendering enemy when dodging would save only Kane. Earn VIII once; all eight specifically identified earned seals open the throne. | Level, boss-count or inventory length as the gate. |
| Throne + the last order | Win the ninth fight against Malachar (no ninth seal); the city shield still holds. Only the player's distinct evacuation order initiates retreat. Open the Cradle **from the inside**, evacuate both sides, part from Tur, show the two apples and resolve the ending on cold reopen. | Credits on boss kill, chapter-select unlock instead of playing, Heaven/Part II teaser. |

Gate every milestone: direct F5/title and prior Results paths, real input navigation/combat, negative and duplicate/retry cases, corrupt/write failure where relevant, cold relaunch, isolation of earlier saves, native 720/1080 review, exact-SHA validator and canonical CI, separate independent GO, then verify merged main. Respect normal repository checks; no check bypass. Human visual taste and untested devices stay separate.

## Current lane lease · IV
Integration: `dot/part1-iv-bragor`. OC: shared title/menu, Results, arena glue and this handoff. Advisor: independent read-only arc audit. Design: `game/campaign/bragor/story/`, independent story smoke and story/encounter ledger. Visual: `game/campaign/bragor/art/`, renderer review. Dev: remaining `game/campaign/bragor/`, CampaignBook and dev smoke. QA: independent IV-specific audit/smokes, isolated profiles and baseline comparison. Repo smokes auto-discover playtest scripts. No chapter marked complete from a scripted fixture. See [the existing narrative source index](../../story/README.md) for canonical names, reference plates, unresolved taste questions, and ending sequence.


## Where the work lives
- [Encounter design, canonical and newly authored beats, source-plate ledger](STORY_AND_ENCOUNTERS.md). A black box or artwork in this document is not a playable feature.
- In the Godot 4.8 project, **F5 → Campaign**. A fresh profile begins in Veyr; finishing Morthis’s ending opens **IV · The Foundry** in the chooser (or **Continue to the Foundry** from his first victory). In the foundry the player reads a physical anvil mark and breaks the smith's armor. F6 map-only is for inspection and must not mint player progress.
- Starting evidence: native Linux bot completed III at original main in 176.6 simulated seconds, zero deaths; its I–II preconditions were fixtures. The independently saved III record then powered a separate regular-title run in IV increment A. That tested plumbing, not the later hammer-hand, riveter, balancing, final art, Windows, controller or human readability.
- Increment A remote: `3f04a9d43a2924134d6ce73c2f37ee56579e0f91`. Initial forge including anvil and 3→2→1→0 plate break, real cold restart and defeat/retry observed on its matching local gameplay tree. Increment B (`a086cedc4f9332f3e3633e1e367c6a3519a53a64`) adds true tutorial foes and a physical anvil lure, plus a monotonic saved ending acknowledgement. B must be validated independently; no A result is promoted to B.

- [Linux journey evidence and exact release checkpoints](LINUX_JOURNEY.md); counts here are durable per-stage records rather than a percentage inferred from artwork.

Kết quả chơi đầy đủ và trạng thái phát hành (bản ghi có ngày): [DOT_DELIVERY.md](DOT_DELIVERY.md).
