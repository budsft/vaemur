# Artwork and sound

The Vaemur logo is based on the user's supplied sketch. The logo and Pomodoro/Breathe symbols were produced with the built-in imagegen tool on 2026-10-07. Original PNGs are in `assets/source`; distribution sizes are mechanical resizes. They are distributed with Vaemur under its MIT license.

Prompts:
- Vaemur: purple/lavender alarm clock, two upper bells and lower feet, strong V-shaped negative space, transparent background, bold geometry; preserve the structure of the supplied sketch.
- Tomado: white monochrome tomato kitchen-timer silhouette with leaves and negative-space clock hands, transparent background, KDE Breeze-like simplicity.
- Breathe: three rounded white wind curves, transparent background, no shading, text, or frame.

The group symbols in `assets/group-icons/` (general, cooking, baking, coffee, study, reading, work, code, fitness, breathe, meditation, sleep, laundry, plants, medicine, gaming) are original monochrome 24 px SVGs drawn for Vaemur on 2026-12-10 and distributed under its MIT license. Vaemur recolors them with each group's accent. The Pomodoro group icon uses `assets/icons/tomado.png`.

Action icons (play, pause, settings, ...) are resolved at runtime from the user's installed Breeze icon theme; those assets are not copied into this repository. Breeze retains its own licenses.

`chime.wav` ("Classic") is an original synthesized two-tone decaying bell (880/1320 Hz). The chimes in `assets/sounds/` (bells, futuristic and cyberpunk styles) are original sounds synthesized from scratch by `scripts/make-sounds.py` (additive and FM synthesis, filters, echo and sox reverb), with no samples or recordings; so is `breath-hold.ogg`. The spoken words (`voice-*.ogg`, `whisper-*.ogg`) were generated on 2026-12-26 by `scripts/make-voice.py` with the Kokoro-82M text-to-speech model (voices `af_heart` and `af_nicole`; model by hexgrad, Apache-2.0). The words are synthetic, and neither the model nor its code is part of Vaemur. The breaths (`breath-in.ogg`, `breath-out.ogg`) are cut from two CC0 recordings of women, by way of the FSD50K dataset, and lightly tinted by the same script to suit the voice: "9_veryheavybreath.wav" by mariiao2 (https://freesound.org/s/240365) for breathing in and "long sigh.wav" by Reitanna (https://freesound.org/s/242907) for breathing out. All are distributed under MIT. They are played with the system's `pw-play` (or `paplay`), so Vaemur loads no audio libraries itself. Qt and CXX-Qt retain their respective licenses; Qt is dynamically linked.
