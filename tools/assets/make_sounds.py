"""Makes the game's stand-in sound effects from noise and tones, so nothing is
sampled and nothing needs a licence. Writes OGG files to audio/sfx/.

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
    """A tone falling from f0 to f1 Hz: the thump in a gun or a body blow."""
    k = t(sec)
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-k / tau)) / SR)


def add(into, x, at=0.0, gain=1.0):
    i = int(at * SR)
    n = min(len(x), len(into) - i)
    if n > 0:
        into[i:i + n] += gain * x[:n]


def gun(rng, sec, crack, boom_hz, boom, tail, dark, drive):
    """Crack of the bullet, thump of the charge, then echo rolling off the plain."""
    out = np.zeros(int(SR * sec))
    add(out, unit(band(noise(rng, 0.08), 900, 11000)) * decay(0.08, 0.006), 0, crack)
    add(out, unit(band(noise(rng, 0.3), 120, dark)) * decay(0.3, 0.035), 0.001, 0.9)
    add(out, drop(0.4, boom_hz * 3, boom_hz, 0.02) * decay(0.4, 0.07, 0.002), 0, boom)
    out = np.tanh(out * drive)
    roll = unit(band(noise(rng, sec), 60, dark * 0.35)) * decay(sec, sec / 5, 0.03)
    add(out, roll, 0.02, tail)
    for gap in rng.uniform(0.09, 0.32, 3):
        add(out, unit(band(noise(rng, 0.25), 150, dark * 0.4)) * decay(0.25, 0.05, 0.01), gap, tail * 0.5)
    return out


def rifle(rng):
    return gun(rng, 1.3, 1.0, 85 * rng.uniform(0.94, 1.06), 1.0, 0.22, 4200, 2.0)


def lmg(rng):
    return gun(rng, 0.55, 0.8, 100 * rng.uniform(0.95, 1.05), 0.9, 0.12, 3600, 2.2)


def spats(rng):
    return gun(rng, 1.9, 0.6, 48 * rng.uniform(0.95, 1.05), 1.6, 0.4, 2400, 2.8)


def black_powder(rng):
    return gun(rng, 1.7, 0.35, 62 * rng.uniform(0.9, 1.1), 1.2, 0.35, 1700, 1.6)


def crossbow(rng):
    out = np.zeros(int(SR * 0.4))
    add(out, unit(band(noise(rng, 0.2), 700, 6000)) * decay(0.2, 0.03, 0.002), 0, 0.5)
    add(out, drop(0.3, 320, 150, 0.02) * decay(0.3, 0.04), 0, 0.8)
    add(out, drop(0.1, 1900, 1500, 0.01) * decay(0.1, 0.01), 0.05, 0.25)
    return out


def hit_body(rng):
    out = np.zeros(int(SR * 0.35))
    add(out, drop(0.3, 230, 75, 0.02) * decay(0.3, 0.05, 0.002), 0, 1.0)
    add(out, unit(band(noise(rng, 0.2), 200, 1600)) * decay(0.2, 0.025), 0, 0.8)
    return out


def hit_ground(rng):
    out = np.zeros(int(SR * 0.6))
    add(out, unit(band(noise(rng, 0.1), 500, 5000)) * decay(0.1, 0.012), 0, 0.9)
    for at in rng.uniform(0.03, 0.4, 26):      # grit falling back
        add(out, unit(band(noise(rng, 0.03), 1500, 7000)) * decay(0.03, 0.004), at, rng.uniform(0.04, 0.2))
    return out


def blade(rng):
    out = np.zeros(int(SR * 0.7))
    k = t(0.16)
    add(out, unit(band(noise(rng, 0.16), 700, 3500)) * np.sin(np.pi * k / 0.16) ** 2, 0, 0.45)
    base = rng.uniform(1700, 2300)
    for ratio, g in [(1, 0.35), (1.51, 0.25), (2.33, 0.2), (3.17, 0.12)]:
        add(out, np.sin(2 * np.pi * base * ratio * t(0.5)) * decay(0.5, 0.09 / ratio), 0.14, g * 0.6)
    add(out, hit_body(rng), 0.14, 0.7)
    return out


def body_fall(rng):
    out = np.zeros(int(SR * 0.8))
    for at, g in [(0.0, 1.0), (0.13, 0.55)]:
        add(out, drop(0.3, 130, 50, 0.03) * decay(0.3, 0.06, 0.004), at, g)
        add(out, unit(band(noise(rng, 0.4), 150, 1400)) * decay(0.4, 0.06, 0.006), at, g * 0.5)
    return out


def step(rng):
    out = np.zeros(int(SR * 0.22))
    add(out, drop(0.1, 140, 70, 0.015) * decay(0.1, 0.02, 0.002), 0, 0.6)
    add(out, unit(band(noise(rng, 0.16), 400, 3800)) * decay(0.16, 0.03, 0.008), 0.01, 0.5)
    return out


def hoof(rng):
    out = np.zeros(int(SR * 0.25))
    add(out, drop(0.2, 210, 80, 0.012) * decay(0.2, 0.03, 0.001), 0, 1.0)
    add(out, unit(band(noise(rng, 0.12), 300, 2200)) * decay(0.12, 0.02), 0, 0.5)
    return out


def voice(rng, sec, base, bend, vowels):
    """One wordless shout: a buzzing pitch through moving throat resonances."""
    k = t(sec)
    n = len(k)
    wobble = np.interp(k, np.linspace(0, sec, 14), rng.uniform(-0.035, 0.035, 14))
    pitch = base * np.interp(k / sec, [0, 0.25, 0.7, 1], bend) * (1 + wobble)
    phase = np.cumsum(pitch) / SR
    buzz = 2 * (phase % 1) - 1 + 0.12 * rng.standard_normal(n)
    out = np.zeros(n)
    for i, vowel in enumerate(vowels):
        part = sum(g * unit(band(buzz, f * 0.86, f * 1.16)) for f, g in vowel)
        centre = i / max(1, len(vowels) - 1)
        out += part * np.clip(1 - np.abs(k / sec - centre) * max(1, len(vowels) - 1), 0, 1)
    return out * np.minimum(1, k / 0.06) * np.clip((sec - k) / (sec * 0.35), 0, 1)


AH = [(750, 1.0), (1150, 0.7), (2600, 0.3)]
OH = [(480, 1.0), (850, 0.6), (2400, 0.2)]
UH = [(600, 1.0), (1000, 0.5), (2500, 0.2)]


def crowd(rng, sec, count, bend, vowels, spread):
    out = np.zeros(int(SR * sec))
    for _ in range(count):
        length = sec - spread - rng.uniform(0, 0.3)
        v = voice(rng, length, rng.uniform(125, 235), bend, vowels)
        add(out, unit(v), rng.uniform(0, spread), rng.uniform(0.3, 1.0))
    echo = np.zeros_like(out)
    for gap in (0.045, 0.083, 0.14):
        add(echo, band(out, 200, 1800), gap, 0.35)
    return band(out + echo, 160, 4200)


def charge(rng):
    return crowd(rng, 2.6, 26, [0.85, 1.25, 1.2, 0.9], [OH, AH, AH], 0.55)


def rout(rng):
    return crowd(rng, 1.9, 14, [1.2, 1.05, 0.85, 0.7], [AH, OH], 0.6)


def cry(rng):
    return voice(rng, rng.uniform(0.32, 0.5), rng.uniform(150, 210), [1.25, 1.1, 0.85, 0.7], [AH, UH])


def clicks(rng, times, sec):
    out = np.zeros(int(SR * sec))
    for at, hz, g in times:
        add(out, unit(band(noise(rng, 0.05), hz * 0.5, hz * 2)) * decay(0.05, 0.007), at, g)
        add(out, np.sin(2 * np.pi * hz * t(0.08)) * decay(0.08, 0.012), at, g * 0.4)
    return out


def reload(rng):
    return clicks(rng, [(0.0, 1500, 0.7), (0.05, 2300, 0.4), (0.32, 1100, 0.9), (0.55, 1900, 0.6), (0.62, 2700, 0.9)], 0.8)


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


def wind(rng):
    """Twelve seconds that loop: whole-number cycles, and noise shaped in the frequency domain wraps round."""
    sec = 12
    k = t(sec)
    low, high = band(noise(rng, sec), 90, 420), band(noise(rng, sec), 500, 1300)
    swell = 0.6 + 0.25 * np.sin(2 * np.pi * k / sec) + 0.15 * np.sin(2 * np.pi * 3 * k / sec + 1)
    whistle = 0.5 + 0.5 * np.sin(2 * np.pi * 2 * k / sec + 2)
    return unit(low) * swell + 0.25 * unit(high) * swell * whistle


# name: (maker, how many versions, loudest point)
SOUNDS = {
    "rifle": (rifle, 4, 0.9), "lmg": (lmg, 4, 0.85), "spats": (spats, 3, 0.95),
    "black_powder": (black_powder, 4, 0.9), "crossbow": (crossbow, 2, 0.7),
    "hit_body": (hit_body, 4, 0.8), "hit_ground": (hit_ground, 4, 0.7), "blade": (blade, 4, 0.8),
    "body_fall": (body_fall, 3, 0.8), "cry": (cry, 5, 0.7), "step": (step, 5, 0.6), "hoof": (hoof, 5, 0.8),
    "charge": (charge, 2, 0.85), "rout": (rout, 2, 0.8), "reload": (reload, 1, 0.7),
    "ui_click": (ui_click, 1, 0.5), "ui_select": (ui_select, 1, 0.5), "ui_refuse": (ui_refuse, 1, 0.6),
    "order": (order, 1, 0.7), "enemy_turn": (enemy_turn, 1, 0.85), "your_turn": (your_turn, 1, 0.8),
    "victory": (victory, 1, 0.6), "defeat": (defeat, 1, 0.6), "wind": (wind, 1, 0.5),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for number, (name, (maker, count, peak)) in enumerate(SOUNDS.items()):
        for i in range(count):
            x = unit(maker(np.random.default_rng([number, i]))) * peak
            if name != "wind":
                fade = min(len(x), int(SR * 0.02))
                x[-fade:] *= np.linspace(1, 0, fade)
            path = OUT / (f"{name}_{i + 1}.ogg" if count > 1 else f"{name}.ogg")
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                            "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", "-bitexact", str(path)],
                           input=x.astype(np.float32).tobytes(), check=True)
    print(f"{len(list(OUT.glob('*.ogg')))} files in {OUT}")


if __name__ == "__main__":
    main()
