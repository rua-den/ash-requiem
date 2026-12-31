#!/bin/bash
set -eu
t=$PWD/.agent-work/cart
run=$1; mode=$2; seed=$3
export HOME=$t/$run XDG_DATA_HOME=$t/$run XDG_CACHE_HOME=$t/$run/cache XDG_CONFIG_HOME=$t/$run/config
data='godot/app_userdata/ASH REQUIEM'
mkdir -p "$HOME/$data" "$HOME/cache" "$HOME/config"
for c in veyr_r03 garden_r01 morthis_r01 bragor_r01 nerissa_r01 gharoth_r01; do cp "$t/prefix/$data/$c.cfg" "$HOME/$data/" ; done
if [[ -n "${4:-}" ]]; then cp "$t/$4/$data/gharoth_r01.cfg" "$HOME/$data/"; fi
godot --headless --path . --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --script res://.agent-work/cart/cart.gd -- mode="$mode" seed="$seed" out="$HOME/cart.json" >"$t/$run.log" 2>&1
grep CART_DONE "$t/$run.log"
