#!/usr/bin/env python3
"""Synthesizes Vaemur's chimes into assets/sounds/<name>.ogg.

Every sound is built from scratch here (additive bells, FM, band-limited
saws and squares, a resonant filter, echo, bit-crushing), then given room
reverb with sox, levelled to the same loudness and encoded as Ogg Vorbis.
The output is committed, so building Vaemur needs none of this. The
spoken words and breaths come from scripts/make-voice.py.

Needs: python-numpy, sox, ffmpeg.
Usage: scripts/make-sounds.py [name ...]   (default: all)
"""

import pathlib
import re
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "sounds"
TARGET_LUFS = -20.0
PEAK_DB = -1.0

# ---------------------------------------------------------------------------
# Building blocks
# ---------------------------------------------------------------------------

NAMES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6,
         "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(n):
    """'A4' -> 440.0"""
    m = re.fullmatch(r"([A-G]#?)(-?\d)", n)
    return 440.0 * 2 ** ((NAMES[m[1]] + 12 * (int(m[2]) + 1) - 69) / 12)


def cents(f, c):
    return f * 2 ** (c / 1200)


def n_(dur):
    return int(round(dur * SR))


def tt(dur):
    return np.arange(n_(dur)) / SR


def buf(dur):
    return np.zeros(n_(dur))


def place(out, x, at, gain=1.0):
    i = n_(at)
    j = min(len(out), i + len(x))
    if j > i:
        out[i:j] += gain * x[: j - i]
    return out


def fade_in(x, ms=3.0):
    k = min(len(x), max(1, int(ms * SR / 1000)))
    x[:k] *= np.linspace(0.0, 1.0, k)
    return x


def fade_out(x, ms=8.0):
    k = min(len(x), max(1, int(ms * SR / 1000)))
    x[-k:] *= np.linspace(1.0, 0.0, k)
    return x


def partials(f, dur, spec):
    """Additive tone: spec is [(ratio, amp, decay seconds)]."""
    t = tt(dur)
    y = np.zeros_like(t)
    for r, a, d in spec:
        if f * r < SR / 2 - 500:
            y += a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / d)
    k = min(len(y), n_(0.35))
    y[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return fade_in(y)


def glide(f0, f1, dur, curve=1.0):
    """Exponential frequency glide, as a per-sample array."""
    x = np.linspace(0.0, 1.0, n_(dur)) ** curve
    return f0 * (f1 / f0) ** x


def phase_of(freq):
    return 2 * np.pi * np.cumsum(freq) / SR


def osc(freq, kind="sine", dur=None):
    """Band-limited oscillator. `freq` is a number (then `dur` is needed) or
    a per-sample array."""
    if np.isscalar(freq):
        freq = np.full(n_(dur), float(freq))
    ph = phase_of(freq)
    if kind == "sine":
        return np.sin(ph)
    top = SR / 2 - 500
    fmax = float(np.max(freq))
    y = np.zeros_like(ph)
    k = 1
    while k * fmax < top:
        if kind == "saw":
            y += np.sin(k * ph) / k
        elif kind == "square" and k % 2:
            y += np.sin(k * ph) / k
        elif kind == "triangle" and k % 2:
            y += (-1) ** ((k - 1) // 2) * np.sin(k * ph) / (k * k)
        k += 1
    scale = {"saw": 2 / np.pi, "square": 4 / np.pi, "triangle": 8 / np.pi ** 2}[kind]
    return y * scale


def supersaw(f, dur, spread=(-14, -7, 0, 7, 14)):
    y = sum(osc(cents(f, c), "saw", dur) for c in spread)
    return y / len(spread)


def svf(x, cutoff, q=0.707, mode="low"):
    """Zero-delay-feedback state-variable filter; cutoff may vary per sample."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    g = np.tan(np.pi * np.clip(cutoff, 20.0, SR * 0.45) / SR)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    a1, a2, a3, xs = a1.tolist(), a2.tolist(), a3.tolist(), x.tolist()
    ic1 = ic2 = 0.0
    out = [0.0] * len(xs)
    band = mode == "band"
    for i, v0 in enumerate(xs):
        v3 = v0 - ic2
        v1 = a1[i] * ic1 + a2[i] * v3
        v2 = ic2 + a2[i] * ic1 + a3[i] * v3
        ic1 = 2 * v1 - ic1
        ic2 = 2 * v2 - ic2
        out[i] = v1 * k if band else v2
    return np.array(out)


def echo(x, delay, feedback, mix=0.4, repeats=6):
    d = n_(delay)
    y = np.concatenate([x, np.zeros(d * repeats)])
    wet = np.zeros_like(y)
    for r in range(1, repeats + 1):
        wet[d * r: d * r + len(x)] += feedback ** (r - 1) * x
    return y + mix * wet


def crush(x, bits, hold=1):
    q = 2 ** (bits - 1)
    y = np.round(x * q) / q
    if hold > 1:
        y = np.repeat(y[::hold], hold)[: len(x)]
    return y


def drive(x, amount):
    return np.tanh(amount * x) / np.tanh(amount)


def decay(dur, tau, attack_ms=2.0):
    return fade_in(np.exp(-tt(dur) / tau), attack_ms)


# ---------------------------------------------------------------------------
# Bells
# ---------------------------------------------------------------------------

def softbell():
    spec = [(0.5, 0.35, 1.6), (1, 1, 1.2), (1.19, 0.4, 0.8), (1.5, 0.28, 0.6),
            (2, 0.45, 0.5), (2.51, 0.16, 0.3), (3.01, 0.12, 0.22), (4.17, 0.06, 0.15)]
    out = buf(2.3)
    place(out, partials(hz("E5"), 2.3, spec), 0.0)
    place(out, partials(hz("B4"), 1.8, spec), 0.5, 0.8)
    return out, 45


def crystal():
    spec = [(1, 1, 0.9), (2.32, 0.35, 0.4), (4.25, 0.16, 0.2), (6.63, 0.07, 0.1)]
    out = buf(2.0)
    for i, n in enumerate(["E6", "G#6", "B6", "E7"]):
        place(out, partials(hz(n), 1.6, spec), 0.1 * i, 0.9 - 0.08 * i)
    pad = np.sin(2 * np.pi * hz("E5") * tt(2.0)) * np.sin(np.pi * tt(2.0) / 2.0) ** 2
    out += 0.12 * pad
    return out, 75


def marimba():
    def mallet(f):
        t = tt(1.0)
        y = partials(f, 1.0, [(1, 1, 0.42), (3.93, 0.32, 0.08), (9.2, 0.1, 0.025)])
        click = np.random.default_rng(1).standard_normal(len(t)) * np.exp(-t / 0.004)
        return y + 0.12 * svf(click, 3000)
    out = buf(1.7)
    for i, n in enumerate(["C5", "E5", "G5", "C6"]):
        place(out, mallet(hz(n)), 0.13 * i, 1.1 if n == "C6" else 0.9)
    place(out, mallet(hz("G5")), 0.62, 0.45)
    place(out, mallet(hz("C6")), 0.62, 0.45)
    return out, 25


def bowl():
    dur = 2.9
    t = tt(dur)
    f = hz("G3")
    y = np.zeros_like(t)
    for r, a, d in [(1, 1, 2.3), (2.71, 0.55, 1.6), (5.15, 0.25, 0.9), (8.1, 0.1, 0.5)]:
        for det in (-0.0035, 0.0035):
            y += 0.5 * a * np.sin(2 * np.pi * f * r * (1 + det) * t) * np.exp(-t / d)
    y *= 1 + 0.15 * np.sin(2 * np.pi * 4.5 * t)
    tok = np.random.default_rng(2).standard_normal(len(t)) * np.exp(-t / 0.01)
    return fade_in(y, 8) + 0.08 * svf(tok, 900), 50


def musicbox():
    spec = [(1, 1, 0.7), (2, 0.18, 0.3), (5.4, 0.12, 0.08), (8.9, 0.05, 0.04)]
    out = buf(1.8)
    for at, n in [(0.0, "E6"), (0.15, "G6"), (0.3, "C7"), (0.45, "B6"), (0.62, "G6"), (0.62, "C6")]:
        place(out, partials(hz(n), 1.1, spec), at, 0.8)
    return out, 35


def windchime():
    spec = [(1, 1, 1.4), (2.76, 0.5, 0.7), (5.40, 0.25, 0.35), (8.93, 0.1, 0.18)]
    notes = ["C6", "D6", "E6", "G6", "A6", "C7"]
    rng = np.random.default_rng(7)
    out = buf(2.6)
    times = np.sort(np.concatenate([[0.0], rng.uniform(0.05, 1.3, 7)]))
    for i, at in enumerate(times):
        place(out, partials(hz(notes[rng.integers(len(notes))]), 1.4, spec), at,
              rng.uniform(0.55, 1.0) * (1 - 0.06 * i))
    return out, 60


# ---------------------------------------------------------------------------
# Futuristic
# ---------------------------------------------------------------------------

def pulse():
    def blip(f0, f1, dur):
        g = np.concatenate([glide(f0, f1, dur * 0.3), np.full(n_(dur) - n_(dur * 0.3), f1)])
        ph = phase_of(g)
        y = np.sin(ph) + 0.25 * np.sin(2 * ph)
        return fade_out(y * decay(dur, dur / 2.5), 6)
    out = buf(1.3)
    place(out, blip(hz("C6"), hz("G6"), 0.09), 0.0)
    place(out, blip(hz("C6"), hz("G6"), 0.09), 0.13)
    place(out, blip(hz("G6"), hz("C7"), 0.24), 0.26)
    thump = np.sin(phase_of(glide(160, 90, 0.18))) * decay(0.18, 0.05)
    place(out, thump, 0.0, 0.4)
    return echo(out, 0.18, 0.35, 0.3, 4), 20


def holo():
    dur = 2.3
    t = tt(dur)
    env = np.where(t < 0.25, (t / 0.25) ** 2, np.exp(-(t - 0.25) / 0.9))
    index = 1.5 * np.exp(-t / 0.6) + 0.3
    y = np.zeros_like(t)
    for n in ["A4", "C#5", "E5", "G#5", "B5"]:
        for c in (-6, 0, 6):
            f = cents(hz(n), c)
            y += np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * 2 * f * t))
    y = y / 15 * env
    sweep = np.sin(phase_of(glide(2000, 6000, dur))) * np.sin(np.pi * np.clip((t - 0.2) / 1.0, 0, 1)) ** 2
    return y + 0.08 * sweep, 80


def starship():
    segs = [(660, 1320, 0.10), (1320, 1320, 0.06), (0, 0, 0.04), (990, 1980, 0.10), (1980, 1980, 0.16)]
    freq, amp = [], []
    for f0, f1, d in segs:
        if f0 == 0:
            freq.append(np.full(n_(d), 1000.0))
            amp.append(np.zeros(n_(d)))
        else:
            freq.append(glide(f0, f1, d))
            amp.append(np.ones(n_(d)))
    freq, amp = np.concatenate(freq), np.concatenate(amp)
    amp = svf(amp, 150)  # soften the gates
    y = osc(freq, "triangle") * amp
    y = svf(y, glide(1500, 6000, len(y) / SR), 1.2)
    out = buf(1.4)
    place(out, fade_out(y), 0.0)
    nz = np.random.default_rng(5).standard_normal(n_(0.6))
    whoosh = svf(nz, glide(500, 3000, 0.6), 3.0, "band") * np.sin(np.pi * tt(0.6) / 0.6) ** 2
    place(out, whoosh, 0.0, 0.12)
    return echo(out, 0.12, 0.3, 0.25, 4), 30


def quantum():
    rng = np.random.default_rng(3)
    scale = [hz(n) for n in ["D6", "F6", "G6", "A6", "C7", "D7", "F7", "G7", "A7"]]
    out = buf(1.9)
    count = 40
    for k in range(count):
        at = 0.9 * (k / count) ** 1.6
        f = scale[rng.integers(len(scale))]
        ratio = [1.5, 2.0, 3.0][rng.integers(3)]
        t = tt(0.04)
        idx = 2.0 * np.exp(-t / 0.01)
        b = np.sin(2 * np.pi * f * t + idx * np.sin(2 * np.pi * f * ratio * t)) * decay(0.04, 0.012, 1)
        place(out, b, at, rng.uniform(0.3, 0.8) * (1 - k / 50))
    t = tt(1.9)
    bed = (np.sin(2 * np.pi * hz("D5") * t) + np.sin(2 * np.pi * hz("A5") * t)) * (1 - np.exp(-t / 0.15)) * np.exp(-t / 0.6)
    return out + 0.2 * bed, 60


# ---------------------------------------------------------------------------
# Cyberpunk
# ---------------------------------------------------------------------------

def neon():
    step, gate = 0.085, 0.075
    arp = ["A3", "C4", "E4", "A4", "C5", "E5", "A5", "E5"]
    total = 1.0
    y = buf(total)
    for i, n in enumerate(arp):
        note = supersaw(hz(n), gate) * fade_out(decay(gate, 0.06, 2), 10)
        place(y, note, i * step, 1.15 if i == len(arp) - 2 else 1.0)
    y = svf(y, glide(500, 6000, total, 0.8), 2.5)
    sub = drive(np.sin(2 * np.pi * hz("A1") * tt(0.6)), 1.5) * decay(0.6, 0.2, 4)
    place(y, sub, 0.0, 0.6)
    return echo(y, 0.255, 0.38, 0.35, 5), 30


def netrunner():
    rng = np.random.default_rng(11)
    out = buf(1.5)
    for k in range(14):
        f = 880 * 2 ** (rng.integers(0, 25) / 12)
        b = osc(f, "square", 0.018) * decay(0.018, 0.012, 1)
        place(out, crush(b, 5, 4), 0.025 * k, 0.45)

    def stuttered(f):
        note = osc(f, "square", 0.12) * fade_out(decay(0.12, 0.08, 2), 10)
        grain = note[: n_(0.03)] * np.hanning(n_(0.03))
        return np.concatenate([grain, grain, grain, note])
    place(out, stuttered(hz("E5")), 0.42, 0.6)
    place(out, stuttered(hz("B5")), 0.64, 0.6)
    drop = osc(glide(hz("B5"), hz("B3"), 0.3), "square") * decay(0.3, 0.12, 2)
    place(out, crush(drop, 4, 8), 0.92, 0.55)
    return svf(out, 7000), 15


def overdrive():
    def stab(f):
        t = tt(0.45)
        y = osc(f, "saw", 0.45) + osc(cents(2 * f, 8), "saw", 0.45) * 0.6 + np.sin(np.pi * f * t) * 0.8
        y = drive(y * 0.6, 3.0)
        y = svf(y, 4000 * np.exp(-t / 0.12) + 250, 1.5)
        return y * decay(0.45, 0.25, 2)
    out = buf(1.5)
    place(out, stab(hz("E2")), 0.0)
    place(out, stab(hz("E2")), 0.18)
    place(out, stab(hz("G2")), 0.36)
    t = tt(0.6)
    f = glide(700, 900, 0.6) + 150 * np.sin(2 * np.pi * 6 * t)
    siren = svf(drive(np.sin(phase_of(f)), 3.0), 3000) * np.sin(np.pi * t / 0.6) ** 0.5
    place(out, siren, 0.55, 0.45)
    return out, 20


def chrome():
    def fmbell(f, dur=1.4):
        t = tt(dur)
        idx = 5 * np.exp(-t / 0.25) + 0.6
        y = 0.0
        for c in (-4, 4):
            fc = cents(f, c)
            y = y + np.sin(2 * np.pi * fc * t + idx * np.sin(2 * np.pi * 3.5 * fc * t))
        body = np.sin(2 * np.pi * f * t + 0.8 * np.sin(2 * np.pi * f * t))
        return fade_in((0.5 * y + 0.4 * body) * np.exp(-t / 0.9))
    out = buf(1.9)
    for i, n in enumerate(["E5", "B5", "E6"]):
        place(out, fmbell(hz(n)), 0.16 * i, 0.8)
    return out, 40


def glitch():
    dur = 1.0
    chord = sum(supersaw(hz(n), dur, (-8, 0, 8)) for n in ["E4", "G4", "B4", "D5", "F#5"]) / 5
    chord = svf(chord, 2500, 0.9) * fade_in(np.exp(-tt(dur) / 0.8), 5)

    def sl(a, b):
        return chord[n_(a): n_(b)].copy()
    head = sl(0, 0.06) * np.hanning(n_(0.06)) ** 0.3
    parts = [head, head, head, head, sl(0.06, 0.3), sl(0.3, 0.42)[::-1], crush(sl(0.42, 0.6), 4, 6)]
    tail = sl(0.6, 1.0)
    rate = np.linspace(1.0, 0.0, n_(0.5)) ** 1.3
    pos = np.cumsum(rate)
    pos = pos[pos < len(tail) - 1]
    parts.append(np.interp(pos, np.arange(len(tail)), tail))
    return fade_out(np.concatenate(parts), 20), 25


# ---------------------------------------------------------------------------
# Stillness, for holding a breath (the breaths are scripts/make-voice.py's)
# ---------------------------------------------------------------------------

def breath_hold():
    """Stillness: one soft, level tone that hangs in the air."""
    dur = 1.7
    t = tt(dur)
    env = (1 - np.exp(-t / 0.05)) * np.exp(-t / 0.6)
    y = sum(a * np.sin(2 * np.pi * hz(n) * (1 + d) * t)
            for n, a in [("E4", 1.0), ("B4", 0.55), ("E5", 0.2)] for d in (-0.0012, 0.0012))
    return y * env, 60


SOUNDS = {
    "softbell": softbell, "crystal": crystal, "marimba": marimba, "bowl": bowl,
    "musicbox": musicbox, "windchime": windchime,
    "pulse": pulse, "holo": holo, "starship": starship, "quantum": quantum,
    "neon": neon, "netrunner": netrunner, "overdrive": overdrive, "chrome": chrome, "glitch": glitch,
    "breath-hold": breath_hold,
}

# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------


def write_wav(path, y, rate=SR):
    y = y / max(1e-9, np.max(np.abs(y))) * 0.5
    data = (y * 32767).astype("<i2").tobytes()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(data)


def loudness(path):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=peak=true",
                        "-f", "null", "-"], capture_output=True, text=True)
    summary = r.stderr[r.stderr.rfind("Summary:"):]
    i = float(re.search(r"I:\s+(-?[\d.]+) LUFS", summary)[1])
    p = float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", summary)[1])
    return i, p


def render(name, fn, tmp):
    y, reverb = fn()
    # Let long-ringing tones die away instead of being cut at the end.
    k = min(len(y), n_(0.6))
    y[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    dry = tmp / f"{name}-dry.wav"
    write_wav(dry, y)
    finish(name, dry, tmp, reverb=reverb)


def finish(name, dry, tmp, pad=0.8, reverb=40, wet_db=0, lufs=TARGET_LUFS):
    """Reverb, loudness and Ogg Vorbis for a dry WAV (also make-voice.py's)."""
    wet = tmp / f"{name}-wet.wav"
    subprocess.run(["sox", str(dry), "-r", str(SR), str(wet), "pad", "0", str(pad),
                    "reverb", str(reverb), "50", "80", "0", "8", str(wet_db),
                    "channels", "1", "fade", "t", "0", "-0", "0.4"], check=True)
    i, p = loudness(wet)
    gain = min(lufs - i, PEAK_DB - p)
    out = OUT / f"{name}.ogg"
    subprocess.run(["sox", str(wet), "-C", "5", str(out), "gain", f"{gain:.2f}"], check=True)
    i2, p2 = loudness(out)
    secs = float(subprocess.run(["sox", "--i", "-D", str(out)], capture_output=True, text=True).stdout)
    print(f"{name:18} {secs:4.2f}s  {i2:6.1f} LUFS  peak {p2:5.1f} dBFS  {out.stat().st_size // 1024:3d} KiB")


def main():
    names = sys.argv[1:] or list(SOUNDS)
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        for name in names:
            render(name, SOUNDS[name], pathlib.Path(d))


if __name__ == "__main__":
    main()
