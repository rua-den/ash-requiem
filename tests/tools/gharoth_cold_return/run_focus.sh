#!/bin/bash
set -eu
p="$PWD/.agent-work/cart"; run=$1; source=$2; action=$3; bits=$4; road=$5; seed=${6:-3}
home="$p/focus/runs/$run"; export HOME=$home ASH_PART1_TEST_HOME=$home XDG_DATA_HOME=$home XDG_CACHE_HOME=$home/cache XDG_CONFIG_HOME=$home/config
data='godot/app_userdata/ASH REQUIEM'
test ! -e "$home"; mkdir -p "$home/$data" "$home/cache" "$home/config"; touch "$home/.ash-part1-test"
for c in veyr_r03 garden_r01 morthis_r01 bragor_r01 nerissa_r01 gharoth_r01; do cp "$p/$source/$data/$c.cfg" "$home/$data/" ; done
args=(--headless); extra=(); if [[ -n "${NATIVE_CAPTURE:-}" ]]; then
  case "$NATIVE_CAPTURE" in
    1280x720) resize_width=1920; resize_height=1080;;
    1920x1080) resize_width=1280; resize_height=720;;
    *) echo "Unsupported native capture size" >&2; exit 2;;
  esac
  # A newly created, isolated HOME: fix ordinary display/FX settings before F5.
  # Never overwrite settings from a user's profile, or alter a campaign slot.
  cat >"$home/$data/input_settings.cfg" <<CFG
[game]
resolution="$NATIVE_CAPTURE"
render_scale=1.0
render_scale_chosen=true
effects_level=1
shake_percent=0
window_mode=0
vsync=false
camera_zoom=16.5
CFG
  args=(--display-driver x11 --rendering-method gl_compatibility --windowed --resolution "$NATIVE_CAPTURE" --disable-render-loop)
  mkdir -p "$home/frames"; extra=(pics="$home/frames" capture_size="$NATIVE_CAPTURE" resize_width="$resize_width" resize_height="$resize_height")
fi
godot "${args[@]}" --path . --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --script res://.agent-work/cart/focus/cold_return.gd -- action="$action" bits="$bits" road="$road" seed="$seed" out="$home/out.json" "${extra[@]}" >"$home/run.log" 2>&1
grep COLD_RETURN_DONE "$home/run.log"
