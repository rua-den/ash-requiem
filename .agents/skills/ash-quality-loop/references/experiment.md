# Comparable experiment and blind review

## Capture contract
- Pin baseline and candidate revision separately. Same machine, graphics API, quality, scene, camera, resolution, seed, save state, difficulty, loadout, and input sequence. Separate user-data directories. Mark dynamic variance.
- Select representative scenes before seeing candidate; include worst case and unaffected/control scene. UI compare whole screens; timing/gameplay compare whole sequences and trace, not cherry-picked stills.
- Record actual invalid/missing runs and exclude them with reason; do not claim equivalence when setup differs. Captures from an old revision support only that revision.
- Keep an owner-approved reference anchor. Calibrate critic against both noisy/over-sharp and muddy/unreadable alternatives. Avoid optimizing only contrast, brightness or screenshot detail.
- Where possible choose one measurable indicator per hypothesis (overlap count, prompt correctness, wrong navigation attempts, combat active ticks, waiting ticks, missed inputs, etc.) and one regression guard. Record units, baseline, candidate, and threshold ahead of work. No universal magic threshold.

## Blind vote (taste or near tie)
Use at least three fresh reviewers, each with the same explicit question and rubric. Use randomized neutral names and independent per-reviewer left/right swaps; keep mapping hidden until all votes are locked. Add an identical pair as attention control; do not count it in the tally. Reviewers choose A/B/SAME with confidence and observable rationale (sequence for motion); do not show candidate identity, builder argument, or prior opinions.

Accept only if candidate wins >2/3 across non-control comparisons (SAME is not a win), a majority of valid judges prefer candidate overall, and no scene type has more baseline votes than candidate votes. If half or more of reviewers confidently invent a difference on identical control, invalidate and rerun. Flag side bias; do not remove judges to make an otherwise losing candidate win. Report per-scene votes, worst loss, ties and exclusions. If quota/access prevents valid review, HOLD not “passed A/B”. Owner may explicitly accept a taste decision; mark that separately.

## Drift guard
Every 2–3 accepted rounds compare exact current and approved starting build across the same scene bank. Check readability/contrast, visual hierarchy, forced waits, total and active time, FPS/frame time, progression and route outcomes. If net drift violates approved direction or guard, bisect/revert contributing changes before adding new polish. A local win cannot overrule global loss.
