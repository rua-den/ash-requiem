# Veyr I · Service deck before the court fight

Exact candidate `a96d972d071cf7b5a5af883591dc152c194b36fd`, tree `59d8305e0731bdf9c833b3e05f7da8fd91e55f88`. [Packet](../../VEYR_I_PILOT_PACKET.md) · [native routes](routes.json) · [frame hashes](gallery.json).

## What the player can do

Complete one approach. Before 04a, use the court-side winch to open both ends of the deck, then return to the fork or carry on into the court. An optional trip now gives access to a shorter retry from CPR. A player who proceeds directly still earns CP1, reverse access and the Bellfoundry only after 04c. No saved field or validation change. OC and Advisor approved one wording clarification. After 04c the objective keeps only the existing arch instruction when the winch is already open.

## Real gameplay

Linux Godot 4.8, llvmpipe, stock Vesper, seed 1, simulated physical keys from fresh title. The probe waits for Results input grace before pressing Continue. A first exploratory North Weir probe sent Enter too early. The corrected baseline and candidate both entered playable Garden.

| View | Aqueduct 720p | Weir 1080p |
|---|---|---|
| Court arrival | [A](i-a-approach.jpg) | [B](i-b-approach.jpg) |
| Held G, still closed | [A](i-a-winch.jpg) | [B](i-b-winch.jpg) |
| Released and pressed again | [A](i-a-pulled.jpg) | [B](i-b-pulled.jpg) |
| Walking through court gate | [A](i-a-court-gate.jpg) | [B](i-b-court-gate.jpg) |
| Walking through fork gate | [A](i-a-fork-gate.jpg) | [B](i-b-fork-gate.jpg) |
| Back at the fork | [A](i-a-CPR.jpg) | [B](i-b-CPR.jpg) |

The [old position](early-base2-winch.jpg) stayed locked on afc28a80. The candidate opened only on a fresh press. Both paths reached Garden through 17 groups and 34 actors. Optional deck round trips took 13147 and 14196 scripted ticks. Direct A reached Garden in 11,395 ticks. Direct B matched the 12210-tick baseline. [Cold Continue](i-resume-cold.jpg) restored the open deck at CPR, then reached Garden after the original remaining fights. Moving the [B2 guard](weir-retry-b2-049.jpg) was rejected because the shield had already engaged before that reinforcement.

Designer GO for both sizes. At the sampled pose the short Winch label touches Kane's head slightly. The separate top prompt and drum remain readable. The label disappears on use. The simulated pad down button also opened the deck. [F1 at 720p](i-ux2-guide-1280.jpg) and [resized 1080p](i-ux2-guide-1920.jpg) held focus and froze movement, time and the save. Pointer Resume and simulated Start/Back passed. [04a combat](i-ux2-active.jpg) showed the guard objective. The first frame after 04c still showed the previous combat text. The focused test separately checked both resolved late objective strings.

RED 2/3 with missing shortcut eligibility and stale guidance, GREEN 3/3 on the new smoke, gate-entry and logic routes. The fixture exercises actual movement and gate operation with assisted encounter setup, forced write failure and fresh run reload. Native routes separately exercise real fights. No human discovery, duration or physical controller claims.

[Fresh campaign verification](chain.json) passed on the exact candidate. All 15 simulated input processes through cold title completed with eight seals, the Cradle open and all nine files unchanged on final readback.

## Delegated release

OC and Advisor reviewed the gameplay and images under delegated authority. Designer GO, independent QA SHIP on the exact candidate above. The owner has no recorded personal image review. The small winch label contact remains a visual limitation. Canonical Linux suite passed 260/260 in 1,995 seconds on the candidate archive. All tracked inputs matched after the run except 32 Godot-generated import sidecars. Windows release export succeeded on Linux. Windows execution was not tested.
