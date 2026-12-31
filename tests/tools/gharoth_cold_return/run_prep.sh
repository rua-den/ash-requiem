#!/bin/bash
set -eu
p="$PWD/.agent-work/cart"; run=$1; mode=$2; seed=${3:-3}; after=${4:-}
home="$p/$run"; export HOME=$home ASH_PART1_TEST_HOME=$home XDG_DATA_HOME=$home XDG_CACHE_HOME=$home/cache XDG_CONFIG_HOME=$home/config
data='godot/app_userdata/ASH REQUIEM'; test ! -e "$home"
mkdir -p "$home/$data" "$home/cache" "$home/config"; touch "$home/.ash-part1-test"
for c in veyr_r03 garden_r01 morthis_r01 bragor_r01 nerissa_r01 gharoth_r01; do cp "$p/prefix/$data/$c.cfg" "$home/$data/" ; done
extra=(); if [[ -n "$after" ]]; then extra=(after="$after"); fi
godot --headless --path . --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --script res://.agent-work/cart/focus/cart-prep.gd -- mode="$mode" seed="$seed" out="$home/cart.json" "${extra[@]}" >"$p/$run.log" 2>&1
grep CART_DONE "$p/$run.log"
