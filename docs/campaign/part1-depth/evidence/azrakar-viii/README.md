# Azrakar VIII · Breaking and restoring the brace

Candidate `cb97feb164600d7d3349b629a481e3b19edf706f`. Linux Godot 4.8 X11 gameplay from title entry with an earned VII, cold surrender and real guard inputs. [Before](../azrakar-viii-baseline/README.md) · [Observed clip times, words, positions, checks and hashes](routes.json) · [Focused test](focused.txt)

| Crossing | Right, 720p | Left, 1080p |
| --- | --- | --- |
| Before releasing Guard | [Supporting](1-partial.jpg) | [Supporting](2-partial.jpg) |
| Interrupted | [Miss](1-lost.jpg) · [25 ticks](1-stopped.jpg) · [49 ticks](1-last.jpg) | [Miss](2-lost.jpg) · [25 ticks](2-stopped.jpg) · [49 ticks](2-last.jpg) |
| New attempt | [Kneel](1-retry.jpg) · [Fresh call](1-cover-0.jpg) | [Kneel](2-retry.jpg) · [Fresh call](2-cover-0.jpg) |
| Walk to safety | [Middle](1-cover-22.jpg) · [Last step](1-cover-43.jpg) · [Clear](1-clear.jpg) | [Middle](2-cover-22.jpg) · [Last step](2-cover-43.jpg) · [Clear](2-clear.jpg) |
| Guide during miss | [720p](1-guide-1280.jpg) · [1080p](1-guide-1920.jpg) | [720p](2-guide-1280.jpg) · [1080p](2-guide-1920.jpg) |

In the control the soldier's feet continued stepping in place. Kane still called him forward through the retry. After the change the same soldier holds his interrupted pose at 0.167 seconds in Walk, the call clears and the kneel returns on retry. A successful brace can deliver the original call again. Kagari briefly overlaps his outline, particularly at 720p. The interruption is clearest across consecutive frames.

## Evidence

- Both ordinary routes had wrong-side, pre-held and early-release misses. The third miss came at 829, the fourth attempt at 884 and Seal VIII at 1164. All four ending beats preceded entry to the Throne. No seal at surrender. Each control and candidate pair had 84 matching gameplay and frame records.
- Both guide pairs had 97 matching records each and finished at driver index 1156. Guide input is a separate run with its own control. F1, stable pose, save and time, resize round trip, focus, pointer Resume and simulated Start and Back passed. All four runs preserved the seven earlier files byte for byte.
- The focused test reproduced 20 failures in 106 checks, then passed all 106. The tests include a gap before speech, an occupied queue, extra pending lines and repeated interruption. The fix uses route-owned subtitles only. No shared queue or rescue logic changes.
- Independent QA SHIP and delegated Designer GO. Human playtime, comprehension, physical gamepad and Windows execution remain unverified. Windows export succeeded on Linux.

OC and Advisor gave delegated GO after inspecting both mirrored crossings and comparing the controls. The owner has no recorded personal image review. Existing art and the palm cutaway are unchanged.

The clean Linux canonical suite passed 264/264 in 947 seconds with two workers. All 3,667 tracked inputs matched before import. Only generated import sidecars differed afterward.
