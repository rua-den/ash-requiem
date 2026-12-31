#!/bin/bash
set -eu
t=$PWD/.agent-work/10c
export HOME=$t/prefix ASH_PART1_TEST_HOME=$t/prefix XDG_DATA_HOME=$t/prefix XDG_CACHE_HOME=$t/prefix/cache XDG_CONFIG_HOME=$t/prefix/config
mkdir -p "$HOME/part1-harness" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
touch "$HOME/.ash-part1-test"
cmd=(godot --headless --path . --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --script)
"${cmd[@]}" res://tests/tools/part1_journey/veyr_from_zero.gd -- mode=fresh seed=1 >"$t/I.log" 2>&1
grep VEYR_FRESH_PASS "$t/I.log"
i=$(sha256sum "$HOME/godot/app_userdata/ASH REQUIEM/veyr_r03.cfg"|cut -c1-64)
"${cmd[@]}" res://tests/tools/part1_journey/garden_after_veyr.gd -- profile=standard weapon=katana seed=1 branch=U scratch="$HOME/part1-harness" expected_i="$i" out="$HOME/part1-harness/garden.json" rebirth=watch >"$t/II.log" 2>&1
grep 'GARDEN_CHAIN_RESULT ok=true' "$t/II.log"
