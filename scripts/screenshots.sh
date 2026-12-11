#!/usr/bin/env bash
# Retakes the showcase screenshots in data/screenshots/ (README, metainfo)
# and the social preview, from a staged set of timers. Runs Vaemur on your
# display, each shot on its own D-Bus session and config, so your own
# timers are untouched. Needs a release build, python3 and rsvg-convert.
#
#   cargo build --release && scripts/screenshots.sh
set -euo pipefail
cd "$(dirname "$0")/.."
out=data/screenshots
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$out"

# shoot <name> <view> <tabs> <width> <height> <dark 0|1> <capture steps>
shoot() {
  local name=$1 view=$2 tabs=$3 w=$4 h=$5 dark=$6 steps=$7
  local dir="$work/$name"
  mkdir -p "$dir/cfg"
  if [ "$dark" = 1 ]; then
    cp /usr/share/color-schemes/BreezeDark.colors "$dir/cfg/kdeglobals"
    printf '\n[General]\nColorScheme=BreezeDark\n' >> "$dir/cfg/kdeglobals"
  fi
  python3 scripts/screenshot-scene.py "$dir/cfg" "$view" "$tabs" "$w" "$h"
  # Device pixel ratio 2 (on a 2.5x screen), and the pointer kept off
  # anything that reacts to hover.
  QT_SCALE_FACTOR=${SHOT_SCALE:-0.8} XDG_CONFIG_HOME="$dir/cfg" \
    VAEMUR_CAPTURE="$dir|$steps;shot shot;quit" timeout 60 dbus-run-session -- sh -c '
      "$0"; rc=$?
      for q in $(pgrep -u "$(id -u)"); do
        [ "$q" = "$$" ] && continue
        tr "\0" "\n" < /proc/$q/environ 2>/dev/null \
          | grep -qxF "DBUS_SESSION_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS" && kill "$q" 2>/dev/null
      done
      exit $rc' target/release/vaemur >"$dir/log.txt" 2>&1
  ffmpeg -hide_banner -loglevel error -y -i "$dir/shot.png" -compression_level 100 -pred mixed "$out/$name.png"
  echo "$out/$name.png"
}

shoot main regular top 856 680 0 "wait 1500;move 420 670;wait 300"
shoot main-dark regular top 856 680 1 "wait 1500;move 420 670;wait 300"
shoot focus-breath regular top 560 600 1 "wait 600;focus 2;wait 700;move 280 590;wait 300"
shoot compact compact left 600 660 0 "wait 1500;move 330 600;wait 300"
shoot routine-editor regular top 760 640 0 "wait 600;edit 2;wait 600;move 5 630;wait 200"
shoot progress-styles regular top 900 680 1 "wait 600;open settings;section 2;wait 800;wheel 600 450 -1060;wait 900;move 5 670;wait 200"
# Groups in the sidebar, with a few timers in colors of their own (and one
# with none).
shoot sidebar regular left 1040 680 1 "wait 1200;color 0 #ec4899;color 3 none;color 6 #0ea5e9;wait 500;move 640 670;wait 300"
# The digit styles caught mid-change: the gallery ticks a second after it
# opens, and its sixth tick turns 1:00 into 0:59.
shoot digit-styles regular top 900 470 0 "wait 600;set digits roll;open settings;section 4;wait ${DIGIT_WAIT:-5860};move 5 460"

# Social preview (1280x640): upload it in the repository's Settings.
# rsvg-convert only loads images next to the SVG, so they're copied there.
cp assets/icons/512x512/io.github.budsft.vaemur.png "$work/logo.png"
cp "$out/main-dark.png" "$work/shot.png"
sed -e "s|LOGO|logo.png|" -e "s|SHOT|shot.png|" scripts/social-preview.svg > "$work/social.svg"
rsvg-convert -w 1280 -h 640 "$work/social.svg" -o "$work/social.png"
ffmpeg -hide_banner -loglevel error -y -i "$work/social.png" -compression_level 100 "$out/social-preview.png"
echo "$out/social-preview.png"
