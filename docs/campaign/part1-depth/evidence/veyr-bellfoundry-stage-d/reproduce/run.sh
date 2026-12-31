#!/bin/bash
set -eu
t="$PWD/.agent-work/bell"; name=$1; strategy=$2; approach=${3:-A}; source=${4:-}; seed=${5:-1}
profile="$t/$name"; export HOME="$profile" ASH_PART1_TEST_HOME="$profile" XDG_DATA_HOME="$profile" XDG_CACHE_HOME="$profile/cache" XDG_CONFIG_HOME="$profile/config"
slot='godot/app_userdata/ASH REQUIEM'; test ! -e "$HOME"
mkdir -p "$HOME/$slot" "$HOME/cache" "$HOME/config"; touch "$HOME/.ash-part1-test"
if [[ -n "$source" ]]; then cp "$t/$source/$slot/veyr_r03.cfg" "$HOME/$slot/veyr_r03.cfg"; fi
godot --headless --path . --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --script res://.agent-work/bell/bell_bot.gd -- strategy="$strategy" approach="$approach" seed="$seed" out="$HOME/bell.json" >"$t/$name.log" 2>&1
grep BELL_DONE "$t/$name.log"
