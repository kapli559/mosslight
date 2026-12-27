"""Synthesises every sound in the game: effects, nature beds and music."""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np, soundfile as sf
from scipy import signal
OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "sfx"; SR = 44100
rng = np.random.default_rng(11); T = lambda s: np.arange(int(s * SR)) / SR; TAU = 2 * np.pi
def bp(x, lo, hi): return signal.sosfilt(signal.butter(2, [lo, min(hi, 20000)], "band", fs=SR, output="sos"), x)
def lp(x, f): return signal.sosfilt(signal.butter(2, f, "low", fs=SR, output="sos"), x)
def nz(s): return rng.standard_normal(int(s * SR))
def env(t, a, d): return np.clip(t / a, 0, 1) * np.exp(-np.maximum(t - a, 0) / d)
def sweep(t, f0, f1, k=1.0): f = f0 + (f1 - f0) * (t / t[-1]) ** k; return np.sin(TAU * np.cumsum(f) / SR)
def verb(x, s=1.2, mix=.25): ir = nz(s) * np.exp(-T(s) / (s / 5)); ir = lp(ir, 5000); y = signal.fftconvolve(np.pad(x, (0, len(ir))), ir)[:len(x) + len(ir)]; return np.pad(x, (0, len(ir))) * (1 - mix) + y / (np.abs(y).max() + 1e-9) * np.abs(x).max() * mix
def _write(p, x):  # in blocks: libsndfile overflows its stack on one long Vorbis write
    with sf.SoundFile(p, "w", SR, 1 if x.ndim == 1 else x.shape[1], format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(x), 8192): f.write(x[i:i + 8192])
def save(n, x, peak=.8): x = np.nan_to_num(np.asarray(x, float)); OUT.mkdir(parents=True, exist_ok=True); _write(OUT / f"{n}.ogg", (x / (np.abs(x).max() + 1e-9) * peak).astype(np.float32))
def loopify(x, f=2.0): n = int(f * SR); r = np.linspace(0, 1, n); r = r[:, None] if x.ndim == 2 else r; y = x[n:].copy(); y[-n:] = y[-n:] * np.sqrt(1 - r) + x[:n] * np.sqrt(r); return y

def effects():
    t = T(.13); save("step_soft", lp(nz(.13), 900) * env(t, .008, .025) + .4 * bp(nz(.13), 1800, 5000) * env(t, .01, .02), .5); save("step_wet", bp(nz(.2), 500, 3500) * env(T(.2), .01, .045) + .5 * sweep(T(.2), 300, 900) * env(T(.2), .01, .03), .5)
    t = T(.25); save("jump", bp(nz(.25), 300, 1800) * env(t, .03, .06), .5); save("land", lp(nz(.3), 350) * env(T(.3), .003, .06) + .5 * bp(nz(.3), 900, 3000) * env(T(.3), .005, .03), .7)
    t = T(.55); save("bounce", sweep(t, 110, 420, .6) * env(t, .008, .16) * (1 + .5 * np.sin(TAU * 23 * t)) + .35 * sweep(t, 220, 840, .6) * env(t, .01, .1))
    t = T(.28); save("swing", bp(nz(.28), 700, 4200) * np.sin(np.pi * np.clip(t / .24, 0, 1)) ** 3, .55); save("hit", lp(nz(.3), 1400) * env(T(.3), .002, .05) + .9 * sweep(T(.3), 260, 70) * env(T(.3), .002, .07) + .5 * bp(nz(.3), 2500, 7000) * env(T(.3), .001, .015))
    t = T(.5); save("parry", sum(np.sin(TAU * f * t) * env(t, .001, d) for f, d in ((2150, .18), (3270, .12), (4480, .1), (1320, .2))) + .4 * nz(.5) * env(t, .001, .01), .6); save("block", bp(nz(.25), 400, 2500) * env(T(.25), .002, .04) + sweep(T(.25), 400, 200) * env(T(.25), .002, .05), .7)
    save("hurt", sweep(T(.35), 320, 130) * env(T(.35), .006, .1) + .7 * lp(nz(.35), 900) * env(T(.35), .003, .06)); t = T(.9); save("die", sweep(t, 420, 60, .7) * env(t, .01, .28) * (1 + .6 * np.sin(TAU * 31 * t)) + .4 * bp(nz(.9), 500, 2500) * env(t, .01, .15))
    t = T(.45); save("pickup", sum(np.sin(TAU * f * (t - o)) * (t > o) * np.exp(-np.maximum(t - o, 0) / .09) for f, o in ((880, 0), (1318.5, .06), (1760, .12))), .4); save("craft", verb(sum(np.pad(bp(nz(.12), 900, 4000) * env(T(.12), .001, .02), (int(o * SR), int((1.0 - o) * SR)))[:int(1.1 * SR)] for o in (0, .18, .36)) + .6 * sum(np.sin(TAU * f * T(1.1)) * (T(1.1) > .55) * np.exp(-np.maximum(T(1.1) - .55, 0) / .25) for f in (523.3, 659.3, 784)), .8, .2), .6)
    t = T(2.2); save("quest", verb(sum(np.sin(TAU * f * (t - o)) * (t > o) * np.exp(-np.maximum(t - o, 0) / .7) * (1 + .3 * np.sin(TAU * 5 * t)) for f, o in ((392, 0), (493.9, .14), (587.3, .28), (784, .42), (1174.7, .56))), 1.6, .35), .6); save("click", np.sin(TAU * 1400 * T(.05)) * env(T(.05), .001, .01) + .3 * nz(.05) * env(T(.05), .001, .004), .35)
    t = T(.6); save("whistle", np.concatenate([sweep(T(.2), 1700, 2500) * np.sin(np.pi * T(.2) / .2) ** .5, np.zeros(int(.05 * SR)), sweep(T(.32), 2500, 1900) * np.sin(np.pi * T(.32) / .32) ** .5]) + 0, .4); save("wingstart", signal.sawtooth(TAU * np.cumsum(40 + 60 * T(.7)) / SR) * np.clip(T(.7) / .4, 0, 1) * np.exp(-np.maximum(T(.7) - .5, 0) / .08), .35)
    save("sling", sweep(T(.25), 500, 120) * env(T(.25), .002, .04) + .6 * bp(nz(.25), 1500, 6000) * env(T(.25), .01, .03), .6); save("hook", bp(nz(.35), 1500, 7000) * np.sin(np.pi * T(.35) / .35) + sweep(T(.35), 700, 1600) * env(T(.35), .02, .1) * .5, .5); save("spit", bp(nz(.4), 400, 2200) * env(T(.4), .03, .08) + sweep(T(.4), 220, 90) * env(T(.4), .01, .1)); save("thud", sweep(T(.6), 95, 34) * env(T(.6), .004, .16) + .5 * lp(nz(.6), 400) * env(T(.6), .003, .09), .9)
    t = T(.7); save("splash", bp(nz(.7), 500, 6000) * env(t, .015, .16) + .4 * sum(np.pad(sweep(T(.07), f, f * 1.7) * env(T(.07), .005, .02), (int(o * SR), 0))[:len(t)] if 0 else np.concatenate([np.zeros(int(o * SR)), sweep(T(.07), f, f * 1.7) * env(T(.07), .005, .02), np.zeros(len(t))])[:len(t)] for f, o in ((500, .15), (800, .24), (650, .33), (1000, .42))), .6); save("glide_open", bp(nz(.6), 300, 2600) * np.sin(np.pi * T(.6) / .6) ** 2, .6); save("drink", np.concatenate([sweep(T(.09), 300, 700) * env(T(.09), .01, .03), np.zeros(3000)] * 3), .5)
    t = T(.5); save("chitter", bp(nz(.5), 1800, 6500) * (np.sin(TAU * 38 * t) > .3) * np.sin(np.pi * t / .5), .6); save("hiss", bp(nz(.8), 2500, 9000) * np.sin(np.pi * T(.8) / .8) ** .7 * (1 + .4 * np.sin(TAU * 55 * T(.8))), .5); save("growl", lp(signal.sawtooth(TAU * np.cumsum(58 + 9 * np.sin(TAU * 7 * T(1.1))) / SR) * (1 + .7 * np.sin(TAU * 27 * T(1.1))), 700) * np.sin(np.pi * T(1.1) / 1.1) ** .6, .8); save("bite", bp(nz(.16), 1500, 6000) * env(T(.16), .002, .02) + sweep(T(.16), 700, 250) * env(T(.16), .002, .03), .6)
    for i, (f, r) in enumerate(((95, 5), (150, 4), (330, 9), (240, 7), (420, 12))): t = T(.11); save(f"talk{i}", signal.sawtooth(TAU * f * t + 1.2 * np.sin(TAU * f * 2 * t)) * env(t, .01, .035) * .5 + np.sin(TAU * f * (2 + i * .3) * t) * env(t, .01, .04), .35)
    t = T(4); save("stone", verb(sum(np.sin(TAU * f * t + np.sin(TAU * 3 * t) * .3) * env(t, .4 + i * .15, .9) for i, f in enumerate((196, 293.7, 392, 587.3, 880, 1174))), 2.5, .4), .7)

def effects2():  # rain, thunder, chopping and life under water
    s = 9; n = int(s * SR); base = np.stack([bp(nz(s), 700, 9000) * .5 + lp(nz(s), 500) * .8 for _ in range(2)], 1)
    for _ in range(1500):  # single drops on big leaves
        i = rng.integers(0, n - 3000); k = rng.integers(500, 2600); f = rng.uniform(500, 2600); tt = np.arange(k) / SR; d = np.sin(TAU * f * tt * (1 - .3 * tt / tt[-1])) * np.exp(-tt * rng.uniform(90, 260)) * rng.uniform(.2, 2.2); p = rng.uniform(.1, .9); base[i:i + k, 0] += d * p; base[i:i + k, 1] += d * (1 - p)
    save("rain", loopify(base, 1), .6); t = T(5.5); x = lp(nz(5.5), 120) * (env(t, .05, 1.3) + .7 * env(np.maximum(t - .8, 0), .2, 1.4) * (t > .8)) * 6 + lp(nz(5.5), 700) * env(t, .02, .35); save("thunder", verb(x, 2.5, .4), .9)
    t = T(.3); save("cut", bp(nz(.3), 1500, 9000) * env(t, .002, .03) + .8 * bp(nz(.3), 300, 1800) * env(np.maximum(t - .03, 0), .004, .05) * (t > .03), .7)
    t = T(.6); save("stroke", bp(nz(.6), 250, 1700) * np.sin(np.pi * np.clip(t / .55, 0, 1)) ** 2 + .25 * bp(nz(.6), 1800, 5000) * env(t, .1, .12), .5)
    s = 7; t = T(s); u = np.stack([lp(nz(s), 240) * (1 + .4 * np.sin(TAU * .4 * t + c)) * 4 for c in (0, 1)], 1)
    for _ in range(34): i = rng.integers(0, len(t) - 6000); k = rng.integers(1500, 5000); tt = np.arange(k) / SR; f = rng.uniform(260, 620); u[i:i + k] += (np.sin(TAU * f * (tt + 2.2 * tt ** 2)) * np.sin(np.pi * tt / tt[-1]) ** 2 * rng.uniform(.08, .35))[:, None]
    save("under", loopify(u, 1), .6)

def loops1():
    s = 4; x = bp(np.concatenate([nz(s + 1)]), 200, 1400); save("wind_rush", loopify(x * (1 + .3 * np.sin(TAU * .5 * T(s + 1))), 1), .6); t = T(3); f = 118 + 5 * np.sin(TAU * 3 * t) + 3 * np.sin(TAU * 7 * t); save("wingbuzz", loopify(lp(signal.sawtooth(TAU * np.cumsum(f) / SR) + .5 * signal.square(TAU * np.cumsum(f * 1.007) / SR), 2200), .5), .5)
    n = 26; w = np.stack([lp(nz(n), 420) * (1 + .5 * np.sin(TAU * T(n) / 13 + p)) for p in (0, 1.5)], 1) * 2.2
    def birds(x, k, lo, hi, vol):
        for _ in range(k):
            o = rng.uniform(0, n - 2); f = rng.uniform(lo, hi); m = rng.integers(2, 7); pan = rng.random(); g = rng.uniform(.2, 1) * vol; gap = rng.uniform(.09, .2); up = rng.uniform(.8, 1.35)
            for j in range(m): c = sweep(T(.08), f * rng.uniform(.95, 1.05), f * up) * np.sin(np.pi * T(.08) / .08) ** 2 * g; i = int((o + j * gap) * SR); e = min(len(x), i + len(c)); x[i:e, 0] += c[:e - i] * (1 - pan); x[i:e, 1] += c[:e - i] * pan
        return x
    def crickets(x, k, f0, vol):
        t = T(n)
        for _ in range(k): f = f0 * rng.uniform(.9, 1.12); r = rng.uniform(14, 26); p = rng.random(); g = np.clip(np.sin(TAU * r * t), 0, 1) ** 2 * (np.sin(TAU * rng.uniform(.25, .7) * t + rng.random() * 6) > rng.uniform(-.3, .5)); c = np.sin(TAU * f * t) * g * vol * rng.uniform(.3, 1); x[:, 0] += c * (1 - p); x[:, 1] += c * p
        return x
    save("amb_day", loopify(birds(w.copy(), 34, 2200, 5200, 1.1)), .55); save("amb_meadow", loopify(crickets(birds(w * .8, 16, 2600, 5600, .7), 7, 4300, .28)), .5)
    t = T(n); dr = sum(np.sin(TAU * f * t + 2 * np.sin(TAU * .07 * t + f)) for f in (55, 82.4, 110.3)) * .14; x = crickets(w * .7 + dr[:, None], 5, 2900, .2)
    for o in (4, 13, 20): c = np.concatenate([sweep(T(.35), 420, 390) * np.sin(np.pi * T(.35) / .35), np.zeros(8000), sweep(T(.7), 400, 360) * np.sin(np.pi * T(.7) / .7)]) * .5; i = int(o * SR); x[i:i + len(c), 0] += c; x[i:i + len(c), 1] += c * .6
    save("amb_dusk", loopify(x), .5); g = np.stack([lp(nz(n), 160), lp(nz(n), 160)], 1) * 5
    for _ in range(240): c = bp(nz(.05), 1500, 5000) * env(T(.05), .002, .008) * rng.uniform(.1, .6); i = rng.integers(0, len(g) - len(c)); g[i:i + len(c), rng.integers(2)] += c
    save("amb_nest", loopify(g), .55); a = np.stack([bp(nz(n), 350, 2600) * (1 + .3 * lp(nz(n), 3) / .02 * .02) for _ in range(2)], 1)
    for _ in range(500): f = rng.uniform(400, 1500); c = sweep(T(.05), f, f * 1.6) * env(T(.05), .005, .012) * rng.uniform(.2, 1); i = rng.integers(0, len(a) - len(c)); a[i:i + len(c), rng.integers(2)] += c
    save("amb_water", loopify(a), .5)

def note(f, s, kind):
    t = T(s)
    if kind == "pad": x = sum(np.sin(TAU * f * d * t + p) / h for h in (1,) for d, p in ((1, 0), (1.004, 1), (.996, 2), (2.002, .5))) + .35 * np.sin(TAU * f * 3 * t); return x * np.clip(t / (s * .35), 0, 1) * np.clip((s - t) / (s * .35), 0, 1) * .25
    if kind == "harp": return sum(np.sin(TAU * f * h * t) * np.exp(-t * (2.2 + h * 1.6)) / h ** 1.5 for h in range(1, 7)) * .5
    if kind == "flute": v = 1 + .004 * np.sin(TAU * 5 * t) * np.clip(t, 0, 1); return (np.sin(TAU * f * np.cumsum(v) / SR) + .18 * np.sin(TAU * 2 * f * np.cumsum(v) / SR) + .02 * bp(nz(s), f, f * 3)[:len(t)]) * np.clip(t / .09, 0, 1) * np.clip((s - t) / .25, 0, 1) * .34
    if kind == "bass": return (np.sin(TAU * f * t) + .3 * np.sin(TAU * 2 * f * t)) * env(t, .01, s * .5) * .6
    if kind == "drum": return sweep(t, f * 2.2, f, .3) * np.exp(-t * 9) + .12 * lp(nz(s), 900)[:len(t)] * np.exp(-t * 30)
    if kind == "str": return lp(signal.sawtooth(TAU * f * t) + signal.sawtooth(TAU * f * 1.006 * t), 1700) * np.clip(t / .04, 0, 1) * np.clip((s - t) / .06, 0, 1) * .16
M = lambda m: 440 * 2 ** ((m - 69) / 12)
def song(name, bpm, chords, scale, lead, arp, seed, bars=16, drums=False, str8=False):
    r = np.random.default_rng(seed); beat = 60 / bpm; bar = beat * 4; L = int((bars * bar) * SR); x = np.zeros((L, 2))
    def put(n, at, g, pan): i = int(at * SR) % L; idx = (np.arange(len(n)) + i) % L; np.add.at(x[:, 0], idx, n * g * (1 - pan)); np.add.at(x[:, 1], idx, n * g * pan)
    motif = [(0, 2), (2, 1), (3, 1), (4, 3), (7, 1)]; tune = r.integers(0, len(scale), 16)
    for b in range(bars):
        ch = chords[b % len(chords)]
        for i, m in enumerate(ch): put(note(M(m), bar * 1.5, "pad"), b * bar, .55, .3 + .15 * i)
        put(note(M(ch[0] - 12), bar, "bass"), b * bar, .5, .5)
        if arp:
            for k in range(8): put(note(M(ch[[0, 2, 1, 2, 3 % len(ch), 2, 1, 2][k]] + 12), beat * 2.4, "harp"), b * bar + k * beat / 2, arp * r.uniform(.6, 1), .35 + .3 * (k % 2))
        if lead and b % 4 != 3 or lead and b % 8 == 3:
            for j, (o, d) in enumerate(motif):
                if r.random() < .8: m = scale[tune[(j + (b % 4) * 5) % 16]]; put(note(M(m), beat * d * .62, "flute"), b * bar + o * beat / 2, lead, .55)
        if drums:
            for k, g in ((0, 1), (1.5, .6), (2, .85), (3, .5), (3.5, .7)): put(note(52, .6, "drum"), b * bar + k * beat, g * .9, .5)
            for k in range(8): put(bp(nz(.05), 5000, 11000) * env(T(.05), .001, .012), b * bar + k * beat / 2, .16, .6)
        if str8:
            for k in range(16): put(note(M(ch[0] + (12 if k % 4 == 3 else 0)), beat / 4 * .9, "str"), b * bar + k * beat / 4, .9 if k % 4 == 0 else .55, .4)
    ir = nz(3.0) * np.exp(-T(3.0) * 1.8); ir = lp(ir, 4200); w = np.stack([signal.fftconvolve(np.concatenate([x[-len(ir):, c], x[:, c]]), ir)[len(ir):len(ir) + L] for c in (0, 1)], 1); save(name, x + w / np.abs(w).max() * np.abs(x).max() * .4, .7)
S = {"mus_title": (62, [[57, 60, 64, 71], [53, 57, 60, 64], [48, 55, 64, 67], [55, 59, 62, 69]], [72, 74, 76, 79, 81, 83], .5, .32, 1), "mus_forest": (70, [[48, 55, 64, 71], [45, 52, 60, 67], [53, 57, 64, 69], [55, 59, 62, 69]], [67, 69, 72, 74, 76, 79], .34, .34, 2), "mus_meadow": (84, [[50, 57, 62, 66], [55, 59, 62, 69], [52, 59, 64, 67], [57, 61, 64, 69]], [74, 76, 78, 81, 83, 86], .4, .42, 3), "mus_dusk": (54, [[45, 52, 59, 60], [41, 48, 56, 60], [43, 50, 58, 62], [40, 47, 55, 59]], [64, 67, 69, 71, 72, 76], .22, .16, 4)}
def music(n):
    if n == "mus_battle": song(n, 126, [[38, 45, 53, 57], [38, 45, 53, 57], [34, 41, 50, 53], [36, 43, 52, 55]], [62, 65, 67, 69, 72], .22, 0, 5, 16, True, True)
    else: b, c, s, l, a, sd = S[n]; song(n, b, c, s, l, a, sd)
def run(j): return globals()[j[0]](*j[1:])
if __name__ == "__main__":
    with ProcessPoolExecutor(7) as ex: list(ex.map(run, [("effects",), ("loops1",)] + [("music", n) for n in list(S) + ["mus_battle"]]))
    fs = list(OUT.glob("*.ogg")); print(len(fs), "sounds", sum(f.stat().st_size for f in fs) // 1000, "KB")
    for f in fs: d, _ = sf.read(f); assert np.isfinite(d).all() and np.abs(d).max() > .1, f
