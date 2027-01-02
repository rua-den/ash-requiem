# Critic rubrics

Score only the specific player task and represented scenes. Use PASS / FAIL / UNKNOWN with capture ID, timestamp/tick or exact observed interaction; a score is not an opinion survey.

## UI and UX

- Understand: can the player name the current objective, available action, target, blocked reason and outcome from the normal camera?
- Hierarchy: prioritize danger, current objective and actionable inputs; no competing duplicate directions, decorative badges or world text covering the player/weapon/enemy.
- Feedback: interaction prompt states what happens and changes on success/failure; no stale text, misleading availability, hidden choice or unsolicited focus.
- Access: same task by keyboard/mouse and simulated controller; verify live icon/label switching, focus, back/close, pause, no input leaking; physical device remains untested unless actually used.
- Layout: real 1280×720 and 1920×1080 (or project minimum/native sizes), runtime resize, longest actual strings, text bounds, overlap against critical targets; check HUD and world prompts together.
- Art: use owner-approved anchor, same camera/lighting; UI must stay Ash, legible without turning the dark fantasy presentation into a high-contrast dashboard.

## Gameplay, combat and chapter depth

- Read → position → commit → adapt → resolve → exploit → expression. Identify which verb is degraded or strengthened.
- Player agency: encounters ask a meaningful choice, not filler waves or forced waiting. Alternate routes offer differentiated challenges without invalidating the unchosen route.
- Fairness: attack readable through pose/weapon motion; enemy roles, camera/offscreen readability, valid contact, recoveries and precision defenses. Respect the gameplay contract against overhead warning symbols or artificial attack graphics.
- Rhythm: quantify active fight ticks, forced wait, traversal and optional detours separately; compare same starting state and controls. More time is *not* automatically more depth. Record repetitions and meaningful choices.
- Combat integrity: existing input buffering, deterministic sim ticks, attack IDs, hit registries, no save/reward, gate or unlock drift. Don't tune harder to mask readability.
- Game feel: compare sequences including startup/contact/reaction/recovery, same enemy and loadout; presentation cannot write authoritative combat state. No global hitstop tweaks for local feel.
- Guard rails: stage and difficulty outcomes, two representative routes, checkpoint retry, successful Results/transition if affected, duration and worst-case loss. Never equate a bot route with human preference or discovery.

## Critic report

1. Exact revision and scenarios run.
2. Concrete evidence of up to 3 defects, ranked by player cost.
3. One hypothesis with scope; proposed fixes are not facts.
4. Verdict KEEP / HOLD / REJECT and untested areas.
5. No code writes; do not infer facts from author claims.
