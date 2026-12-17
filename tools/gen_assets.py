#!/usr/bin/env python3
"""Deterministic asset generator for The Hidden Ones: Dead Mound.

Creates the 1024px app icon and a small set of procedural SFX wavs.
Everything is generated from code so no binary art pipeline is needed.
"""
import math
import os
import struct
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
AUDIO = os.path.join(ASSETS, "audio")
os.makedirs(AUDIO, exist_ok=True)
os.makedirs(ASSETS, exist_ok=True)


def add_glow(arr, cx, cy, radius, color, strength):
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    a = np.clip(1.0 - d / float(radius), 0.0, 1.0) ** 2 * strength
    for i in range(3):
        arr[:, :, i] = arr[:, :, i] + (color[i] - arr[:, :, i]) * a
    return arr


def make_icon():
    S = 1024
    yy, xx = np.mgrid[0:S, 0:S]
    # deep dusk gradient, slightly warmer toward the bottom
    t = np.clip(yy / float(S), 0.0, 1.0)
    base = np.zeros((S, S, 3), dtype=np.float32)
    base[:, :, 0] = 10 + 26 * t
    base[:, :, 1] = 8 + 10 * t
    base[:, :, 2] = 15 + 14 * t
    arr = base
    arr = add_glow(arr, 512, 590, 520, (150, 54, 26), 0.90)
    arr = add_glow(arr, 512, 470, 320, (255, 128, 52), 0.72)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # stars
    rng = np.random.default_rng(7)
    for _ in range(90):
        x = int(rng.integers(30, S - 30))
        y = int(rng.integers(30, 430))
        r = int(rng.integers(1, 4))
        a = int(rng.integers(70, 190))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(242, 230, 207, a))

    # the mound: layered silhouette
    mound = [
        (40, 1024), (90, 760), (190, 610), (330, 510), (430, 470),
        (512, 450), (600, 468), (700, 512), (840, 620), (936, 770), (990, 1024),
    ]
    d.polygon(mound, fill=(27, 19, 32, 255))
    d.polygon([
        (120, 1024), (170, 810), (280, 668), (430, 560), (512, 540),
        (600, 558), (742, 660), (850, 806), (904, 1024),
    ], fill=(19, 13, 24, 255))
    # ridge ember rim
    d.line(mound[2:9], fill=(255, 132, 58, 90), width=8)

    # stone arch / tomb doorway with the Watcher's eye
    ax, ay = 512, 560
    d.rounded_rectangle([ax - 190, ay - 60, ax + 190, 1024], radius=0, fill=(34, 24, 38, 255))
    d.ellipse([ax - 190, ay - 230, ax + 190, ay + 120], fill=(34, 24, 38, 255))
    # brick blocks around the arch
    brick_cols = [(74, 46, 42, 255), (98, 60, 48, 255), (58, 38, 40, 255)]
    for i in range(7):
        x0 = ax - 210 - (i % 2) * 10
        x1 = ax - 150
        y0 = ay - 40 + i * 64
        d.rectangle([x0, y0, x1, y0 + 52], fill=brick_cols[i % 3], outline=(26, 17, 24, 255), width=4)
        d.rectangle([ax + 150, y0, ax + 210 + (i % 2) * 10, y0 + 52], fill=brick_cols[(i + 1) % 3], outline=(26, 17, 24, 255), width=4)
    # arch interior darkness
    d.ellipse([ax - 140, ay - 190, ax + 140, ay + 100], fill=(9, 6, 12, 255))
    d.rectangle([ax - 140, ay - 50, ax + 140, 1024], fill=(9, 6, 12, 255))

    # glowing eye
    img2 = img.filter(ImageFilter.GaussianBlur(2))
    img = img2
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([ax - 96, ay - 52, ax + 96, ay + 52], fill=(242, 230, 207, 255))
    d.ellipse([ax - 70, ay - 38, ax + 70, ay + 38], fill=(255, 192, 106, 255))
    d.ellipse([ax - 34, ay - 38, ax + 34, ay + 38], fill=(26, 12, 10, 255))
    d.ellipse([ax - 12, ay - 20, ax + 14, ay + 20], fill=(255, 138, 61, 255))
    d.ellipse([ax - 6, ay - 8, ax + 4, ay + 4], fill=(255, 245, 220, 255))
    # lashes / rays
    for i in range(10):
        ang = -math.pi + i * math.pi / 9.0
        x0 = ax + math.cos(ang) * 118
        y0 = ay + math.sin(ang) * 64
        x1 = ax + math.cos(ang) * 168
        y1 = ay + math.sin(ang) * 96
        d.line([x0, y0, x1, y1], fill=(255, 138, 61, 140), width=5)

    # floating embers
    for _ in range(70):
        x = int(rng.integers(60, S - 60))
        y = int(rng.integers(120, S - 80))
        r = int(rng.integers(2, 8))
        a = int(rng.integers(90, 220))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, int(rng.integers(120, 190)), 70, a))

    # foreground ground + border vignette
    d.rectangle([0, 930, S, S], fill=(12, 8, 14, 255))
    d.line([0, 930, S, 930], fill=(255, 138, 61, 70), width=4)
    # corner shade
    arr = np.array(img).astype(np.float32)
    yy2, xx2 = np.mgrid[0:S, 0:S]
    dx = np.minimum(xx2, S - xx2) / 110.0
    dy = np.minimum(yy2, S - yy2) / 110.0
    edge = np.clip(np.minimum(dx, dy), 0.0, 1.0)
    vign = 0.45 + 0.55 * edge
    arr[:, :, :3] *= vign[:, :, None]
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").convert("RGB")
    out = os.path.join(ASSETS, "icon.png")
    img.save(out, optimize=True)
    # 512 preview
    img.resize((512, 512), Image.LANCZOS).save(os.path.join(ASSETS, "icon_512.png"), optimize=True)
    print("icon", out, img.size)


def write_wav(name, samples, rate=22050):
    samples = np.clip(samples, -1.0, 1.0)
    data = (samples * 32767.0).astype("<i2").tobytes()
    path = os.path.join(AUDIO, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(data)
    print("sfx", path, "%.2fs" % (len(samples) / float(rate)))


def env(n, attack=0.01, release=0.1, rate=22050):
    t = np.arange(n) / float(rate)
    dur = n / float(rate)
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    r = np.clip((dur - t) / max(release, 1e-4), 0.0, 1.0)
    return a * r


def tone(freq, dur, rate=22050, wave_type="sine", detune=0.0):
    n = int(dur * rate)
    t = np.arange(n) / float(rate)
    ph = 2 * np.pi * freq * t
    if wave_type == "tri":
        s = 2 * np.abs(2 * ((freq * t) % 1.0) - 1.0) - 1.0
    elif wave_type == "square":
        s = np.sign(np.sin(ph)) * 0.6
    else:
        s = np.sin(ph)
    if detune:
        s = 0.6 * s + 0.4 * np.sin(2 * np.pi * (freq * (1.0 + detune)) * t)
    return s, n


def make_sfx():
    rate = 22050
    rng = np.random.default_rng(11)
    # hit: short punchy thump + noise
    n = int(0.09 * rate)
    t = np.arange(n) / float(rate)
    s = np.sin(2 * np.pi * (170 - 90 * t / 0.09) * t) * np.exp(-t * 34.0)
    s += rng.normal(0, 0.18, n) * np.exp(-t * 55.0)
    write_wav("hit", s * 0.8, rate)

    # pickup: two-note blip
    a, na = tone(880, 0.05, rate, "tri")
    b, nb = tone(1320, 0.07, rate, "tri")
    s = np.concatenate([a * env(na, 0.003, 0.02), b * env(nb, 0.003, 0.05)]) * 0.5
    write_wav("pickup", s, rate)

    # levelup: rising arpeggio
    parts = []
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        t1, n1 = tone(f, 0.09, rate, "tri", 0.005)
        parts.append(t1 * env(n1, 0.004, 0.06) * (0.35 + 0.06 * i))
    write_wav("levelup", np.concatenate(parts), rate)

    # echo tide: shimmering sweep
    dur = 0.55
    n = int(dur * rate)
    t = np.arange(n) / float(rate)
    f = 300 + 900 * (t / dur) ** 0.7
    ph = 2 * np.pi * np.cumsum(f) / rate
    s = (np.sin(ph) + 0.5 * np.sin(2.02 * ph) + 0.25 * np.sin(3.01 * ph)) * np.sin(np.pi * t / dur) ** 1.5
    s += rng.normal(0, 0.03, n) * np.sin(np.pi * t / dur)
    write_wav("echo", s * 0.42, rate)

    # hurt: low growl buzz
    n = int(0.16 * rate)
    t = np.arange(n) / float(rate)
    s = np.sign(np.sin(2 * np.pi * (110 - 30 * t / 0.16) * t)) * 0.3
    s = np.convolve(s, np.ones(8) / 8.0, mode="same")
    s *= np.exp(-t * 16.0)
    write_wav("hurt", s * 0.7, rate)

    # boss: low horn swell
    dur = 0.7
    n = int(dur * rate)
    t = np.arange(n) / float(rate)
    s = (np.sin(2 * np.pi * 55 * t) + 0.6 * np.sin(2 * np.pi * 82.4 * t) + 0.3 * np.sin(2 * np.pi * 110 * t + 0.4))
    s *= np.clip(t / 0.08, 0, 1) * np.clip((dur - t) / 0.35, 0, 1)
    write_wav("boss", s * 0.5, rate)

    # victory: warm major arpeggio
    parts = []
    for i, f in enumerate([392.0, 493.88, 587.33, 783.99, 987.77]):
        t1, n1 = tone(f, 0.14, rate, "sine", 0.004)
        parts.append(t1 * env(n1, 0.008, 0.1) * (0.32 + 0.04 * i))
    write_wav("victory", np.concatenate(parts), rate)


def make_music():
    """16-second seamless night loop: low drone, industrial kick, bell, tabla ticks."""
    rate = 22050
    dur = 16.0
    n = int(dur * rate)
    t = np.arange(n) / float(rate)
    s = np.zeros(n, dtype=np.float64)
    # drone bed (all frequencies completed whole cycles over 16 s)
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * (t / dur) - np.pi * 0.5)
    s += 0.16 * np.sin(2 * np.pi * 55.0 * t) * (0.6 + 0.4 * lfo)
    s += 0.10 * np.sin(2 * np.pi * 55.25 * t + 0.6)
    s += 0.08 * np.sin(2 * np.pi * 82.5 * t + 0.3 * np.sin(2 * np.pi * t / dur))
    s += 0.05 * np.sin(2 * np.pi * 110.0 * t + 0.2 * np.sin(2 * np.pi * 2 * t / dur))
    # pulsing sub on every beat following the drone lfo
    for i in range(32):
        if i % 4 == 0:
            s += 0.04 * lfo * np.clip(1.0 - ((t - i * 0.5) % dur) * 4.0, 0.0, 1.0)

    def add_at(start, sig, gain):
        i0 = int(start * rate)
        ln = len(sig)
        for k in range(ln):
            idx = (i0 + k) % n
            s[idx] += sig[k] * gain

    rng = np.random.default_rng(23)
    # kick: 32 beats, heavier on the bar
    for i in range(32):
        kn = int(0.28 * rate)
        kt = np.arange(kn) / float(rate)
        f = 86.0 * np.exp(-kt * 18.0) + 38.0
        ph = 2 * np.pi * np.cumsum(f) / rate
        kick = np.sin(ph) * np.exp(-kt * 13.0)
        add_at(i * 0.5, kick, 0.34 if i % 4 == 0 else 0.22)
    # industrial clank on 2 and 4
    for i in range(16):
        cn = int(0.12 * rate)
        ct = np.arange(cn) / float(rate)
        clank = rng.normal(0, 1, cn) * np.exp(-ct * 42.0) + 0.5 * np.sin(2 * np.pi * 410.0 * ct) * np.exp(-ct * 36.0)
        add_at(i * 1.0 + 0.5, clank, 0.07)
    # tabla ticks on the eighths
    for i in range(64):
        tn = int(0.05 * rate)
        tt = np.arange(tn) / float(rate)
        tab = np.sin(2 * np.pi * (168.0 if i % 2 == 0 else 204.0) * tt) * np.exp(-tt * 70.0)
        add_at(i * 0.25, tab, 0.055 if i % 2 == 0 else 0.035)
    # distant bell at the top and middle of the loop
    for start in [0.0, 8.0]:
        bn = int(1.8 * rate)
        bt = np.arange(bn) / float(rate)
        bell = (np.sin(2 * np.pi * 196.0 * bt) + 0.5 * np.sin(2 * np.pi * 294.0 * bt) + 0.3 * np.sin(2 * np.pi * 392.0 * bt)) * np.exp(-bt * 2.4)
        add_at(start, bell, 0.055)
    # short edge fades keep the loop seam click-free
    edge = int(0.01 * rate)
    s[:edge] *= np.linspace(0.0, 1.0, edge)
    s[-edge:] *= np.linspace(1.0, 0.0, edge)
    write_wav("music_night", s, rate)


if __name__ == "__main__":
    make_icon()
    make_sfx()
    make_music()
    print("DONE")