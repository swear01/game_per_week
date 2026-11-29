#!/usr/bin/env python3
"""Render Ascend's sound effects (stdlib only), then encode them to OGG with oggenc.

    python3 ascend/game/sfx/synth.py

Soft bells, celesta and a hummed choir with a small Schroeder reverb, so they sit
beside "The Chamber of Celestial Peace" rather than sound like arcade blips.
"""
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

RATE = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
random.seed(7)


def hz(note):  # MIDI note -> Hz
    return 440.0 * 2 ** ((note - 69) / 12)


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def mix(into, sound, at=0.0, gain=1.0):
    start = int(at * RATE)
    if len(into) < start + len(sound):
        into.extend([0.0] * (start + len(sound) - len(into)))
    for i, s in enumerate(sound):
        into[start + i] += s * gain
    return into


def bell(freq, seconds, partials, attack=0.004):
    """Struck tone: each (ratio, amp, decay-seconds) partial rings out exponentially."""
    out = []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        env = min(1.0, t / attack)
        out.append(env * sum(a * math.exp(-t / d) * math.sin(2 * math.pi * freq * r * t) for r, a, d in partials))
    return out


def celesta(freq, seconds=0.5, decay=0.25):
    return bell(freq, seconds, [(1, 1.0, decay), (2, 0.18, decay * 0.4), (3.0, 0.06, decay * 0.2)])


def chime(freq, seconds=1.6, decay=0.7):  # glassy, slightly inharmonic
    return bell(freq, seconds, [(1, 1.0, decay), (2.76, 0.32, decay * 0.45), (5.40, 0.12, decay * 0.25), (8.93, 0.05, decay * 0.12)])


def choir(freqs, seconds, attack, release):
    """Hummed 'ooh': soft harmonics, detuned voices, gentle vibrato, slow swell."""
    voices = [(f * (1 + d), random.random() * 6.28) for f in freqs for d in (-0.003, 0.0, 0.0035)]
    out = []
    n = int(seconds * RATE)
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / attack) * min(1.0, (seconds - t) / release)
        env = env * env * (3 - 2 * env)  # smoothstep
        vib = 1 + 0.004 * math.sin(2 * math.pi * 5.2 * t)
        s = 0.0
        for f, ph in voices:
            w = 2 * math.pi * f * vib * t + ph
            s += math.sin(w) + 0.30 * math.sin(2 * w) + 0.12 * math.sin(3 * w) + 0.05 * math.sin(4 * w)
        out.append(env * s / len(voices))
    return out


def reverb(dry, wet=0.30, tail=1.2):
    """Schroeder: four parallel combs into two allpasses."""
    x = dry + [0.0] * int(tail * RATE)
    combs = [(1557, 0.80), (1617, 0.79), (1491, 0.81), (1422, 0.82)]
    y = [0.0] * len(x)
    for delay, fb in combs:
        buf = [0.0] * delay
        for i, s in enumerate(x):
            out = buf[i % delay]
            buf[i % delay] = s + out * fb
            y[i] += out / len(combs)
    for delay, g in [(225, 0.5), (556, 0.5)]:
        buf = [0.0] * delay
        for i, s in enumerate(y):
            b = buf[i % delay]
            out = -s * g + b
            buf[i % delay] = s + b * g
            y[i] = out
    return [d + wet * w for d, w in zip(x, y)]


def finish(samples, peak_db):
    """Normalize to peak_db, fade the last 30 ms, and write an OGG next to this script."""
    peak = max(abs(s) for s in samples) or 1.0
    scale = 10 ** (peak_db / 20) / peak
    fade = int(0.03 * RATE)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    return [s * scale for s in samples]


def write(name, samples, peak_db):
    samples = finish(samples, peak_db)
    with tempfile.TemporaryDirectory() as tmp:
        wav_path = os.path.join(tmp, name + ".wav")
        with wave.open(wav_path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
        subprocess.run(["oggenc", "-Q", "-q", "4", "-o", os.path.join(HERE, name + ".ogg"), wav_path], check=True)


# A major pentatonic, like the theme's open, bright colour.
A3, E4, A4, CS5, E5, FS5, A5, CS6, E6 = 57, 64, 69, 73, 76, 78, 81, 85, 88

# tap: one short, soft celesta tone (the game adds slight random pitch).
write("tap", reverb(celesta(hz(E5), 0.32, 0.09), wet=0.18, tail=0.25), -9)

# ready: the leap becomes affordable, a rising two-note chime.
ready = silence(0.0)
mix(ready, chime(hz(A5), 1.3, 0.55))
mix(ready, chime(hz(E6), 1.2, 0.55), at=0.11, gain=0.8)
write("ready", reverb(ready, wet=0.35), -6)

# leap: bell chord plus a choir swell.
leap = choir([hz(A3), hz(E4), hz(A4), hz(CS5)], 2.2, 0.35, 1.1)
for k, note in enumerate([A4, CS5, E5, A5]):
    mix(leap, chime(hz(note), 1.8, 0.8), at=0.05 * k, gain=0.35)
write("leap", reverb(leap, wet=0.4, tail=1.6), -4)

# ascend: the final leap, a longer swell under a rising bell arpeggio.
ascend = choir([hz(A3), hz(E4), hz(A4), hz(CS5), hz(E5)], 4.2, 0.9, 2.0)
for k, note in enumerate([A4, CS5, E5, A5, CS6, E6]):
    mix(ascend, chime(hz(note), 2.6, 1.1), at=0.16 * k, gain=0.30)
write("ascend", reverb(ascend, wet=0.45, tail=2.2), -3)

# menu: a tiny glass tick for opening, closing and toggles.
write("menu", reverb(chime(hz(FS5), 0.35, 0.10), wet=0.2, tail=0.3), -12)

# deny: Enter before the leap is affordable, a muted low tone, quickly damped.
deny = silence(0.0)
mix(deny, bell(hz(E4), 0.28, [(1, 1.0, 0.07), (2, 0.15, 0.03)]))
mix(deny, bell(hz(62), 0.30, [(1, 0.7, 0.07)]), at=0.07)
write("deny", reverb(deny, wet=0.15, tail=0.2), -14)
