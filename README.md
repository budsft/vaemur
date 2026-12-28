# Vaemur

[![CI](https://github.com/budsft/vaemur/actions/workflows/ci.yml/badge.svg)](https://github.com/budsft/vaemur/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/budsft/vaemur)](https://github.com/budsft/vaemur/releases/latest)

A light, elegant timer for KDE Plasma, written in Rust with Qt Quick and Kirigami.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="data/screenshots/main-dark.png">
  <img alt="Vaemur's main window: timers shown as an hourglass, a neon ring, a breathing orb, a potion, the moon, a sunset and a blueprint ring, on glass, night-sky, silk, bokeh, topography and blueprint cards" src="data/screenshots/main.png" width="760">
</picture>

- **Timer groups.** Keep timers in groups such as General, Cooking, Study or Work, each with its own icon and color. Add, rename, reorder and delete groups from the chips at the top.
- **Colors.** Groups start with no color. Pick one in the group's editor, and choose whether it shows on the **Ring**, the **Button** and the **Card look**. A timer takes its group's color, and what it shows on, unless you choose its own on the editor's **Look** page. **No color** (for a timer or a whole group) drops the color for a plain gray look that follows your light or dark theme.
- **Templates.** Every group has a timer template: name, duration, start animation, repeat, chime, and "start right away". The **+** button opens a new timer filled in from it; right-click or hold **+** to edit the template itself. `N` adds a template timer straight away. Right-click a group tab to edit the group (name, icon, color) or its template.
- **Set it by the dial.** Drag around the ring to set a timer: one turn is an hour, and further turns add more. Or type over the digits in its middle, scroll them, or step them with the arrow keys. One-tap presets sit underneath, seconds included; edit them in **Settings › Presets**, or keep the time shown with **+ Keep**. `Enter` starts the timer.
- **Start animations.** Ten of them: Ripple Bloom, Comet Sweep, Iris, Ember Burst, Liquid Rise, Aurora Sweep, Orbit Converge, Digit Cascade, Breath and Constellation. You can also pick **Random** (never the same one twice in a row) or **None**. Set one globally in Settings, per group in its template, or per timer.
- **End at a time.** Choose **Ends at** in the editor and the dial becomes a clock face: the timer counts down to a time of day, such as 5:30 PM, instead of for a set time. Started after that time has passed, it aims for tomorrow's; with **Repeat** on, it runs again every day. It stops rather than pauses, since the clock doesn't wait.
- **Routines.** Any timer can play a sequence of named steps for a number of rounds (or until stopped): breathing (Box, 4-7-8, calm), meditation bells, stretching, HIIT, Pomodoro with a long break, 20-20-20 eye breaks, or your own. Edit them or add more in **Settings › Presets**, or save an editor's steps with **Save as routine**. In the editor the ring shows an arc for each step; press it to edit them, and drag a step by its number to move it. A soft cue marks each step (see **Step sounds**) and the full chime rings at the end; the card shows the step and round ("Inhale · 2/4"), and **Next step** skips ahead. Between steps the ring refills during a short pause (1 s) before the next one counts; set it from none to 10 s in **Settings › Presets**, or for one routine in its editor. The **Breath** shape is an orb that grows as you breathe in and shrinks as you breathe out.
- **Step sounds.** Every step of a routine can have a sound of its own: the timer's chime, any other chime, silence, a breath to follow or a spoken word such as *Inhale*, *Hold*, *Exhale*, *Rest* or *Switch sides*, in a warm voice or a whisper. The breaths are recordings of real ones. Press the sound in a step's row to choose one, or **Set all** to match every step by its name. The breathing routines Vaemur comes with are spoken. Words and breaths are made ahead of time (`scripts/make-voice.py`, with the open Kokoro voice model and two public domain recordings), so nothing is generated or sent anywhere while Vaemur runs.
- **Arrange timers.** Drag a card (or a row in Compact view) by its body to reorder it; the others slide aside to show where it lands. Drop it on a group tab to move it into that group, still running. The timer menu also has **Move earlier**, **Move later** and **Move to group**.
- **Chimes.** Sixteen sounds in three styles. Bells: Classic, Soft bell, Crystal, Marimba, Singing bowl, Music box and Wind chimes. Futuristic: Pulse, Hologram, Starship and Quantum. Cyberpunk: Neon, Netrunner, Overdrive, Chrome and Glitch. Pick one (or **Random**) in Settings, per group template, or per timer; the picker plays each as you choose it. All are synthesized from code by `scripts/make-sounds.py` (needs `python-numpy`, `sox` and `ffmpeg`), so you can tweak and rebuild them.
- **Progress styles.** How the ring looks while a timer runs: Classic (still), or one of eight animated shaders: Electric, Plasma, Flame, Neon, Northern lights, Stardust, Heartbeat and Wave. Pick one (or **Random**) in Settings from a live gallery, per group template, or per timer. A ring's ends can be **Flat**, **Soft** (slightly rounded), **Round** or **Fade** (dissolving into the track), chosen separately for Classic (Flat by default) and the animated styles (Round by default) in **Settings › Progress style**. Rings come **Thin**, **Medium** (the default) or **Thick**; animated styles keep their effects nearly full size on a thinner ring. Animated styles draw about 30 frames a second, and only while one is running and visible (about 3% CPU for a large dial, against 0.2% for Classic).
- **Ring light.** Turn it to **Soft** or **Bright** and the Classic ring becomes a neon tube that lights up its card: a wash of color around the lit arc, a faint mirror image below it, and edges that catch the light, all dimming as the time runs down. It works with every other ring and shape too. It is off by default; set it in **Settings › Progress style**, per group template, or per timer.
- **Progress shapes.** Instead of a ring, show the time left as a picture: an **Hourglass** pouring sand, a **Moon** waning from full to new, a **Candle** burning down (out with a curl of smoke when done), a **Potion** flask running low, a **Sunset** sinking into a starry night, sixty **Segments** going dark, a shrinking **Disc** like a kitchen time-timer, or a **Breath** orb to breathe with. They sit beside the ring styles in every picker.
- **Card looks.** Fill a timer's card (or compact row) with a look: Plain, Glass, Silk, Tide (water that drains as time runs down), Night sky, Synthwave, Blueprint, Topography, Bokeh, Fire (flames that burn down with the time), Forest (misty pines and fireflies) or Meadow (grass in the wind, by day or by moonlight with your theme). Dark looks switch the card to light text, and looks frame the dial. Still looks cost nothing; the moving ones animate only while their timer runs. Set one globally in Settings, per group template, per timer, or **Random**.
- **Digit motion.** The time's digits don't just swap: they **Roll** past like an odometer, **Flip** like a split-flap board, **Dissolve** into each other, **Drop** in with a bounce, turn on a **Drum**, or **Decode** through flickering numbers. Only the digits that change move, for about half a second. Pick one in **Settings › Digits**, where every style counts down side by side, per group template, or per timer on its editor's **Look** page; or **Random**, or **None**.
- **Views and sizes.** Mini (a small pill showing the soonest timer, optionally kept above other windows), Compact (a narrow list), Regular (a card grid) and Focus (one big timer). Timers come in small, medium and large, and **Settings › General › Interface size** (80%–120%) makes all of Vaemur smaller or larger on top of the display's scale; it applies after **Restart to apply**. Vaemur's 100% is drawn a fifth larger than Qt's default; 80% is about the size of earlier versions.
- **Frameless window.** Rounded corners and no title bar. The close button is a patch of light: it warms up as you near the top-right corner and spills out of it when you are there. Choose amber, red, plum, ocean or jade in **Settings › General**, and whether an × shows in it (off by default). A drag pill appears along the top edge. Showing in the taskbar is optional.
- **Accurate and light.** Timers finish exactly on the wall clock, even across suspend, with a desktop notification and a chime that keeps ringing until you dismiss the timer (in the app, or with the notification's **Dismiss** button; its **+1 min** and **+5 min** buttons snooze it instead). The notification stays up until you use it, close it, or deal with the timer in the app. Closing the window hands running timers to a tiny background process with a tray icon. Opening Vaemur again brings the window back. Right-click the tray icon for the running timers and when they end, **Dismiss** for finished ones, and **Quit**.

## Screenshots

| | |
|:-:|:-:|
| <img alt="Focus view of a Box breathing routine: a glowing orb, 0:03, Inhale 2/6" src="data/screenshots/focus-breath.png" width="300"> | <img alt="Compact view with the group sidebar: eight timers as rows with their shapes and card looks" src="data/screenshots/compact.png" width="330"> |
| **Focus** on one timer, here a breathing routine with the Breath orb | **Compact** rows with the group sidebar |
| <img alt="The timer editor on a routine: the dial's ring in four equal arcs, one a step, around a total of 1:36 for four steps in six rounds, with Box breathing chosen underneath" src="data/screenshots/routine-editor.png" width="380"> | <img alt="Settings, Progress style: the shapes Hourglass, Moon, Candle, Potion, Sunset, Segments, Disc, Breath and Random" src="data/screenshots/progress-styles.png" width="380"> |
| **Routines**: named steps, each with its own sound, for any number of rounds | **Progress styles**: animated rings and shapes |
| <img alt="Regular view with the groups in a sidebar on the left (Today, Kitchen, Study, Wellbeing, Work) and eight timer cards, one pink, one blue and one in plain gray" src="data/screenshots/sidebar.png" width="380"> | <img alt="Settings, Digits: Roll, Flip, Dissolve, Drop, Drum and Decode, each caught mid-change from 1:00 to 0:59" src="data/screenshots/digit-styles.png" width="380"> |
| **Sidebar**: groups on the left (Settings › General), with timers in colors of their own | **Digits**: each style caught mid-change |

`scripts/screenshots.sh` retakes these from a staged set of timers.

## Compared with KClock

Run `scripts/bench.sh` to compare on your own machine. Both apps get three running timers, each against a throwaway config and on a private D-Bus session, so a Vaemur or KClock you have open is left alone.

Measured for 0.2.0 on Arch with Plasma 6.8 (Wayland), Qt 6.12 and KClock 26.08.3, over 30 s, with the default Classic ring and Plain cards:

| Three running timers | Memory (PSS) | CPU | Context switches |
|---|---|---|---|
| **Vaemur, window visible** | **123.9 MiB** | **0.20 %** | **31 /s** |
| KClock + kclockd, window visible | 193.6 MiB | 1.90 % | 395 /s |
| **Vaemur, window closed** | **5.6 MiB** | **0.00 %** | **0 /s** |
| KClock, window closed (kclockd) | 54.3 MiB | 0.03 % | 6 /s |

Animated progress styles, shapes and card looks are opt-in. While one is running and on screen it costs about 3 % CPU; with the window closed, they cost nothing. Digit motion (Roll by default) moves only for a moment each second, at the display's own refresh rate; with timers counting on screen it adds about 2 % CPU at 60 Hz, and **None** in Settings › Digits brings back the figures above.

How Vaemur stays light:

- **No QtWidgets.** It uses `QGuiApplication` and the Breeze Qt Quick style instead.
- **One tick per second.** A single clock drives the display, and only while the window is visible and something is counting. Each timer stores only its end time.
- **Redraws only when visible.** The progress ring is one small shader, and it redraws only when its arc moves by about two device pixels.
- **Exact wake-ups.** Timers finish through a single `timerfd` on `CLOCK_REALTIME`, which also fires right after resume or a clock change.
- **Window-less background mode.** A closed window with running timers re-execs into a background process with no QML engine (about 6 MiB). It keeps the tray icon, notifications and chime, and switches back into the full window when you activate it.
- **Out-of-process chime.** The chime plays through `pw-play` or `paplay`, so no audio stack is loaded.

## Keyboard

| Keys | Action |
|---|---|
| `N` / `Ctrl+N` | Add a timer from the template / open the new-timer editor |
| `Space`, `Enter`, `Delete` | Start or pause, edit, delete the selected timer |
| `Ctrl+Tab`, `Ctrl+1…9` | Next group, jump to a group |
| `Ctrl+M` | Cycle views |
| `Ctrl++` / `Ctrl+-` | Larger / smaller timers |
| `Ctrl+D` | Dismiss all finished timers |
| `Ctrl+,` | Settings |
| `Ctrl+W` / `Esc` | Hide the window / close a sheet or leave Focus |
| `Ctrl+Q` | Quit for real: no alerts until you open Vaemur again (running timers keep their end times) |

Command line: `vaemur [--view mini|compact|regular|focus] [--hidden]`. `--hidden` starts straight into background mode.

## Install

Download a package from the [latest release](https://github.com/budsft/vaemur/releases/latest):

- **Arch Linux:** `sudo pacman -U vaemur-<version>-1-x86_64.pkg.tar.zst`
- **Debian 13 (trixie) and newer:** `sudo apt install ./vaemur_<version>_amd64.deb` (or `_arm64.deb`)

Or build it yourself, as below.

## Building

Requirements: Rust 1.85+, Qt 6.8+ (base, declarative, shadertools, svg, wayland) and Kirigami 6.

```sh
cargo build --release
./target/release/vaemur
cargo test
```

State is saved to `~/.config/vaemur/state.json`.

`scripts/smoke.sh target/release/vaemur` runs the app headless and opens every style, look, Settings section, editor and view, failing on any QML error.

### Continuous integration and releases

- **CI** (`.github/workflows/ci.yml`), on every push to `main` and every pull request: rustfmt, clippy, tests, metadata validation and the smoke test on Arch (the latest Qt), plus the Debian package on trixie (Qt 6.8), which is built, linted with lintian, installed and smoke-tested. Crate downloads and build output are cached between runs.
- **Release** (`.github/workflows/release.yml`), on a pushed `vX.Y.Z` tag: checks that Cargo.toml, the PKGBUILD, debian/changelog, the metainfo and the man page all agree with the tag, builds and smoke-tests the Arch (x86_64) and Debian (amd64, arm64) packages, and publishes a GitHub release with them, a source tarball, `SHA256SUMS` and notes from debian/changelog. Pull requests that touch packaging run it as a dry run, without publishing.

To release: bump the version in those five places, merge, then `git tag vX.Y.Z && git push origin vX.Y.Z`.

### Packages

- **Arch:** run `scripts/make-dist.sh`, then `makepkg -si` in `packaging/arch`. The PKGBUILD builds from the release tarball when there is no local one.
- **Debian / Ubuntu:** run `scripts/build-deb.sh`. It vendors the crates (`scripts/vendor.sh`), builds in a clean `debian:trixie` container with `dpkg-buildpackage`, runs lintian, installs the package, and checks that it starts. The `.deb` lands in `dist/`. To build on a Debian host instead, run `scripts/vendor.sh && dpkg-buildpackage -us -uc -b`.

## Layout

```
src/model.rs        timers, groups, templates, settings, every state change (unit tested)
src/localtime.rs    the next time the clock shows a time of day
src/store.rs        atomic JSON load/save
src/app.rs          cxx-qt QObject: QML singleton + list model of the current group
src/background.rs   state access for the window-less background mode
src/native/         C++ shim: single instance, notifications, tray, timerfd, KWin, background mode
qml/                the UI; Anim*.qml are the start animations
shaders/            fragment shaders for the rings, shapes, card looks and close button (baked with qsb at build time)
scripts/            packaging, benchmark, smoke test, screenshots, sound and voice generation
data/               desktop entry, metainfo, man page, screenshots
.github/workflows/  CI and releases
assets/             logo, group icons, chimes and step sounds
```

## Contributing

Bug reports, ideas and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Please report security issues privately, as [SECURITY.md](SECURITY.md) describes.

## License

MIT. See `LICENSE` and `assets/NOTICE.md`.
