#!/usr/bin/env bash
# Builds the Debian package in a clean debian:trixie container and checks
# that it installs and starts there.
#
#   scripts/build-deb.sh [image]          (default: debian:trixie)
#
# The .deb lands in dist/. Needs docker; vendors crates first if needed.
set -euo pipefail
cd "$(dirname "$0")/.."
image=${1:-debian:trixie}
[[ -d vendor ]] || scripts/vendor.sh
mkdir -p dist

docker run --rm -v "$PWD:/src:ro" -v "$PWD/dist:/out" "$image" bash -euxc '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq --no-install-recommends devscripts equivs build-essential lintian dbus >/dev/null
  mkdir -p /build/vaemur
  tar -C /src --exclude=./target --exclude=./dist --exclude=./packaging/arch/src \
      --exclude=./packaging/arch/pkg --exclude="./packaging/arch/*.tar.*" -cf - . | tar -C /build/vaemur -xf -
  cd /build/vaemur
  mk-build-deps -i -r -t "apt-get -y -qq --no-install-recommends" debian/control >/dev/null
  dpkg-buildpackage -us -uc -b
  lintian --no-tag-display-limit ../vaemur_*.deb || true
  cp ../vaemur_*.deb /out/

  # Smoke test: install into the same container and run it headless.
  apt-get install -y -qq ../vaemur_*.deb >/dev/null
  vaemur --version
  QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 timeout 8 dbus-run-session -- vaemur 2>&1 | tee /tmp/run.log || true
  # Load everything that is only built when used: every progress style and
  # shape, every card look, each Settings section and the editors.
  steps="add;add;toggle 0"
  for s in electric plasma flame neon aurora stardust heartbeat wave hourglass moon candle potion sunset segments disc breath; do
    steps="$steps;prog 0 $s;prog 1 $s;wait 150"
  done
  for l in glass silk tide nightsky synthwave blueprint topo bokeh; do steps="$steps;card 0 $l;wait 150"; done
  for i in 0 1 2 3 4 5 6; do steps="$steps;open settings;section $i;wait 300;close"; done
  steps="$steps;routine 1 1;edit 1;tab 1;wait 300;tab 2;wait 300;close"
  steps="$steps;open timer;wait 300;close;open template;wait 300;tab 1;wait 300;close;view compact;wait 300;view focus;wait 300;quit"
  mkdir -p /tmp/cap
  QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 VAEMUR_CAPTURE="/tmp/cap|$steps" \
      timeout 60 dbus-run-session -- vaemur 2>&1 | tee -a /tmp/run.log || true
  if grep -E "qrc:.*(Error|error|is not a type|unavailable|not installed|Cannot assign|non-existent|ReferenceError|TypeError)" /tmp/run.log; then
    echo "QML errors at startup" >&2; exit 1
  fi
'
ls -l dist/
