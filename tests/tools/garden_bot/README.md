# Garden bot

BOT NUMBERS, NOT HUMAN PLAY. `run_garden_bot.py` alone plays map III to Results from a new run (see its docstring).

Each result's `groups[].enemies.<kind>` also carries `stops` (how a telegraphed attack that never landed ended: the
body's next state, the last hit on it, seconds into the windup, Kane's distance) and `deaths` (the killing hit and how
long after spawning; `silent` = it never began an attack). Read only.

## Journey mode (`--journey`, `journey_bot.gd`)

The whole way through the real menus: a throwaway Veyr save holding Seal I, Campaign -> Veyr CONTINUE -> outro ->
Results -> CONTINUE TO THE GARDEN, maps III and IV, the rebirth, Results, MAIN MENU and the chooser.
It plays the shipped `GARDEN_OPEN` flag. BOT NUMBERS, NOT HUMAN PLAY.

    python tests/tools/garden_bot/run_garden_bot.py --journey --jobs 3
    python tests/tools/garden_bot/run_garden_bot.py --journey --only watch --pictures <dir>

Three runs: `watch` (branch U), `retry_skip` (branch D: stands still in 08c until killed, presses Results' RETRY,
skips the rebirth) and `quit_continue` (branch U: the process quits during the rebirth; a second one continues from
the menu). A quit rebirth ends at the title menu, not on Results.
