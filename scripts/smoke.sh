#!/usr/bin/env bash
# Runs Vaemur headless and loads everything that is only built when used:
# every progress style and shape, every card look, each Settings section,
# the editors and the views. Fails on QML errors or if it doesn't quit.
#
#   scripts/smoke.sh [binary]            (default: vaemur on PATH)
#
# Needs dbus-run-session. Uses a throwaway config directory.
set -uo pipefail
bin=${1:-vaemur}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

steps="wait 500;add;add;toggle 0"
for s in electric plasma flame neon aurora stardust heartbeat wave hourglass moon candle potion sunset segments disc breath; do
  steps="$steps;prog 0 $s;prog 1 $s;wait 150"
done
for l in soft bright inherit; do steps="$steps;light 0 $l;prog 0 classic;wait 150;prog 0 moon;wait 150;view focus;wait 300;view mini;wait 300;view regular"; done
for l in glass silk tide nightsky synthwave blueprint topo bokeh fire forest meadow; do steps="$steps;card 0 $l;wait 150"; done
for d in flip fade drop drum decode none random roll; do steps="$steps;set digits $d;wait 1100"; done
steps="$steps;digits 0 flip;digits 1 random;wait 1100;view compact;wait 1100;view mini;wait 1100;view regular;digits 0 inherit;digits 1 inherit"
for i in 0 1 2 3 4 5 6 7; do steps="$steps;open settings;section $i;wait 300;close"; done
steps="$steps;color 0 #ec4899;color 1 none;accent #f97316;parts 1 0 0;wait 150;parts 0 1 1;wait 150;open group;wait 300;close;view compact;wait 300;view regular;color 0 inherit"
steps="$steps;ownparts 0 1 0 0;wait 150;edit 0;tab 1;wait 300;close;view focus;wait 300;view mini;wait 300;view regular;ownparts 0"
steps="$steps;routine 1 1;edit 1;sounds 1;wait 300;tab 1;wait 300;tab 2;wait 300;close"
steps="$steps;stepsound 1 0 breath-in;stepsound 1 1 none;stepsound 1 2 whisper-exhale"
for g in red plum ocean jade amber; do steps="$steps;set close_glow $g;move 741 17;wait 200;move 300 300;wait 150;set close_mark true"; done
steps="$steps;view mini;move 265 15;wait 200;move 100 40;view regular"
steps="$steps;set step_pause_ms 2000;reset 1;toggle 1;wait 7000;view focus;wait 300;view mini;wait 300;view regular;reset 1"
steps="$steps;endsat 0 1050;reset 0;wait 150;toggle 0;wait 300;view mini;wait 300;view regular;edit 0;wait 300;close;reset 0;endsat 0 -1"
steps="$steps;open timer;wait 300;tab 1;wait 300;tab 3;wait 300;close;open template;wait 300;tab 1;wait 300;tab 3;wait 300;close"
steps="$steps;custom 2000;wait 2600;view compact;wait 300;view mini;wait 300;view focus;wait 300;quit"

mkdir -p "$work/cap" "$work/config"
# On its own D-Bus session; services that wakes (portals, secrets) are
# stopped afterwards so none are left behind.
XDG_CONFIG_HOME="$work/config" QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 \
  VAEMUR_CAPTURE="$work/cap|$steps" timeout 90 dbus-run-session -- sh -c '
    "$0"; rc=$?
    for q in $(pgrep -u "$(id -u)"); do
      [ "$q" = "$$" ] && continue
      tr "\0" "\n" < /proc/$q/environ 2>/dev/null \
        | grep -qxF "DBUS_SESSION_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS" && kill "$q" 2>/dev/null
    done
    exit $rc' "$bin" >"$work/run.log" 2>&1
rc=$?
cat "$work/run.log"

if grep -E "qrc:.*(Error|error|is not a type|unavailable|not installed|Cannot assign|non-existent|ReferenceError|TypeError)" "$work/run.log"; then
  echo "smoke: QML errors" >&2
  exit 1
fi
if [ "$rc" -ne 0 ]; then
  echo "smoke: vaemur exited with $rc (124 means it never quit)" >&2
  exit 1
fi
echo "smoke: ok"
