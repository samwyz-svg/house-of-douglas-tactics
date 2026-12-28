"""Makes the game's stand-in buttons, drums and horns from noise and tones, so nothing is sampled and nothing needs a
licence. Writes OGG files to audio/sfx/. The guns and the rest of the battle are recordings: see cut_gun_sounds.py and
cut_battle_sounds.py.

Usage: python3 tools/assets/make_sounds.py [output folder]
Needs numpy and ffmpeg. To use a recording instead, save it under the same name.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parents[2] / "audio/sfx")


def t(sec):
    return np.arange(int(SR * sec)) / SR


def noise(rng, sec):
    return rng.standard_normal(int(SR * sec))


def band(x, lo, hi):
    """Smooth band-pass between lo and hi Hz."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    gain = 1 / (1 + (f / hi) ** 6)
    if lo > 0:
        gain *= 1 - 1 / (1 + (f / lo) ** 6)
    return np.fft.irfft(np.fft.rfft(x) * gain, len(x))


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def decay(sec, tau, attack=0.0005):
    k = t(sec)
    return np.exp(-k / tau) * np.minimum(1, k / attack)


def drop(sec, f0, f1, tau):
    """A tone falling from f0 to f1 Hz: the thump in a body blow."""
    k = t(sec)
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-k / tau)) / SR)


def add(into, x, at=0.0, gain=1.0):
    i = int(at * SR)
    n = min(len(x), len(into) - i)
    if n > 0:
        into[i:i + n] += gain * x[:n]


def clicks(rng, times, sec):
    out = np.zeros(int(SR * sec))
    for at, hz, g in times:
        add(out, unit(band(noise(rng, 0.05), hz * 0.5, hz * 2)) * decay(0.05, 0.007), at, g)
        add(out, np.sin(2 * np.pi * hz * t(0.08)) * decay(0.08, 0.012), at, g * 0.4)
    return out


def ui_click(rng):
    return clicks(rng, [(0.0, 1300, 0.8)], 0.09)


def ui_select(rng):
    return clicks(rng, [(0.0, 900, 0.7), (0.05, 1500, 0.6)], 0.16)


def ui_refuse(rng):
    out = np.zeros(int(SR * 0.25))
    for at in (0.0, 0.09):
        add(out, drop(0.12, 210, 150, 0.03) * decay(0.12, 0.03, 0.003), at, 0.8)
    return out


def drum(hz=78):
    return drop(0.9, hz * 1.9, hz, 0.025) * decay(0.9, 0.17, 0.002)


def order(rng):
    out = np.zeros(int(SR * 0.7))
    for at, g in [(0.0, 0.5), (0.11, 0.5), (0.22, 1.0)]:
        add(out, unit(band(noise(rng, 0.2), 900, 6000)) * decay(0.2, 0.03), at, g * 0.5)
        add(out, drum(150)[: int(SR * 0.3)] * decay(0.3, 0.05), at, g * 0.6)
    return out


def enemy_turn(rng):
    out = np.zeros(int(SR * 1.6))
    for at, g in [(0.0, 1.0), (0.32, 0.6), (0.48, 0.9)]:
        add(out, drum(), at, g)
        add(out, unit(band(noise(rng, 0.1), 200, 1500)) * decay(0.1, 0.012), at, g * 0.25)
    return out


def your_turn(rng):
    out = np.zeros(int(SR * 1.0))
    for at, g in [(0.0, 0.7), (0.16, 1.0)]:
        add(out, drum(120), at, g)
    return out


def brass(rng, notes, sec):
    """A plain bugle-like tone, notes as (start, length, Hz)."""
    out = np.zeros(int(SR * sec))
    for at, length, hz in notes:
        k = t(length)
        tone = sum(np.sin(2 * np.pi * hz * h * k + 0.012 * h * np.sin(2 * np.pi * 5 * k)) * np.exp(-h * 0.45) for h in range(1, 9))
        add(out, tone * np.minimum(1, k / 0.03) * np.clip((length - k) / 0.12, 0, 1), at)
    return out


def victory(rng):
    return brass(rng, [(0, 0.2, 392), (0.22, 0.2, 392), (0.44, 0.3, 523.3), (0.78, 0.3, 659.3), (1.12, 1.2, 784)], 2.5)


def defeat(rng):
    return brass(rng, [(0, 0.7, 392), (0.75, 0.7, 329.6), (1.5, 1.6, 261.6)], 3.2)


# name: (maker, seed, loudest point)
SOUNDS = {
    "ui_click": (ui_click, 15, 0.5), "ui_select": (ui_select, 16, 0.5), "ui_refuse": (ui_refuse, 17, 0.6),
    "order": (order, 18, 0.7), "enemy_turn": (enemy_turn, 19, 0.85), "your_turn": (your_turn, 20, 0.8),
    "victory": (victory, 21, 0.6), "defeat": (defeat, 22, 0.6),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (maker, seed, peak) in SOUNDS.items():
        x = unit(maker(np.random.default_rng([seed, 0]))) * peak
        fade = min(len(x), int(SR * 0.02))
        x[-fade:] *= np.linspace(1, 0, fade)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", "-bitexact", str(OUT / f"{name}.ogg")],
                       input=x.astype(np.float32).tobytes(), check=True)
    print(f"{len(SOUNDS)} sounds in {OUT}")


if __name__ == "__main__":
    main()
