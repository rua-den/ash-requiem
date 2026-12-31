#!/bin/bash
set -eu
t=$PWD/.agent-work/10c; run=$1; export TACTIC=$2
export HOME=$t/$run ASH_PART1_TEST_HOME=$t/$run XDG_DATA_HOME=$t/$run XDG_CACHE_HOME=$t/$run/cache XDG_CONFIG_HOME=$t/$run/config
data='godot/app_userdata/ASH REQUIEM'
mkdir -p "$HOME/part1-harness" "$HOME/$data" "$HOME/cache" "$HOME/config"
touch "$HOME/.ash-part1-test"
cp "$t/prefix/$data/veyr_r03.cfg" "$t/prefix/$data/garden_r01.cfg" "$HOME/$data/"
i=$(sha256sum "$HOME/$data/veyr_r03.cfg"|cut -c1-64); ii=$(sha256sum "$HOME/$data/garden_r01.cfg"|cut -c1-64)
args=(--headless)
if [[ -n "${DISPLAY:-}" ]]; then args=(--display-driver x11 --rendering-method gl_compatibility --windowed --resolution 1280x720 --disable-render-loop); export PROBE_FRAMES=$HOME/frames; mkdir -p "$PROBE_FRAMES"; fi
godot "${args[@]}" --path . --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --script res://.agent-work/10c/probe.gd -- profile=standard weapon=katana seed=1 branch=U scratch="$HOME/part1-harness" expected_i="$i" expected_ii="$ii" out="$HOME/part1-harness/morthis.json" pattern=JJK priority=nearest commands=0 well=0 >"$t/$run.log" 2>&1
grep 10C_VERIFIED "$t/$run.log"
