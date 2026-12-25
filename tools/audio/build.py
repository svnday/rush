#!/usr/bin/env python3
"""RUSH audio: synthesizes every sound and the music from scratch, then verifies the files.

    python3 tools/audio/build.py          (needs numpy, scipy, ffmpeg with libvorbis)

One-shots -> assets/audio/*.wav; loops and music -> *.ogg. All 44.1 kHz mono.
"""
import subprocess, wave, zlib
from pathlib import Path
import numpy as np
from scipy import signal

SR = 44100
SEED = 1977
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio"
RNG = np.random.default_rng(SEED)


def seed(name):
    """Every file has its own stream, so editing one sound never changes another."""
    global RNG
    RNG = np.random.default_rng([SEED, zlib.crc32(name.encode())])


# ---------------------------------------------------------------- building blocks
def n_of(sec): return max(1, int(round(sec * SR)))
def tt(sec): return np.arange(n_of(sec)) / SR
def noise(sec): return RNG.uniform(-1, 1, n_of(sec))
def midi(m): return 440.0 * 2 ** ((m - 69) / 12)


def filt(x, kind, f, order=2):
    return signal.sosfilt(signal.butter(order, f, kind, fs=SR, output="sos"), x)


def lp(x, f, o=2): return filt(x, "lowpass", f, o)
def hp(x, f, o=2): return filt(x, "highpass", f, o)
def bp(x, lo, hi, o=2): return filt(x, "bandpass", [lo, hi], o)


def env(x, attack=0.002, decay=0.1, release=0.008):
    """Linear attack, exponential decay (time constant), short linear release to zero."""
    t = np.arange(len(x)) / SR
    e = np.minimum(1, t / max(attack, 1e-5)) * np.exp(-np.maximum(0, t - attack) / decay)
    r = min(len(x), n_of(release))
    e[-r:] *= np.linspace(1, 0, r)
    return x * e


def gate(x, attack=0.01, release=0.04):
    a, r = min(len(x), n_of(attack)), min(len(x), n_of(release))
    y = x.copy()
    y[:a] *= np.linspace(0, 1, a)
    y[-r:] *= np.linspace(1, 0, r)
    return y


def phase(freq, sec=None):
    f = np.full(n_of(sec), float(freq)) if np.isscalar(freq) else freq
    return 2 * np.pi * np.cumsum(f) / SR


def osc(freq, sec=None, shape="sine", top=4500.0):
    """Band-limited additive oscillator; `freq` may be a per-sample array."""
    p = phase(freq, sec)
    if shape == "sine":
        return np.sin(p)
    fmax = float(np.max(freq))
    y = np.zeros_like(p)
    for k in range(1, max(1, int(top / fmax)) + 1):
        if shape == "saw":
            y += np.sin(k * p) / k
        elif shape == "square" and k % 2:
            y += np.sin(k * p) / k
        elif shape == "pulse":  # 30 % duty
            y += np.sin(np.pi * k * 0.3) * np.cos(k * p) / k
        elif shape == "tri" and k % 2:
            y += np.sin(k * p) * (-1) ** (k // 2) / k ** 2
    return y * {"saw": 0.6, "square": 1.0, "pulse": 0.8, "tri": 0.85}[shape]


def glide(f0, f1, sec, curve=1.0):
    u = np.linspace(0, 1, n_of(sec)) ** curve
    return f0 * (f1 / f0) ** u


def mix(*parts):
    """mix((offset_seconds, gain, signal), ...)"""
    n = max(n_of(o) - (o == 0) + len(s) for o, _, s in parts)
    y = np.zeros(n)
    for o, g, s in parts:
        i = int(round(o * SR))
        y[i:i + len(s)] += g * s
    return y


def room(x, amount=0.25, size=1.0, damp=2500):
    """Small noise-tail reverb."""
    ir = lp(noise(0.35 * size), damp) * np.exp(-tt(0.35 * size) / (0.08 * size))
    ir /= np.sqrt(np.sum(ir ** 2))
    wet = signal.fftconvolve(x, ir)
    wet[:len(x)] += x / max(amount, 1e-9)
    return wet * amount


def thump(f0, f1, sec, decay):
    return env(osc(glide(f0, f1, sec, 0.4)), 0.001, decay)


def burst(lo, hi, sec, decay, attack=0.001):
    return env(bp(noise(sec), lo, hi), attack, decay)


def lofi(x, bits=12):
    peak = np.max(np.abs(x)) + 1e-9
    q = 2 ** (bits - 1)
    return np.round(x / peak * q) / q * peak


# ---------------------------------------------------------------- one-shot effects
def s_hit():
    return mix((0, 1.0, thump(170, 55, .22, .07)), (0, .9, burst(150, 1800, .14, .035)),
               (0.012, .4, burst(600, 3200, .06, .015)))


def s_brush():
    n = burst(350, 2600, .16, .06, .045)
    return mix((0, 1.0, n), (0.02, .3, thump(220, 140, .08, .025)))


def s_crash():
    parts = [(0, 1.0, thump(150, 40, .5, .14)), (0, 1.0, burst(100, 4000, .55, .12)),
             (.03, .5, burst(900, 4500, .3, .07))]
    for i in range(9):  # bits of bike and junk settling
        f = RNG.uniform(250, 1400)
        parts.append((.06 + i * .055 + RNG.uniform(0, .02), .4 * .82 ** i,
                      mix((0, 1, env(osc(f, .09, "tri"), .001, .022)), (0, .7, burst(500, 3000, .05, .012)))))
    return room(mix(*parts), .18)


def s_scrape():
    n = bp(noise(.45), 500, 2800)
    grit = .55 + .45 * np.sign(np.sin(phase(glide(70, 45, .45)))) * RNG.uniform(.5, 1, len(n))
    return gate(n * lp(grit, 400) + .25 * osc(glide(620, 480, .45), shape="tri") * lp(np.abs(noise(.45)), 60) * 2, .012, .16)


def s_pickup():
    a = env(osc(midi(69), .08, "pulse", 3500), .003, .05)
    b = env(osc(midi(76), .18, "pulse", 3500), .003, .07)
    return lp(mix((0, .7, a), (.065, 1.0, b), (0, .25, burst(800, 2500, .03, .008))), 3800)


def s_drop():
    return mix((0, 1.0, thump(190, 70, .2, .055)), (0, .5, burst(200, 1400, .12, .03)),
               (.09, .45, thump(130, 70, .12, .035)), (.09, .3, burst(400, 2200, .08, .02)))


def note(m, sec, shape="pulse", decay=.15, top=3600):
    return env(osc(midi(m), sec, shape, top), .004, decay, .02)


def s_levelup():
    parts = [(i * .075, .8, note(m, .22, decay=.09)) for i, m in enumerate([57, 64, 69, 72])]
    parts += [(.3, .7, note(m, .55, decay=.22)) for m in (69, 73, 76)]
    parts += [(.3, .6, thump(120, 60, .2, .06))]
    return room(lp(mix(*parts), 3500), .18)


def s_evolve():
    swell = bp(noise(.7), 300, 2000) * np.linspace(0, 1, n_of(.7)) ** 2
    parts = [(0, .5, gate(swell, .01, .03)), (0, .4, gate(osc(glide(110, 440, .7), shape="saw", top=2500), .3, .03))]
    parts += [(.08 + i * .07, .45, note(m, .16, decay=.06)) for i, m in enumerate([57, 60, 64, 69, 72, 76, 81])]
    parts += [(.7, .55, note(m, 1.0, "saw", .4, 3000)) for m in (57, 64, 69, 73, 76)]
    parts += [(.7, 1.4, thump(130, 45, .45, .13)), (.7, .6, burst(200, 2500, .35, .09))]
    return room(lp(mix(*parts), 3600), .25, 1.4)


def s_click():
    return mix((0, 1.0, env(osc(glide(950, 700, .045), shape="tri"), .001, .012)),
               (0, .35, burst(900, 3000, .02, .005)))


def s_deny():
    a = gate(lp(osc(midi(48), .09, "square", 2500), 1500), .004, .02)
    b = gate(lp(osc(midi(43), .16, "square", 2500), 1500), .004, .05)
    return mix((0, 1, a), (.11, 1, b))


def horn(f1, f2, sec, cut=2200):
    vib = 1 + .004 * np.sin(phase(6.0, sec))
    y = osc(f1 * vib, shape="saw", top=3500) + osc(f2 * vib, shape="pulse", top=3500)
    y = lp(np.tanh(1.3 * y), cut)
    return gate(y, .018, .06)


def s_horn1():
    return mix((0, 1, horn(349, 440, .17)), (.23, 1, horn(349, 440, .28)))


def s_horn2():
    return horn(294, 370, .55, 1900)


def s_horn_bus():
    return room(mix((0, 1, horn(147, 185, .8, 1500)), (0, .5, horn(110, 148, .8, 900))), .15)


def s_honk_far():
    y = horn(330, 415, .35, 900)
    return room(y, .55, 1.6, 1200)


def s_shove():
    whoosh = burst(250, 1600, .14, .05, .05)
    return mix((0, .7, whoosh), (.07, 1.0, thump(200, 80, .13, .035)), (.07, .5, burst(300, 2000, .07, .018)))


def s_whistle():
    def blow(sec):
        trill = 1 + .045 * np.sin(phase(32, sec))
        y = osc(2150 * trill) + .08 * osc(4300 * trill) + .5 * bp(noise(sec), 1700, 2700)
        return lp(gate(y * (.8 + .2 * np.sin(phase(32, sec))), .02, .04), 3200)
    return mix((0, 1, blow(.14)), (.2, 1, blow(.38)))


def s_airhorn():
    def blast(sec):
        bend = np.minimum(1, .94 + tt(sec) * 1.2)
        y = sum(osc(f * bend, shape="saw", top=3800) for f in (233, 294, 351, 466.5))
        return gate(lp(np.tanh(.9 * y), 2600), .012, .05)
    return room(mix((0, 1, blast(.16)), (.21, 1, blast(.13)), (.39, 1, blast(.7))), .16)


def blip(f0, f1, sec, decay=.04):
    return env(osc(glide(f0, f1, sec)), .004, decay)


def s_coffee():
    parts = [(0, .5, gate(bp(noise(.4), 500, 1900) * (.6 + .4 * lp(noise(.4), 25) * 6), .05, .12))]
    for i in range(10):  # gulps and bubbles
        f = RNG.uniform(220, 520) + i * 25
        parts.append((.02 + i * .037, .55, blip(f, f * 1.6, .05, .018)))
    parts += [(.45, .5, note(64, .14, "tri", .07)), (.53, .6, note(69, .22, "tri", .1))]
    return mix(*parts)


def s_paper():
    parts = [(t + RNG.uniform(0, .012), g, burst(700, 4200, .07, .02, .012))
             for t, g in ((0, .7), (.05, 1.0), (.11, .5), (.17, .8), (.21, .35))]
    return lp(mix(*parts), 4500)


def s_bagel():
    parts = []
    for bite in (0, .17):
        parts += [(bite, .8, thump(180, 100, .07, .02))]
        parts += [(bite + RNG.uniform(0, .07), RNG.uniform(.4, 1), burst(600, 3400, .025, .006)) for _ in range(9)]
    return mix(*parts)


def s_squeak():
    def sq(f, sec):
        y = osc(np.concatenate([glide(f, f * 1.5, sec / 2), glide(f * 1.5, f * 1.1, sec / 2)]))
        return gate(y, .012, .025)
    return lp(mix((0, 1, sq(1300, .09)), (.12, .75, sq(1500, .07))), 3000)


def s_coo():
    def call(sec, f0, f1):
        f = glide(f0, f1, sec) * (1 + .03 * np.sin(phase(14, sec)))
        am = .7 + .3 * np.sin(phase(22, sec))
        y = osc(f) + .25 * osc(2 * f) + .08 * bp(noise(sec), 300, 900)
        return gate(y * am, .05, .08)
    return mix((0, .7, call(.18, 420, 480)), (.22, 1.0, call(.34, 540, 390)))


def voiced(f, formants, sec):
    """A buzzy source through two or three formant bands."""
    src = osc(f, shape="saw", top=4000) + .15 * noise(sec)
    return sum(g * bp(src, fc * .85, fc * 1.18, 1) for fc, g in formants)


def s_bark():
    def woof(p):
        f = np.concatenate([glide(p * .8, p, .03), glide(p, p * .6, .11)])
        y = voiced(f, [(550, 1.0), (1100, .8), (2300, .25)], len(f) / SR)
        return env(np.tanh(3 * y), .008, .055, .03)
    return room(mix((0, 1, woof(330)), (.21, .85, woof(300))), .12)


def s_radio():
    parts = [(0, .5, gate(bp(noise(.07), 600, 2800), .002, .01))]
    t = .09
    for _ in range(6):  # garbled dispatcher syllables
        d = RNG.uniform(.07, .13)
        f = glide(RNG.uniform(105, 160), RNG.uniform(95, 150), d)
        v = voiced(f, [(RNG.uniform(350, 750), 1), (RNG.uniform(1000, 2000), .7)], len(f) / SR)
        parts.append((t, 1.0, gate(v, .012, .025)))
        t += d + RNG.uniform(0, .03)
    parts += [(t + .02, .5, gate(bp(noise(.09), 600, 2800), .002, .02))]
    y = bp(mix(*parts), 350, 2800, 3)
    return np.tanh(2.2 * y / np.max(np.abs(y)))


def s_late():
    return lp(mix((0, .8, note(64, .2, "square", .14, 2500)), (.19, .8, note(60, .2, "square", .14, 2500)),
                  (.38, 1.0, note(53, .5, "square", .24, 2500)), (.38, .6, thump(110, 60, .25, .08))), 2200)


def s_siren_far():
    sec = 3.2
    f = 850 + 300 * np.sin(phase(.65, sec) - np.pi / 2)
    y = lp(osc(f) + .3 * osc(2 * f) + .12 * osc(3 * f), 1500)
    return room(gate(y, .9, 1.1), .6, 2.0, 1500)


def s_skid():
    sec = .55
    f = glide(1150, 850, sec) * (1 + .025 * lp(noise(sec), 30) * 8)
    y = .35 * osc(f, shape="tri") * (.7 + .3 * np.sin(phase(43, sec))) + bp(noise(sec), 500, 2400)
    return gate(lp(y, 3000), .02, .2)


def s_pothole():
    return mix((0, 1.0, thump(130, 38, .3, .08)), (0, .7, burst(80, 900, .18, .04)),
               (.085, .6, thump(110, 45, .18, .05)), (.085, .35, burst(600, 2500, .08, .02)),
               (.13, .15, env(osc(520, .12, "tri"), .001, .03)))


def s_door():
    return room(mix((0, .25, burst(1200, 3000, .025, .006)), (.02, .25, burst(200, 900, .1, .05, .06)),
                    (.11, 1.0, thump(160, 65, .25, .06)), (.11, .7, burst(150, 1600, .12, .03)),
                    (.135, .3, burst(900, 2800, .04, .01))), .15)


def s_heal():
    parts = [(i * .09, .8, note(m, .5, "tri", .2)) for i, m in enumerate([60, 64, 67, 72, 76])]
    return room(mix(*parts), .28, 1.3)


def s_cash():
    """Drawer thunk and a soft coin shuffle - deliberately no bell."""
    parts = [(0, .8, thump(200, 90, .1, .03)), (0, .5, burst(300, 2200, .06, .015))]
    for i in range(7):
        f = RNG.uniform(1700, 2700)
        parts.append((.05 + i * .022 + RNG.uniform(0, .008), .25,
                      mix((0, 1, env(osc(f, .04), .001, .009)), (0, .8, burst(1500, 3500, .02, .005)))))
    parts += [(.2, .6, note(76, .12, decay=.05)), (.26, .7, note(81, .24, decay=.09))]
    return lp(mix(*parts), 3600)


def unfold(up):
    sec = .32
    n = noise(sec)
    a, b = lp(n, 900), bp(n, 900, 3200)
    u = np.linspace(0, 1, len(n)) if up else np.linspace(1, 0, len(n))
    y = gate(a * (1 - u) + b * u, .05, .09)
    crinkle = [(t, .5, burst(900, 3800, .03, .008)) for t in (.03, .1, .16, .23)]
    end = note(69 if up else 57, .1, "tri", .04)
    return mix((0, .8, y), *crinkle, (.2, .35, end))


def s_map_open(): return unfold(True)
def s_map_close(): return unfold(False)


# name: (function, peak dBFS)
ONESHOTS = {n: (globals()["s_" + n], -6.0) for n in (
    "hit brush crash scrape pickup drop levelup evolve click deny horn1 horn2 horn_bus honk_far shove "
    "whistle airhorn coffee paper bagel squeak coo bark radio late siren_far skid pothole door heal cash "
    "map_open map_close").split()}
for _n, _db in {"brush": -12, "shove": -10, "honk_far": -13, "click": -9, "coo": -9, "squeak": -9,
                "siren_far": -10}.items():
    ONESHOTS[_n] = (ONESHOTS[_n][0], float(_db))


# ---------------------------------------------------------------- loops
class Loop:
    """A circular buffer: anything running past the end wraps to the start, so the seam is inaudible."""

    def __init__(self, sec):
        self.x = np.zeros(n_of(sec))

    def add(self, at, sig, gain=1.0):
        idx = (int(round(at * SR)) + np.arange(len(sig))) % len(self.x)
        np.add.at(self.x, idx, gain * sig)


def circ(x, fn):
    """Apply a causal filter as if the loop had been playing for ever."""
    pad = min(len(x), SR)
    return fn(np.concatenate([x[-pad:], x]))[pad:]


def periodic_noise(n, lo, hi, slope=0.0):
    """Exactly loop-periodic noise, shaped in the frequency domain."""
    f = np.fft.rfftfreq(n, 1 / SR)
    mag = 1 / (1 + (lo / np.maximum(f, 1e-3)) ** 4) / (1 + (f / hi) ** 4)
    mag *= (np.maximum(f, 20) / 200) ** -slope
    mag[0] = 0
    y = np.fft.irfft(mag * np.exp(2j * np.pi * RNG.random(len(f))), n)
    return y / np.std(y)


def swell(n, cycles, depth):
    u = np.arange(n) / n
    return 1 + depth * sum(np.sin(2 * np.pi * (c * u + RNG.random())) for c in cycles) / len(cycles)


def babble(loop, count, f0, gain, dur=(.09, .28), bright=1.0):
    total = len(loop.x) / SR
    for _ in range(count):
        d = RNG.uniform(*dur)
        p = RNG.uniform(*f0)
        f = glide(p, p * RNG.uniform(.75, 1.25), d)
        v = voiced(f, [(RNG.uniform(320, 800), 1), (RNG.uniform(900, 1900) * bright, .55),
                       (2500 * bright, .08)], len(f) / SR)
        loop.add(RNG.uniform(0, total), gate(v, d * .3, d * .45), gain * RNG.uniform(.3, 1.0))


def l_crowd_loop():
    L = Loop(9.0)
    babble(L, 420, (100, 260), 1.0)
    n = len(L.x)
    L.x += .12 * np.std(L.x) * periodic_noise(n, 200, 1800, .5) * swell(n, (2, 3), .3)
    return circ(L.x, lambda a: lp(room(a, .3)[:len(a)], 3200))


def l_riot_loop():
    L = Loop(9.0)
    babble(L, 330, (110, 300), .7)
    babble(L, 26, (200, 380), 2.0, (.3, .65), 1.15)  # shouts
    for _ in range(14):  # bins and barricades
        L.add(RNG.uniform(0, 9), mix((0, 1, thump(140, 55, .2, .05)), (0, .7, burst(200, 2200, .18, .04))), RNG.uniform(1, 2.2))
    n = len(L.x)
    L.x += .3 * np.std(L.x) * periodic_noise(n, 60, 900, .8) * swell(n, (2, 5), .4)
    return circ(L.x, lambda a: lp(np.tanh(a / (2.5 * np.std(a))), 3200))


def brass(m, sec):
    f = midi(m)
    y = osc(f * 1.003, sec, "saw", 3000) + osc(f * .997, sec, "saw", 3000)
    return gate(lp(y, 1500), .025, .05)


def l_parade_loop():
    bpm = 112
    b = 60 / bpm
    L = Loop(8 * 4 * b)
    bass_drum = mix((0, 1, thump(110, 48, .3, .09)), (0, .3, burst(80, 700, .08, .02)))
    chords = [(48, [60, 64, 67]), (48, [60, 64, 67]), (53, [60, 65, 69]), (43, [59, 62, 67])] * 2
    tune = [[67, 0, 72, 72, 76, 0, 72, 0], [74, 72, 74, 76, 72, 0, 67, 0], [69, 0, 72, 72, 77, 0, 72, 0],
            [74, 0, 71, 0, 67, 69, 71, 0], [72, 0, 76, 76, 79, 0, 76, 0], [77, 76, 74, 72, 76, 0, 72, 0],
            [69, 72, 77, 0, 76, 74, 72, 0], [74, 0, 74, 71, 72, 0, 0, 0]]
    for bar, (root, ch) in enumerate(chords):
        t0 = bar * 4 * b
        for beat in range(4):
            t = t0 + beat * b
            if beat % 2 == 0:
                L.add(t, bass_drum, .9)
                L.add(t, brass(root - (5 if beat == 2 else 0), b * .6), .35)
            else:
                for m in ch:
                    L.add(t, brass(m, b * .35), .13)
        for s in range(16):  # field snare with rolls
            g = .5 if s % 4 == 0 else (.32 if s % 2 == 0 else .16)
            if bar % 2 == 1 and s >= 12:
                g = .2 + .09 * (s - 12)
            L.add(t0 + s * b / 4, burst(250, 3200, .09, .025), g)
        for i, m in enumerate(tune[bar]):
            if m:
                L.add(t0 + i * b / 2, brass(m, b * .45), .3)
    babble(L, 120, (150, 300), .12)
    return circ(L.x, lambda a: lp(room(a, .22)[:len(a)], 3300))


def l_city_loop():
    L = Loop(16.0)
    n = len(L.x)
    L.x = periodic_noise(n, 45, 500, 1.0) * swell(n, (2, 3, 5), .35)
    L.x += .16 * periodic_noise(n, 500, 2200, .5) * swell(n, (3, 7), .5)
    for at in (1.5, 6.0, 11.5):  # passing cars
        d = 3.0
        car = bp(noise(d), 150, 1300) * np.sin(np.linspace(0, np.pi, n_of(d))) ** 3
        L.add(at + RNG.uniform(-.5, .5), car, RNG.uniform(.9, 1.5))
    for at, f in ((3.2, 392), (9.7, 311), (13.9, 440)):  # far-off horns
        h = room(horn(f, f * 1.26, RNG.uniform(.18, .4), 800), .6, 2.0, 1000)
        L.add(at, h / np.max(np.abs(h)), .5)
    return circ(L.x, lambda a: lp(a, 2800))


def l_bike_loop():
    L = Loop(2.0)
    L.x = .05 * periodic_noise(len(L.x), 200, 1500, .3)
    for i in range(32):  # freewheel pawl
        tick = mix((0, 1, burst(900, 3000, .018, .0035)), (0, .5, env(osc(1250, .016), .0008, .004)))
        L.add(i / 16 + .02 + RNG.uniform(-.002, .002), tick, 1.0 if i % 2 == 0 else .7)
    return circ(L.x, lambda a: lp(a, 3400))


# name: (function, RMS dBFS)
LOOPS = {"crowd_loop": (l_crowd_loop, -17.0), "riot_loop": (l_riot_loop, -15.5),
         "parade_loop": (l_parade_loop, -16.0), "city_loop": (l_city_loop, -18.0),
         "bike_loop": (l_bike_loop, -28.0)}  # bike_loop is meant to sit far back


# ---------------------------------------------------------------- music
def kick():
    return mix((0, 1, thump(125, 46, .28, .085)), (0, .25, burst(200, 2500, .02, .004)))


def snare():
    return mix((0, .8, burst(300, 4500, .2, .055)), (0, .55, thump(230, 175, .12, .035)))


def clap():
    return mix(*[(o, 1, burst(700, 3000, .12, d)) for o, d in ((0, .006), (.011, .006), (.022, .04))])


def rim():
    return mix((0, .7, env(osc(1150, .04, "tri"), .001, .008)), (0, .5, burst(1000, 3500, .03, .006)))


def hat(open_=False):
    return env(lp(hp(noise(.22 if open_ else .06), 5500), 9000), .001, .07 if open_ else .014)


def conga(m):
    return mix((0, 1, thump(midi(m) * 1.3, midi(m), .15, .045)), (0, .2, burst(600, 2500, .02, .005)))


def bass_note(m, sec, punch=1.0):
    f = midi(m)
    bright = lp(osc(f, sec, "saw", 2400), 1400)
    dark = lp(osc(f, sec, "square", 1500), 420)
    e = np.exp(-tt(sec) / .08)
    y = dark + punch * bright * e + .9 * osc(f, sec)
    return gate(np.tanh(.9 * y) * (.6 + .4 * np.exp(-tt(sec) / .25)), .004, .025)


def keys(m, sec, decay=.5):
    """Two-operator FM electric piano."""
    t = tt(sec)
    f = midi(m)
    y = np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t / .18) * np.sin(2 * np.pi * f * t))
    y += .12 * np.sin(4 * np.pi * f * t)
    return env(y * (1 + .12 * np.sin(2 * np.pi * 4.5 * t)), .005, decay, .05)


def lead(m, sec, shape="pulse", cut=2600):
    t = tt(sec)
    vib = 1 + .007 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - .18) * 6, 0, 1)
    y = lp(osc(midi(m) * vib, shape=shape, top=4000), cut)
    return gate(y * (.65 + .35 * np.exp(-t / .12)), .008, .05)


class Song:
    def __init__(self, bpm, bars, swing=.5):
        self.b = 60 / bpm
        self.bars = bars
        self.swing = swing
        self.sec = bars * 4 * self.b
        self.bus = {}

    def add(self, bus, bar, step, sig, gain):
        """step is in 16ths within the bar (may exceed 16); off 16ths are swung."""
        if bus not in self.bus:
            self.bus[bus] = Loop(self.sec)
        s = step + (2 * self.swing - 1 if int(step) % 2 else 0)
        self.bus[bus].add(bar * 4 * self.b + s * self.b / 4, sig, gain * RNG.uniform(.92, 1.0))

    def dur(self, steps):
        return steps * self.b / 4

    def render(self, echo=("lead",)):
        out = 0
        for name, loop in self.bus.items():
            x = loop.x
            if name in echo:
                x = x + .28 * np.roll(x, n_of(self.b * .75)) + .1 * np.roll(x, n_of(self.b * 1.5))
            out = out + x
        return circ(out, lambda a: lp(hp(a, 32), 9500))


# chords: (bass root, voicing)
Am9, D9 = (45, [60, 64, 67, 71]), (38, [60, 64, 66, 69])
Fmaj, G13 = (41, [57, 60, 64, 67]), (43, [59, 64, 65, 69])
Em7, E7 = (40, [59, 62, 64, 67]), (40, [56, 62, 67, 68])
Am7, Dm9, Bb = (45, [57, 60, 64, 67]), (38, [60, 64, 65, 69]), (46, [58, 62, 65, 69])

# hook: per bar (step, midi, length in 16ths)
HOOK_A = [[(0, 69, 2), (3, 72, 1), (4, 74, 2), (7, 76, 3), (11, 74, 1), (12, 72, 2), (14, 69, 2)],
          [(2, 74, 2), (4, 72, 1), (6, 69, 4), (12, 67, 2), (14, 69, 1)],
          [(0, 69, 2), (3, 72, 1), (4, 74, 2), (7, 76, 3), (11, 79, 1), (12, 76, 4)],
          [(0, 78, 2), (3, 76, 2), (6, 74, 2), (8, 72, 2), (10, 74, 4)]]
HOOK_B = [[(0, 76, 6), (8, 72, 2), (10, 74, 2), (12, 76, 4)], [(0, 74, 6), (8, 71, 2), (10, 72, 2), (12, 74, 4)],
          [(0, 71, 3), (3, 74, 3), (6, 76, 2), (10, 79, 6)], [(0, 76, 4), (6, 72, 2), (8, 69, 6)],
          [(0, 76, 6), (8, 77, 2), (10, 76, 2), (12, 72, 4)], [(0, 74, 6), (8, 76, 2), (10, 74, 2), (12, 71, 4)],
          [(0, 68, 2), (3, 71, 2), (6, 74, 2), (8, 76, 4), (14, 74, 2)], [(0, 76, 2), (3, 80, 2), (6, 76, 2), (8, 71, 3)]]


def shift(busy):
    """music_shift1 (busy=False) and music_shift2 share every base note; shift2 only adds parts."""
    seed("music_shift")
    s = Song(104, 32, swing=.57)
    prog = [Am9, D9, Am9, D9] * 4 + [Fmaj, G13, Em7, Am7, Fmaj, G13, E7, E7] + [Am9, D9, Am9, D9] * 2
    K, S, H, O = kick(), snare(), hat(), hat(True)
    extra = []
    for bar, (root, ch) in enumerate(prog):
        b_sec = 16 <= bar < 24
        fill = bar % 8 == 7
        for st in ([0, 7, 10] if bar % 2 == 0 else [0, 3, 10, 11]):
            s.add("drums", bar, st, K, .95)
        for st in (4, 12):
            s.add("drums", bar, st, S, .6)
        for st in ([7, 9, 15] if not fill else []):
            s.add("drums", bar, st, S, .09)
        for st in range(0, 16, 2):
            s.add("drums", bar, st, O if st == 14 and bar % 2 else H, .16 if st % 4 else .11)
        if fill:
            for i, st in enumerate((12.0, 13, 14, 15)):
                s.add("drums", bar, st, S, .2 + .1 * i)
        # bass: syncopated octave funk
        line = [(0, 0, 2), (3, 0, 1), (6, 12, 1), (7, 10, 1), (10, 0, 2), (12, 7, 2), (14, 10, 1), (15, 11, 1)]
        if bar % 2:
            line = [(0, 0, 2), (2, 12, 1), (4, 0, 1), (7, 7, 2), (10, 10, 2), (13, 12, 1), (14, 7, 2)]
        for st, iv, ln in line:
            if root == E7[0] and iv == 10 and st == 15:
                iv = 11
            s.add("bass", bar, st, bass_note(root + iv, s.dur(ln * .85)), .27)
        # chords: off-beat stabs, held pad-like keys in the bridge
        for st, ln in ([(0, 7), (8, 6)] if b_sec else [(2, 1.5), (6, 1.5), (11, 1), (13, 2)]):
            for m in ch:
                s.add("keys", bar, st, keys(m, s.dur(ln), .45 if b_sec else .2), .15)
        hook = HOOK_B[bar - 16] if b_sec else HOOK_A[bar % 4]
        if bar >= 4 or bar % 4 >= 2:  # hook enters gently on the first pass
            for st, m, ln in hook:
                s.add("lead", bar, st, lead(m, s.dur(ln * .9)), .27)
        extra.append((bar, ch, hook, b_sec))
    if busy:  # added after the base so the base takes the same random values in both files
        for bar, ch, hook, b_sec in extra:
            for st in range(1, 16, 2):
                s.add("x_perc", bar, st, H, .09)
            for st, m in ((2, 62), (3, 62), (7, 57), (10, 62), (14, 57), (15, 57)):
                s.add("x_perc", bar, st, conga(m), .2)
            for st in (4, 12):
                s.add("x_perc", bar, st, clap(), .2)
            s.add("x_perc", bar, 14, kick(), .5)
            for i in range(16):  # clavinet-like 16th arpeggio
                if i % 4 != 0:
                    s.add("x_arp", bar, i, env(lp(osc(midi(ch[(i * 3) % 4] + 12), s.dur(.8), "square", 3500), 2400), .002, .05), .13)
            for st, ln in ((0, 1), (3, 1), (8, 3)) if bar % 2 else ():
                for m in ch[1:]:
                    s.add("x_horns", bar, st, brass(m, s.dur(ln * .9)), .11)
            if b_sec or bar >= 24:
                for st, m, ln in hook:
                    s.add("lead", bar, st, lead(m - 12, s.dur(ln * .9), "square", 2000), .1)
    return s.render()


def m_shift1(): return shift(False)
def m_shift2(): return shift(True)


def m_title():
    s = Song(86, 16, swing=.6)
    prog = [Am9, D9, Fmaj, Em7, Am9, D9, Dm9, E7] * 2
    tune = [[(2, 76, 4), (8, 72, 2), (10, 74, 4)], [(0, 69, 10)], [(2, 72, 3), (6, 76, 3), (10, 79, 5)], [(0, 74, 8), (10, 71, 4)],
            [(2, 76, 4), (8, 79, 2), (10, 81, 4)], [(0, 78, 6), (8, 74, 6)], [(2, 77, 3), (6, 76, 3), (10, 74, 4)], [(0, 71, 6), (8, 68, 6)]]
    K, R, H = kick(), rim(), hat()
    for bar, (root, ch) in enumerate(prog):
        for st in (0, 10):
            s.add("drums", bar, st, K, .55)
        for st in (4, 12):
            s.add("drums", bar, st, R, .3)
        for st in range(0, 16, 2):
            s.add("drums", bar, st, H, .1 if st % 4 else .06)
        s.add("drums", bar, 7, H, .05)
        for st, iv, ln in ((0, 0, 5), (6, 7, 2), (8, 12, 3), (12, 7, 2), (14, 3 if root in (45, 38, 40) else 4, 2)):
            s.add("bass", bar, st, bass_note(root + (iv if root != E7[0] or iv != 3 else 4), s.dur(ln * .9), .4), .22)
        for i, m in enumerate(ch):  # rolled electric piano
            s.add("keys", bar, i * .18, keys(m, s.dur(9), .9), .15)
            s.add("keys", bar, 10 + i * .12, keys(m, s.dur(5), .5), .09)
        if bar >= 4:
            for st, m, ln in tune[bar % 8]:
                s.add("lead", bar, st, lead(m, s.dur(ln * .95), "tri", 2400), .28)
    crackle = periodic_noise(n_of(s.sec), 500, 3000) * .0025  # a little tape hiss
    return s.render() + crackle


def m_rush():
    s = Song(128, 24, swing=.5)
    prog = [Am7, Am7, Fmaj, E7, Am7, Am7, Bb, E7] * 3
    riff = [[(0, 81, 1), (2, 81, 1), (3, 79, 1), (6, 76, 2), (10, 79, 1), (11, 81, 2)],
            [(0, 76, 1), (2, 76, 1), (3, 74, 1), (6, 72, 2), (10, 74, 1), (11, 75, 1), (12, 76, 3)]]
    K, S, H, O = kick(), snare(), hat(), hat(True)
    for bar, (root, ch) in enumerate(prog):
        for st in (0, 4, 8, 12):
            s.add("drums", bar, st, K, .85)
        for st in (4, 12):
            s.add("drums", bar, st, S, .55)
        for st in range(16):
            s.add("drums", bar, st, O if st % 4 == 2 else H, .11 if st % 4 == 2 else .09)
        if bar % 4 == 3:
            for st in range(10, 16):
                s.add("drums", bar, st, S, .08 + .06 * (st - 10))
        for st in range(0, 16, 2):  # relentless eighths
            iv = [0, 0, 12, 0, 0, 12, 10, 11][st // 2]
            s.add("bass", bar, st, bass_note(root + iv, s.dur(1.5)), .25)
        for st in (0, 3, 6, 10):
            for m in ch:
                s.add("keys", bar, st, gate(lp(osc(midi(m), s.dur(1.3), "saw", 3200), 1900), .004, .03), .09)
        for i in range(16):  # ticking-clock ostinato
            m = ch[[0, 2, 1, 2][i % 4]] + 12
            s.add("arp", bar, i, env(osc(midi(m), s.dur(.7), "tri"), .002, .04), .13 + .04 * (i % 4 == 0))
        if bar >= 8:
            for st, m, ln in riff[bar % 2]:
                if root == Bb[0] and m in (76, 81):
                    m += 1
                if root == E7[0] and m == 79:
                    m = 80
                s.add("lead", bar, st, lead(m - (12 if bar < 16 else 0), s.dur(ln * .85)), .24)
        if bar % 8 == 7:  # riser into the next phrase
            d = s.dur(16)
            s.add("fx", bar, 0, gate(bp(noise(d), 600, 2500) * np.linspace(0, 1, n_of(d)) ** 3, .05, .02), .25)
    return s.render()


MUSIC = {"music_title": m_title, "music_shift1": m_shift1, "music_shift2": m_shift2, "music_rush": m_rush}
MUSIC_RMS = -16.5


# ---------------------------------------------------------------- mastering and files
def db(v): return 10 ** (v / 20)
def todb(v): return 20 * np.log10(max(v, 1e-9))


def finish_oneshot(x, peak_db):
    x = hp(np.concatenate([x, np.zeros(n_of(.02))]), 30)
    above = np.nonzero(np.abs(x) > np.max(np.abs(x)) * .002)[0]
    x = gate(lofi(x[:min(len(x), above[-1] + n_of(.01))]), .001, .012)
    w = gate(np.ones(len(x)), .001, .012)
    x = x - w * (x.mean() / w.mean())
    return x * db(peak_db) / np.max(np.abs(x))


def limit(x, ceiling):
    """Soft knee: linear up to 70 % of the ceiling, never above it."""
    k = .7 * ceiling
    over = np.abs(x) > k
    y = x.copy()
    y[over] = np.sign(x[over]) * (k + (ceiling - k) * np.tanh((np.abs(x[over]) - k) / (ceiling - k)))
    return y


def level_loop(x, rms_db, gain=None):
    x = x - x.mean()
    if gain is None:
        gain = db(rms_db) / np.sqrt(np.mean(x ** 2))
    y = limit(x * gain, db(-2.0))
    return y - y.mean(), gain


def to_pcm(x):
    return np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")


def write_wav(name, x):
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(to_pcm(x).tobytes())


def write_ogg(name, x):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", str(OUT / f"{name}.ogg")], input=to_pcm(x).tobytes(), check=True)


def read_back(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "s16le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<i2").astype(float) / 32767


def centroid(x):
    p = np.abs(np.fft.rfft(x)) ** 2
    return float(np.sum(np.fft.rfftfreq(len(x), 1 / SR) * p) / np.sum(p))


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    expected = {}
    for name, (fn, peak) in ONESHOTS.items():
        seed(name)
        x = finish_oneshot(fn(), peak)
        write_wav(name, x)
        expected[name] = ("wav", len(x), peak, None)
    for name, (fn, rms) in LOOPS.items():
        seed(name)
        x, _ = level_loop(fn(), rms)
        write_ogg(name, x)
        expected[name] = ("ogg", len(x), None, rms)
    shift_gain = None
    for name, fn in MUSIC.items():
        seed(name)
        raw = fn()
        if name == "music_shift2":  # same gain as shift1, so crossfading keeps the groove level
            x, _ = level_loop(raw, MUSIC_RMS, shift_gain)
        else:
            x, g = level_loop(raw, MUSIC_RMS)
            if name == "music_shift1":
                shift_gain = g
        write_ogg(name, x)
        expected[name] = ("ogg", len(x), None, MUSIC_RMS)
    return expected


def verify(expected):
    problems = []
    total = 0
    print(f"{'file':20s} {'sec':>7s} {'peak':>6s} {'rms':>6s} {'dc':>8s} {'seam':>7s} {'p99.9':>6s} {'centr':>6s}")
    for name, (ext, n, peak_t, rms_t) in expected.items():
        path = OUT / f"{name}.{ext}"
        if not path.exists():
            problems.append(f"{path.name}: missing")
            continue
        total += path.stat().st_size
        x = read_back(path)
        peak, rms, dc, c = todb(np.max(np.abs(x))), todb(np.sqrt(np.mean(x ** 2))), x.mean(), centroid(x)
        seam = step = float("nan")
        if rms_t is not None:
            seam = abs(x[0] - x[-1])
            step = np.percentile(np.abs(np.diff(x)), 99.9)
            if seam > max(step, .003):
                problems.append(f"{path.name}: loop seam {seam:.4f} > {step:.4f}")
            tol = 1.5 if name == "music_shift2" else .6
            if abs(rms - rms_t) > tol:
                problems.append(f"{path.name}: rms {rms:.1f}, target {rms_t}")
        elif abs(peak - peak_t) > .2:
            problems.append(f"{path.name}: peak {peak:.1f}, target {peak_t}")
        if len(x) != n:
            problems.append(f"{path.name}: {len(x)} samples, expected {n}")
        if peak > -.5:
            problems.append(f"{path.name}: peak {peak:.1f} dBFS")
        if abs(dc) > .002:
            problems.append(f"{path.name}: DC {dc:.4f}")
        if c > 3500:
            problems.append(f"{path.name}: centroid {c:.0f} Hz")
        print(f"{path.name:20s} {len(x) / SR:7.3f} {peak:6.1f} {rms:6.1f} {dc:8.5f} {seam:7.4f} {step:6.3f} {c:6.0f}")
    if expected["music_shift1"][1] != expected["music_shift2"][1]:
        problems.append("shift1/shift2 lengths differ")
    print(f"{len(expected)} files, {total / 1e6:.2f} MB")
    print("problems:", problems or "none")
    return not problems


if __name__ == "__main__":
    raise SystemExit(0 if verify(build()) else 1)
