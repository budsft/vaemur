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
  if grep -E "qrc:.*(Error|error|is not a type|unavailable|not installed)" /tmp/run.log; then
    echo "QML errors at startup" >&2; exit 1
  fi
'
ls -l dist/
