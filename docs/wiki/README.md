# Project wiki

`index.html` is one self-contained page (open it in a browser, no server needed).

Update: `python scripts/build_wiki.py` from the repo root. It rewrites only the regions between
`<!--auto:timeline-->`, `<!--auto:numbers-->` and `<!--auto:smokes-->` markers (commit timeline by day,
numbers box, smoke list) from `git log`, `tests/playtest` and `project.godot`. Only commit subjects and dates are used.

Everything outside the markers is hand-written (Vietnamese prose, English identifiers); edit it directly.
When a milestone lands, also refresh the "Tiếp theo" section from `docs/LONG_TERM_ROADMAP.md`.
