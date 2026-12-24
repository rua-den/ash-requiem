# Garden bot

BOT NUMBERS, NOT HUMAN PLAY. `run_garden_bot.py` alone plays map III to Results from a new run (see its docstring).

Each result's `groups[].enemies.<kind>` also carries `stops` (how a telegraphed attack that never landed ended: the
body's next state, the last hit on it, seconds into the windup, Kane's distance) and `deaths` (the killing hit and how
long after spawning; `silent` = it never began an attack). Read only.

## Weapons, souls, stance

    python tests/tools/garden_bot/run_garden_bot.py --weapons katana gauntlets bow chain_whip --profiles standard weak --seeds 1 2 3 4 5
    python tests/tools/garden_bot/run_garden_bot.py --weapons chain_whip --profiles weak --reach 1.3
    python tests/tools/garden_bot/run_garden_bot.py --profiles weak --branches U --seeds 1 --no-soul

The shipped chapter only gives katana; the other weapons are armed by the driver after each map load. The bot stands at
a fixed distance per weapon, so compare `--reach` values before calling a weapon the cause. Per group each result also
has `lowest_health`, `soul_heal` (health really gained) and `longest_dry_s` (longest stretch with no hit on a foe).

## Journey mode (`--journey`, `journey_bot.gd`)

The whole way through the real menus: a throwaway Veyr save holding Seal I, Campaign -> Veyr CONTINUE -> outro ->
Results -> CONTINUE TO THE GARDEN, maps III and IV, the rebirth, Results, MAIN MENU and the chooser.
It plays the shipped `GARDEN_OPEN` flag. BOT NUMBERS, NOT HUMAN PLAY.

    python tests/tools/garden_bot/run_garden_bot.py --journey --jobs 3
    python tests/tools/garden_bot/run_garden_bot.py --journey --only watch --pictures <dir>

Three runs: `watch` (branch U), `retry_skip` (branch D: stands still in 08c until killed, presses Results' RETRY,
skips the rebirth) and `quit_continue` (branch U: the process quits during the rebirth; a second one continues from
the menu). A quit rebirth ends at the title menu, not on Results.
