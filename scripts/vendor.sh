#!/usr/bin/env bash
# Vendors every crate into vendor/ and points cargo at it, so the package
# can build without network access (as Debian builders require).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .cargo
cargo vendor --locked vendor > .cargo/config.toml
echo "Vendored $(ls vendor | wc -l) crates; .cargo/config.toml now uses vendor/."
