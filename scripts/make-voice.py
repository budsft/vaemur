#!/usr/bin/env python3
"""Speaks the words routines can say at a step, into
assets/sounds/<voice>-<word>.ogg, and makes the breaths to follow,
breath-in.ogg and breath-out.ogg.

The voices are Kokoro-82M's (an open text-to-speech model, Apache-2.0), run
locally. Each word is trimmed, given a little room with sox, levelled to the
same loudness as the chimes and encoded as Ogg Vorbis. The output is
committed, so building Vaemur needs none of this.

The breaths are real ones, from public domain recordings, with a tint of what
sets the voice's mouth apart from the whisper's, measured from them saying "ha". Noise shaped
into a breath was tried first and sounds like wind: a real one starts at once,
has a grain of its own, and is over within a second or so.

Needs: kokoro-onnx (pip), numpy, sox, ffmpeg, and in one folder the two model
files from
https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
and the recordings in RECORDINGS below.
Usage: scripts/make-voice.py <folder with those files> [name ...]
       (default: all; a name is like voice-inhale)
"""

import importlib.util
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
from kokoro_onnx import Kokoro

sys.dont_write_bytecode = True  # make-sounds.py is imported below
HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("make_sounds", HERE / "make-sounds.py")
sounds = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sounds)

# Vaemur's name for a voice: Kokoro's, and how fast it speaks.
VOICES = {"voice": ("af_heart", 0.8), "whisper": ("af_nicole", 0.9)}

# Keep in step with SPOKEN_WORDS in src/model.rs.
WORDS = {
    "inhale": "Inhale.",
    "exhale": "Exhale.",
    "hold": "Hold…",
    "breathein": "Breathe in.",
    "breatheout": "Breathe out.",
    "relax": "Relax.",
    "rest": "Rest…",
    "stretch": "Stretch.",
    "switch": "Switch sides.",
    "go": "Go!",
    "focus": "Focus.",
    "break": "Take a break.",
}


# Where the breaths come from: two women, both recordings CC0, by way of the
# FSD50K dataset.
FSD50K = "https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips/"
RECORDINGS = {
    "240365.wav": FSD50K + "dev/240365.wav",  # "9_veryheavybreath.wav" by mariiao2
    "242907.wav": FSD50K + "dev/242907.wav",  # "long sigh.wav" by Reitanna
}
# The sound the mouth is shaped for, the recording, from and to (seconds), how
# far to lift its quiet parts (1: not at all), and how much to soften its top
# (dB). They keep their own length: made longer, they sound like wind.
BREATHS = {
    "breath-in": ("hˈʌ", "240365.wav", 0.0, 0.93, 1.5, 2),
    "breath-out": ("hˈɑː", "242907.wav", 0.03, 1.38, 1.3, 5),
}
SR = sounds.SR


def resonances(kokoro, who, phonemes):
    """How a voice's mouth colors its air, as around_slope() gives it, over
    the unvoiced parts of many short "ha"s."""
    n, hop = 960, 240
    win = np.hanning(n)
    seen = []
    for speed in (0.6, 0.75, 0.9):
        y, sr = kokoro.create(" ".join([phonemes + "."] * 5), voice=who, speed=speed, lang="en-us", is_phonemes=True)
        y = np.asarray(y, dtype=float).ravel()
        x = np.array([y[a: a + n] for a in range(0, len(y) - n, hop)])
        level = (x ** 2).mean(1)
        x = (x - x.mean(1, keepdims=True)) * win
        # Voiced air repeats at the pitch of the voice; a breath doesn't.
        r = np.fft.irfft(np.abs(np.fft.rfft(x, 4096, axis=1)) ** 2, axis=1)
        voiced = r[:, sr // 400: sr // 75].max(1) / np.maximum(r[:, 0], 1e-12)
        power = np.abs(np.fft.rfft(x, axis=1)) ** 2
        air = (level > level.max() * 0.004) & (voiced < 0.38)
        seen.append(power[air] / power[air].sum(1, keepdims=True))
    return around_slope(np.concatenate(seen).mean(0), np.fft.rfftfreq(n, 1 / sr))[0]


GRID = np.linspace(np.log2(200), np.log2(11000), 400)


def around_slope(power, freqs):
    """A smoothed spectrum in dB over GRID: what is left around its slope, and
    that slope."""
    db = 10 * np.log10(np.interp(2 ** GRID, freqs, power) + 1e-14)
    blur = np.exp(-0.5 * ((GRID[:, None] - GRID[None, :]) / 0.16) ** 2)
    db = blur @ db / blur.sum(1)
    mid = (2 ** GRID > 400) & (2 ** GRID < 5000)
    slope = np.polyval(np.polyfit(GRID[mid], db[mid], 1), GRID)
    return db - slope, slope


def filtered(y, gain):
    """y with gain(Hz) applied, without wrapping around."""
    n = len(y) + 4096
    return np.fft.irfft(np.fft.rfft(y, n) * gain(np.maximum(np.fft.rfftfreq(n, 1 / SR), 1.0)), n)[: len(y)]


def breath(recording, start, end, lift, soften, tint):
    """One breath cut from a recording, at the length it has there, with a
    tint (dB over GRID)."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(recording), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    # Rumble makes a breath flutter.
    y = filtered(np.frombuffer(raw, np.float32).astype(float), lambda f: 1 / np.sqrt(1 + (220 / f) ** 6))
    y = y[int(start * SR): int(end * SR)].copy()
    # Lift the quiet start and end, so that all of it is heard.
    k = np.hanning(int(0.12 * SR))
    level = np.sqrt(np.maximum(np.convolve(y * y, k / k.sum(), "same"), 0))
    y *= np.maximum(level / level.max(), 10 ** (-45 / 20)) ** (1 / lift - 1)
    rise, fall = int(0.06 * SR), int(0.2 * SR)
    y[:rise] *= np.sin(np.linspace(0, np.pi / 2, rise)) ** 2
    y[-fall:] *= np.cos(np.linspace(0, np.pi / 2, fall)) ** 2
    y = filtered(y, lambda f: 10 ** ((np.interp(np.log2(f), GRID, tint) - soften / (1 + (4000 / f) ** 4)) / 20))
    return y / np.abs(y).max() * 0.7


def trim(y, sr):
    """Cuts the silence around the word, leaving its breathy ends."""
    n = int(0.01 * sr)
    level = np.sqrt(np.convolve(y * y, np.ones(n) / n, "same"))
    loud = np.flatnonzero(level > level.max() * 0.012)
    a = max(0, loud[0] - int(0.03 * sr))
    b = min(len(y), loud[-1] + int(0.08 * sr))
    y = y[a:b].copy()
    sounds.fade_in(y, 8)
    return sounds.fade_out(y, 50)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    models = pathlib.Path(sys.argv[1])
    kokoro = Kokoro(str(models / "kokoro-v1.0.onnx"), str(models / "voices-v1.0.bin"))
    names = sys.argv[2:] or [f"{v}-{w}" for v in VOICES for w in WORDS] + list(BREATHS)
    with tempfile.TemporaryDirectory() as d:
        tmp = pathlib.Path(d)
        for name in names:
            raw = tmp / f"{name}-raw.wav"
            if name in BREATHS:
                mouth, recording, *cut = BREATHS[name]
                # Only a tint: shaped all the way to the voice's "ha",
                # breathing in sounds like breathing out.
                mouths = {v: resonances(kokoro, who, mouth) for v, (who, _) in VOICES.items()}
                tint = np.clip(0.5 * (mouths["voice"] - np.mean(list(mouths.values()), axis=0)), -6, 6)
                sounds.write_wav(raw, breath(models / recording, *cut, tint))
                # Close by: much room around a breath blows it up into wind.
                sounds.finish(name, raw, tmp, pad=0.5, reverb=10, wet_db=-10, lufs=sounds.TARGET_LUFS - 4)
                continue
            voice, word = name.split("-")
            who, speed = VOICES[voice]
            y, sr = kokoro.create(WORDS[word], voice=who, speed=speed, lang="en-us")
            sounds.write_wav(raw, trim(np.asarray(y, dtype=float).ravel(), sr), sr)
            sounds.finish(name, raw, tmp, pad=0.5, reverb=22, wet_db=-6)


if __name__ == "__main__":
    main()
