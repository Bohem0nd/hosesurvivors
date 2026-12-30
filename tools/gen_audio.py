#!/usr/bin/env python3
"""Synthesises sound effects and a music loop for Hose Survivors.

All audio is generated from scratch (no samples), so it is licence-free.
Re-run with:  python3 tools/gen_audio.py
"""
import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")


def write(rel, samples, volume=0.8):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(32767 * volume * s / peak)) for s in samples))
    print("wrote", rel, "%.2fs" % (len(samples) / RATE))


def square(ph):
    return 1.0 if (ph % 1.0) < 0.5 else -1.0


def tri(ph):
    return 4.0 * abs((ph % 1.0) - 0.5) - 1.0


def tone(dur, f0, f1=None, wave_fn=square, attack=0.005, decay_pow=1.5, vib=0.0):
    n = int(dur * RATE)
    out, ph = [], 0.0
    f1 = f0 if f1 is None else f1
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t + vib * math.sin(i / RATE * 40)
        ph += f / RATE
        env = min(1.0, i / (attack * RATE + 1)) * (1.0 - t) ** decay_pow
        out.append(wave_fn(ph) * env)
    return out


def noise(rnd, dur, lp0=0.5, lp1=0.1, decay_pow=1.5, attack=0.004):
    n = int(dur * RATE)
    out, y = [], 0.0
    for i in range(n):
        t = i / n
        k = lp0 + (lp1 - lp0) * t
        y += k * (rnd.uniform(-1, 1) - y)
        env = min(1.0, i / (attack * RATE + 1)) * (1.0 - t) ** decay_pow
        out.append(y * env)
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    return [sum(p[i] for p in parts if i < len(p)) for i in range(n)]


def layer(samples, gain=1.0, delay=0.0):
    return [0.0] * round(delay * RATE) + [s * gain for s in samples]


def pluck(dur, hz, end=None, attack=0.006, decay=2.4):
    """Rounded mallet strike. A little octave and wood resonance die away first."""
    n = round(dur * RATE)
    out = []
    end = hz if end is None else end
    for i in range(n):
        t = i / RATE
        x = i / (n - 1)
        # Integrate the pitch bend, which settles quickly onto the final pitch.
        phase = math.tau * t * (end + (hz - end) * (1 - x + x * x / 3))
        env = math.sin(min(1, t / attack) * math.pi / 2) ** 2 * (1 - x) ** decay
        overtones = 0.22 * math.sin(2 * phase) + 0.09 * math.sin(3.02 * phase)
        out.append(env * (math.sin(phase) + (1 - x) ** 4 * overtones))
    return out


def chime(notes, spacing, ring):
    """Allow the notes to overlap and the last one to ring out."""
    parts = []
    for i, hz in enumerate(notes):
        duration = ring if i == len(notes) - 1 else min(ring, spacing * 3)
        note = pluck(duration, hz, attack=0.009, decay=1.9)
        parts.append(layer(note, delay=i * spacing))
    return mix(*parts)


def wash(rng, dur, low, high, attack=0.012, decay=1.5):
    """Band-limited water or air. Roll off both low rumble and the brittle top."""
    a = 1 - math.exp(-math.tau * high / RATE)
    b = 1 - math.exp(-math.tau * low / RATE)
    first = second = bass = 0.0
    out = []
    n = round(dur * RATE)
    for i in range(n):
        first += a * (rng.uniform(-1, 1) - first)
        second += a * (first - second)
        bass += b * (second - bass)
        env = min(1, i / (RATE * attack)) * (1 - i / (n - 1)) ** decay
        out.append((second - bass) * env)
    return layer(out, 1 / max(map(abs, out)))


def gen_sfx():
    rng = random.Random(42)

    def effect(name, peak, *layers):
        write("sfx/" + name + ".wav", mix(*layers), peak)

    # A soft rush with scattered little bubbles instead of a continuous hiss.
    drops = [(rng.uniform(0.02, 0.34), rng.uniform(300, 660)) for _ in range(18)]
    bubbles = [layer(pluck(0.055, hz, hz * 1.55), rng.uniform(0.04, 0.14), at)
               for at, hz in drops]
    effect("hose_spray", 0.24, wash(rng, 0.44, 320, 1350, 0.045, 0.85),
           layer(wash(rng, 0.28, 160, 450), 0.45), *bubbles)
    effect("water_hit", 0.22, wash(rng, 0.073, 470, 1750, 0.004),
           layer(pluck(0.065, 330, 535, 0.003), 0.65))
    effect("enemy_death", 0.22, pluck(0.13, 265, 93),
           layer(wash(rng, 0.14, 280, 1100), 0.72),
           layer(pluck(0.08, 173, 110), 0.35, 0.036))

    # Pickups and menus stay light, short and distinct even in a crowd.
    effect("xp_pickup", 0.17, pluck(0.085, 490, 735))
    effect("coin_pickup", 0.16, chime([659, 988], 0.048, 0.16))
    effect("ui_move", 0.14, pluck(0.052, 355, 310, 0.004))
    effect("ui_select", 0.17, chime([392, 523], 0.045, 0.125))
    effect("heal", 0.22, pluck(0.075, 690, 425),
           layer(wash(rng, 0.38, 850, 2200, 0.023), 0.38, 0.03),
           layer(chime([440, 659], 0.085, 0.32), 0.65, 0.07))
    effect("crate_open", 0.22, pluck(0.11, 195, 130),
           layer(chime([392, 494, 659, 784], 0.066, 0.35), 0.7, 0.04))
    effect("level_up", 0.24, chime([330, 392, 523, 659], 0.084, 0.42),
           layer(pluck(0.46, 262), 0.45, 0.252))
    effect("evolution", 0.25, chime([220, 330, 440, 523, 659, 880], 0.10, 0.72),
           layer(wash(rng, 0.72, 300, 1350, 0.4, 0.8), 0.3),
           layer(pluck(0.76, 330, attack=0.025), 0.6, 0.5))

    # Low, rounded impacts leave room for the rising attack warning.
    effect("player_hurt", 0.31, pluck(0.23, 253, 98, 0.005),
           layer(wash(rng, 0.17, 160, 850), 0.52),
           layer(pluck(0.14, 170, 103), 0.55, 0.062))
    effect("elite_intro", 0.26, chime([247, 220, 165], 0.16, 0.49))
    effect("boss_intro", 0.32, pluck(1.55, 130, 73, 0.21, 1.1),
           layer(pluck(1.38, 196, 110, 0.23, 1.2), 0.6, 0.08),
           layer(wash(rng, 1.56, 90, 490, 0.34, 0.95), 0.8))
    effect("telegraph", 0.24, pluck(0.18, 392, 494, 0.015, 1.45),
           layer(pluck(0.25, 494, 740, 0.015, 1.45), 0.95, 0.125))
    effect("boss_attack", 0.32, pluck(0.4, 148, 58, 0.007),
           layer(wash(rng, 0.43, 125, 720), 0.87),
           layer(pluck(0.2, 225, 87), 0.44))

    effect("victory", 0.25, chime([262, 392, 523], 0.14, 0.48),
           layer(chime([494, 587, 659, 784], 0.155, 0.84), 0.95, 0.56),
           layer(pluck(0.84, 262, attack=0.023), 0.6, 1.025))
    effect("defeat", 0.23, chime([392, 330, 294, 220], 0.26, 0.89),
           layer(pluck(0.87, 165, attack=0.038), 0.45, 0.78))


def gen_music():
    """~22 s driving minor-key chiptune loop: bass + arp + noise drums."""
    # Preserve the original drum samples. The old generator drew this many
    # random values for SFX before rendering the music with the same RNG.
    rnd = random.Random(1)
    for _ in range(91727):
        rnd.random()
    bpm = 150
    step = 60.0 / bpm / 4  # 16th note
    n_step = int(step * RATE)
    roots = [45, 45, 41, 43, 45, 45, 48, 43]  # A minor-ish progression, midi notes (one per bar)
    arps = [(0, 3, 7, 12), (0, 3, 7, 12), (0, 4, 7, 12), (0, 4, 7, 11), (0, 3, 7, 12), (0, 3, 7, 15), (0, 4, 7, 12), (0, 4, 7, 14)]
    lead = [69, 0, 72, 0, 76, 0, 72, 74, 0, 72, 0, 69, 0, 67, 69, 0]
    total = n_step * 16 * len(roots)
    out = [0.0] * total

    def hz(m):
        return 440.0 * 2 ** ((m - 69) / 12.0)

    def add(start, s, k):
        for i, v in enumerate(s):
            if start + i < total:
                out[start + i] += v * k

    for bar, root in enumerate(roots):
        for s in range(16):
            at = (bar * 16 + s) * n_step
            # bass: driving 8ths with octave jumps
            if s % 2 == 0:
                add(at, tone(step * 1.8, hz(root - 12 + (12 if s % 8 == 6 else 0)), wave_fn=tri, decay_pow=0.7), 0.9)
            # arp
            add(at, tone(step * 0.9, hz(root + 12 + arps[bar][s % 4]), wave_fn=square, decay_pow=1.2), 0.22)
            # lead in second half of loop
            if bar >= 4 and lead[s]:
                add(at, tone(step * 1.6, hz(lead[s] + (root - 45)), wave_fn=square, decay_pow=0.8, vib=4), 0.3)
            # drums
            if s % 8 == 0 or (s % 16 == 10):
                add(at, tone(0.09, 150, 40, tri, decay_pow=1.0), 1.0)
            if s % 8 == 4:
                add(at, noise(rnd, 0.1, 0.7, 0.3, 1.5), 0.6)
            if s % 2 == 1:
                add(at, noise(rnd, 0.025, 0.9, 0.9, 1.0), 0.18)
    write("music/wasteland_loop.wav", out, 0.6)


if __name__ == "__main__":
    gen_sfx()
    gen_music()
