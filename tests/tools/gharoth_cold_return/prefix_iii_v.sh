#!/bin/bash
set -eu
t=$PWD/.agent-work/cart
export HOME=$t/prefix ASH_PART1_TEST_HOME=$t/prefix XDG_DATA_HOME=$t/prefix XDG_CACHE_HOME=$t/prefix/cache XDG_CONFIG_HOME=$t/prefix/config
data='godot/app_userdata/ASH REQUIEM'
mkdir -p "$HOME/part1-harness" "$HOME/$data" "$HOME/cache" "$HOME/config"; touch "$HOME/.ash-part1-test"
cp "$PWD/.agent-work/10c/prefix/$data/"{veyr_r03,garden_r01}.cfg "$HOME/$data/"
i=$(sha256sum "$HOME/$data/veyr_r03.cfg"|cut -c1-64); ii=$(sha256sum "$HOME/$data/garden_r01.cfg"|cut -c1-64)
cmd=(godot --headless --path . --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --script)
"${cmd[@]}" res://tests/tools/part1_journey/morthis_after_garden.gd -- profile=standard weapon=katana seed=1 branch=U scratch="$HOME/part1-harness" expected_i="$i" expected_ii="$ii" out="$HOME/part1-harness/morthis.json" pattern=JJK priority=nearest commands=1 well=1 >"$t/III.log" 2>&1
grep MORTHIS_CHAIN_RESULT "$t/III.log"
"${cmd[@]}" res://.agent-work/independent/iv_v_handoff.gd -- mode=play seed=3 >"$t/IV.log" 2>&1
grep IV_V_HANDOFF "$t/IV.log"
"${cmd[@]}" res://.agent-work/independent/v_vi_handoff.gd -- mode=play seed=3 >"$t/V.log" 2>&1
grep V_VI_HANDOFF "$t/V.log"
