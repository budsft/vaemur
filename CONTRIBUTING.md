# Contributing to Vaemur

Thanks for helping. Bug reports, ideas and pull requests are all welcome.

## Reporting bugs and ideas

Use the [issue forms](https://github.com/budsft/vaemur/issues/new/choose).
For bugs, the version (`vaemur --version`), distribution, Plasma and Qt
versions, and whether you use Wayland or X11 help the most. Security issues
go through [private reporting](SECURITY.md) instead.

## Building

See [Building](README.md#building) in the README: Rust 1.85+, Qt 6.8+ and
Kirigami 6. `cargo build --release` and run `target/release/vaemur`.

To try a change without touching your own timers, point it at a scratch
config directory:

```sh
XDG_CONFIG_HOME=/tmp/vaemur-test target/release/vaemur
```

## Before opening a pull request

CI runs these; running them first saves a round trip:

```sh
cargo fmt --check
cargo clippy --release --all-targets -- -D warnings
cargo test --release
scripts/smoke.sh target/release/vaemur   # opens every view, style and editor headless
```

For packaging changes, `scripts/build-deb.sh` builds and tests the Debian
package in a container, and the release workflow does a dry run on the
pull request.

## Guidelines

- **Keep it light.** Vaemur's point is to cost almost nothing while it
  runs: no per-timer tickers, nothing animating off screen, no work while
  the window is closed. A new animated look should stop when its timer
  isn't running or isn't visible. `scripts/bench.sh` compares against
  KClock if you touch anything that runs per frame or per second.
- **Model changes get tests.** Timer state lives in `src/model.rs`, which
  is plain Rust; add a unit test for new behavior there.
- **Qt 6.8 compatibility.** Debian trixie ships Qt 6.8 and Kirigami 6.13;
  CI builds there, so newer QML APIs will fail it.
- **Small, focused pull requests**, with screenshots for anything visible.

By contributing you agree that your work is released under the
[MIT license](LICENSE), and to follow the [code of conduct](CODE_OF_CONDUCT.md).
