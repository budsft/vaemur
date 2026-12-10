#!/usr/bin/env bash
# Packs the working tree (tracked and new files, minus .gitignore'd ones)
# into vaemur-<version>.tar.gz with a vaemur-<version>/ top directory.
#
#   scripts/make-dist.sh [output-dir]     (default: packaging/arch)
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -1)
out=${1:-packaging/arch}
name="vaemur-$version"

git ls-files --cached --others --exclude-standard -z \
  | tar --null -T - --transform "s,^,$name/," -czf "$out/$name.tar.gz"
echo "$out/$name.tar.gz"
