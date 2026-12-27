"""Living plants made for this game: glowing twilight flora, giant leaves, vines, lake life, tree limbs and things you can build.
Vertex data: COLOR.rgb colour, COLOR.a light through it, UV.x = how far it bends, UV.y = place in the glow gradient, UV2.x roughness, UV2.y glow."""
import numpy as np
from meshkit import *
from build_props import OUT, mix, sstep, lathe
from build_patches import read
pi = np.pi; R = np.random.default_rng(21)

def ribbon(path, width, n=5, curl=.25, side=None, color=(.2, .5, .2), flex=1., glow=0., rough=.45, back=.9, ruffle=0., keep_uv=False):
    p = np.asarray(path, float); K = len(p); t = np.linspace(0, 1, K); T = np.gradient(p, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
    s = np.cross(T, (0, 1, 0)) if side is None else np.broadcast_to(side, p.shape).astype(float); s = s - T * (s * T).sum(1, keepdims=True); s /= np.linalg.norm(s, axis=1, keepdims=True) + 1e-9; N = np.cross(s, T)
    w = np.linspace(-1, 1, n); W = np.broadcast_to(np.asarray(width(t) if callable(width) else width, float), (K,))[:, None]
    P = p[:, None] + s[:, None] * (W * w)[..., None] + N[:, None] * (W * (curl * w ** 2 + ruffle * np.abs(w) ** 3 * np.sin(t[:, None] * 34 + w * 1.5)))[..., None]
    i = (np.arange(K - 1)[:, None] * n + np.arange(n - 1)[None]).ravel(); F = np.vstack([np.stack([i, i + n, i + 1], 1), np.stack([i + 1, i + n, i + n + 1], 1)])
    m = Mesh(P.reshape(-1, 3), F); tt = np.repeat(t, n); ww = np.tile(np.abs(w), K); m.C[:, :3] = color(tt, ww) if callable(color) else color; m.C[:, 3] = back
    m.UV[:, 0] = flex * tt if not callable(flex) else flex(tt); m.UV[:, 1] = tt; m.UV2[:, 0] = rough; m.UV2[:, 1] = glow(tt, ww) if callable(glow) else glow; return m
def dress(m, flex=0., pos=0., glow=0., rough=.5, back=.3): m.UV[:, 0] = flex; m.UV[:, 1] = pos; m.UV2[:, 0] = rough; m.UV2[:, 1] = glow; m.C[:, 3] = back; return m
def stalk(pts, r, n=8, smooth=16, color=(.2, .35, .2), f0=0., f1=1., glow=0., back=.3): m = loft(pts, r, n, color=color, smooth=smooth); y = m.UV[:, 1].copy(); return dress(m, f0 + (f1 - f0) * y, y, glow, .5, back)
def arc(h, lean, a, k=20, droop=0.): t = np.linspace(0, 1, k); x = lean * t ** 1.8; return np.stack([np.cos(a) * x, h * (t - droop * t ** 4), np.sin(a) * x], 1)

def curlfan(h, seed, turns=1.9):  # a spiral fan
    k = 96; t = np.linspace(0, 1, k); a = t * turns * 2 * pi + seed; r = .25 + h * .42 * t ** 1.15; p = np.stack([np.cos(a) * r, h * (.12 + .78 * t ** .62), np.sin(a) * r], 1)
    up = np.stack([np.cos(a) * .75, np.full(k, .8), np.sin(a) * .75], 1)
    col = lambda q, w: mix((.22, .03, .16), (.62, .16, .3), q) * (.72 + .28 * np.cos(w * 9 + q * 60) ** 2)[:, None]
    m = ribbon(p, lambda q: h * (.07 + .2 * q) * np.minimum(1, (1 - q) * 14 + .15), 9, .3, up, col, lambda q: .25 + .75 * q, lambda q, w: .10 + .9 * sstep(.8, 1, w) + .55 * (np.abs(np.sin(q * 150)) > .93) * w, .35, 1., .05)
    return m + stalk([(0, 0, 0), (.1, h * .1, 0), (.25, h * .16, 0)], [h * .05, h * .035, h * .03], 10, color=(.2, .07, .14))
def lantern(h, seed, n=6):  # tall stalks with hanging bells
    m = Mesh(); r0 = np.random.default_rng(seed)
    for i in range(n):
        a = i * 2.4 + seed; H = h * r0.uniform(.6, 1); L = H * r0.uniform(.3, .5); t = np.linspace(0, 1, 26); p = np.stack([np.cos(a) * L * t ** 2, H * np.sin(t * 2.25) / .98, np.sin(a) * L * t ** 2], 1)
        m = m + stalk(p, np.linspace(h * .017, h * .006, 26), 7, None, (.07, .2, .16), 0, .9, .12)
        for j, q in enumerate((.62, .74, .86, .99)):
            c = p[int(q * 25)]; s = h * .055 * (1.25 - .16 * j); prof = np.array([(.06, 0), (.34, -.16), (.5, -.6), (.56, -1.1), (.9, -1.55), (.78, -1.5), (.5, -1.05), (.3, -.3)]) * s; b = lathe(prof[::-1], 12, lambda t, th: 1 + .1 * (1 - t) * np.cos(6 * th))
            v = -b.P[:, 1] / (1.55 * s); b.color(mix((.1, .16, .4), (.5, .4, .9), v)); b = dress(b, .85, .2 + .6 * v, .35 + 1.1 * v, .3, 1.); st = blob((0, -s * 1.1, 0), (s * .16, s * .5, s * .16), 5, (.9, .9, 1.), axis="y"); m = m + (b + dress(st, .85, 1., 2.6, .3, 1.)).xf(c)
    for i in range(5): a = i * 1.3 + seed; m = m + ribbon(arc(h * .28, h * .26, a, 12, .25), lambda q: h * .035 * np.sin(q * pi) ** .7 + .01, 3, .3, None, lambda q, w: mix((.04, .13, .1), (.1, .3, .2), q), .5, lambda q, w: .3 * (w < .2))
    return m
def orbs(h, seed, n=9):
    m = Mesh(); r0 = np.random.default_rng(seed)
    for i in range(n):
        a = i * 2.4; H = h * r0.uniform(.35, 1); L = h * r0.uniform(.1, .42); s = h * r0.uniform(.07, .13); e = (np.cos(a) * L, H, np.sin(a) * L); m = m + stalk([(0, 0, 0), (e[0] * .35, H * .6, e[2] * .35), e], [h * .014, h * .01, h * .008], 6, 10, (.1, .22, .12), 0, .8, .1)
        b = blob((0, 0, 0), (s, s * 1.12, s), 12, axis="y"); q = b.P[:, 1] / s; b.color(mix((.08, .3, .22), (.35, .85, .6), .5 + .5 * q)); m = m + dress(b, .8, .3 + .35 * (1 + q) / 1.4, .45 + .5 * (np.sin(b.P[:, 0] / s * 9) * np.sin(b.P[:, 2] / s * 9) > .35), .12, 1.).xf(e)
        c = lathe(np.array([(.1, 1.3), (.55, .75), (.95, .2)]) * s, 5 * 4, lambda t, th: 1 + .25 * t * np.cos(5 * th)); m = m + dress(c.color((.1, .3, .1)), .8, .1, .05, .5, .6).xf((e[0], e[1] - s * .1, e[2]))
    return m
def heart(L, seed, k=26, n=17):  # one giant leaf, lying along +X, with raised veins
    t = np.linspace(0, 1, k); w = np.linspace(-1, 1, n); half = L * .47 * np.maximum(np.sin(np.clip(t * 1.02 + .02, 0, 1) ** .62 * pi), 0) ** .72; x = L * (t[:, None] - .2 * np.abs(w) ** 2 * (1 - t[:, None]) ** 3); z = half[:, None] * w
    vein = np.abs(((t[:, None] * 9 - np.abs(w) * 2.6) % 1) - .5) * 2; mid = np.abs(w) < .07; y = L * (.10 * np.abs(w) ** 1.5 - .3 * t[:, None] ** 2.2 + .02 * np.sin(t[:, None] * 17 + w * 3)) + L * .012 * vein ** 6 - L * .02 * mid
    i = (np.arange(k - 1)[:, None] * n + np.arange(n - 1)[None]).ravel(); m = Mesh(np.stack([x, y, z], -1).reshape(-1, 3), np.vstack([np.stack([i, i + 1, i + n], 1), np.stack([i + 1, i + n + 1, i + n], 1)]))
    v = np.maximum(vein ** 10, mid * 1.).ravel(); m.C[:, :3] = mix((.045, .15, .035), (.22, .4, .12), v) * (1 + .3 * noise3(m.P / L * 3, seed)[:, None]); m.C[:, 3] = 1; m.UV[:, 1] = np.repeat(t, n); m.UV2[:, 0] = .26; m.UV2[:, 1] = v * .55; return m
def broadleaf(h, seed, n=6):
    m = Mesh(); r0 = np.random.default_rng(seed)
    for i in range(n):
        a = i * 2 * pi / n + r0.uniform(-.3, .3); H = h * r0.uniform(.5, 1); L = H * r0.uniform(.25, .5); p = arc(H, L, a, 14); m = m + stalk(p, np.linspace(h * .02, h * .01, 14), 8, None, (.12, .24, .08), 0, .45)
        l = heart(h * r0.uniform(.42, .62), seed + i).xf(rot=(0, 0, r0.uniform(-.55, -.1))).xf(rot=(0, -a, 0)); l.UV[:, 0] = .45 + .55 * l.UV[:, 1]; m = m + l.xf(p[-1])
    return m
def fiddle(h, seed, n=5):
    m = Mesh(); r0 = np.random.default_rng(seed)
    for i in range(n):
        a = i * 2 * pi / n + r0.uniform(-.4, .4); H = h * r0.uniform(.55, 1); L = H * .22; k = 60; t = np.linspace(0, 1, k); s = np.clip((t - .5) / .5, 0, 1); th = s * 2 * pi * 1.7; rr = H * .13 * (1 - s) ** .85; y = np.where(t < .5, H * .8 * t * 2, H * .8 + np.sin(th) * rr); x = np.where(t < .5, L * (t * 2) ** 2, L + H * .13 - np.cos(th) * rr)
        p = np.stack([np.cos(a) * x, y, np.sin(a) * x], 1); m = m + stalk(p, np.linspace(h * .02, h * .007, k), 7, None, (.1, .24, .1), 0, 1, .06)
        for j in range(6, k - 2, 2):
            c = p[j]; tn = p[j + 1] - p[j - 1]; tn /= np.linalg.norm(tn); s0 = np.cross(tn, (0, 1, .01)); s0 /= np.linalg.norm(s0); l = h * .1 * (1 - j / k) ** .8 * min(1, j / 14)
            for e in (-1, 1): q = np.linspace(0, 1, 5)[:, None]; lf = ribbon(c + s0 * e * l * q + tn * l * .35 * q ** 2, lambda v: l * .2 * np.sin(v * pi * .9 + .25), 3, .2, None, lambda v, w: mix((.05, .17, .07), (.16, .38, .12), v), 0, lambda v, w: 1.7 * (v > .8)); lf.UV[:, 0] = j / k; lf.UV[:, 1] = j / k; m = m + lf
    return m
def starflower(h, seed, n=9):
    m = Mesh()
    for ring, (cnt, r, up) in enumerate(((n, 1., .25), (n - 2, .72, .6), (6, .42, 1.))):
        for i in range(cnt):
            a = i * 2 * pi / cnt + ring * .4; t = np.linspace(0, 1, 12); x = h * r * t; p = np.stack([np.cos(a) * x, h * (.06 + up * .5 * np.sin(t * pi * .62)), np.sin(a) * x], 1); m = m + ribbon(p, lambda q: h * r * .2 * np.sin(q ** .8 * pi * .97) + .005, 5, .35, None, lambda q, w: mix((.3, .04, .3), (.75, .3, .7), q), lambda q: q, lambda q, w: .25 + 1.2 * sstep(.86, 1, w) + .5 * (w < .1), .3, 1.)
    c = blob((0, h * .2, 0), (h * .12, h * .16, h * .12), 14, (1, .8, .4), axis="y"); return m + dress(c, .1, 1., 2.6, .4, 1.)
def vine(L, seed, n=3, leaves=26):
    m = Mesh(); r0 = np.random.default_rng(seed)
    for i in range(n):
        l = L * r0.uniform(.55, 1); k = 40; t = np.linspace(0, 1, k); o = r0.normal(0, 1.4, 2); p = np.stack([o[0] + .7 * np.sin(t * 9 + i) * t + o[0] * t, -l * t, o[1] + .7 * np.cos(t * 8 + i * 2) * t], 1); m = m + stalk(p, np.linspace(.16, .05, k), 5, None, (.08, .16, .06), 0, 1, .05)
        for j in range(leaves):
            q = r0.uniform(.04, 1); c = p[int(q * (k - 1))]; a = r0.uniform(0, 6.28); s = r0.uniform(.5, 1.1); u = np.linspace(0, 1, 5)[:, None]; d = np.array([np.cos(a), -.7, np.sin(a)]); lf = ribbon(c + d * s * 1.6 * u, lambda v: s * .42 * np.sin(v * pi * .95 + .1), 3, .3, None, lambda v, w: mix((.05, .16, .05), (.17, .34, .1), v), 0, lambda v, w: .5 * (w < .2)); lf.UV[:, 0] = q; lf.UV[:, 1] = q; m = m + lf
        for j in range(9): q = (j + 1) / 9.; c = p[int(q * (k - 1))]; b = blob((0, -.3, 0), (.17 + .1 * q, .32 + .16 * q, .17 + .1 * q), 8, (.4, .7, .9), axis="y"); m = m + dress(b, q, q, 2.2, .2, 1.).xf(c)
    return m
def tuft(h, n, seed, w=.03, tip=1.8, spread=.5, col=((.03, .13, .09), (.12, .4, .3)), k=9, c=3):
    m = Mesh(); r0 = np.random.default_rng(seed)
    for i in range(n): a = r0.uniform(0, 6.28); H = h * r0.uniform(.45, 1); o = r0.normal(0, h * .13, 2); b = ribbon(arc(H, H * r0.uniform(.1, spread), a, k, .12) + (o[0], 0, o[1]), lambda q: h * w * (1 - q ** 2.2) + .004, c, .25, None, lambda q, v: mix(*col, q), lambda q: q, lambda q, v: tip * sstep(.72, 1, q)); m = m + b
    return m
def kelp(h, seed, n=7):
    m = Mesh(); r0 = np.random.default_rng(seed)
    for i in range(n):
        a = r0.uniform(0, 6.28); H = h * r0.uniform(.5, 1); o = r0.normal(0, 1.1, 2); t = np.linspace(0, 1, 34); p = np.stack([o[0] + np.sin(t * 6 + i) * .6 * t, H * t, o[1] + np.cos(t * 5 + i) * .6 * t], 1)
        m = m + ribbon(p, lambda q: .62 * np.sin(np.clip(q * .95 + .05, 0, 1) * pi) ** .5 + .03, 5, .15, (np.cos(a), 0, np.sin(a)), lambda q, w: mix((.05, .12, .03), (.3, .4, .08), q) * (.8 + .3 * np.cos(w * 12))[:, None], lambda q: q, lambda q, w: .5 * (w < .1) + .25 * (np.abs(np.sin(q * 40)) > .97), .3, 1., .22)
        for j in range(3): c = p[8 + j * 8]; m = m + dress(blob((0, 0, 0), (.26, .4, .26), 8, (.45, .5, .12), axis="y"), (8 + j * 8) / 34, .7, .9, .2, 1.).xf(c)
    return m
def seafan(h, seed):
    m = Mesh(); r0 = np.random.default_rng(seed)
    def br(p, a, l, r, d):
        nonlocal m; e = p + l * np.array([np.sin(a), np.cos(a), r0.normal(0, .08)]); mid = (p + e) / 2 + (0, 0, r0.normal(0, .05)); s = stalk([p, mid, e], [r, r * .85, r * .7], 6, 6, mix((.35, .05, .2), (.9, .35, .25), d / 5.), 0, 0, .25 + .3 * d); s.UV[:, 0] = np.clip(s.P[:, 1] / h, 0, 1); s.UV[:, 1] = d / 5.; m = m + s
        if d < 5: [br(e, a + q + r0.normal(0, .1), l * r0.uniform(.68, .86), r * .7, d + 1) for q in ((-.42, .42) if r0.random() < .8 else (0.,))]
        else: m = m + dress(blob((0, 0, 0), (r * 2.4,) * 3, 6, (1, .7, .5)), 1, 1, 2., .3, 1.).xf(e)
    br(np.zeros(3), 0., h * .27, h * .028, 0); return m
def anemone(h, seed, n=34):
    b = lathe(np.array([(0, .42), (.3, .42), (.38, .36), (.34, .15), (.45, 0)])[::-1] * h, 24); b = dress(b.color((.4, .1, .25)), 0, 0, .1, .4, .6); r0 = np.random.default_rng(seed)
    for i in range(n): a = i * 2.4; q = np.sqrt((i + .5) / n); H = h * r0.uniform(.5, .75); s = arc(H, h * .6 * q, a, 9) + (np.cos(a) * h * .3 * q, h * .38, np.sin(a) * h * .3 * q); t = stalk(s, np.linspace(h * .035, h * .022, 9), 6, None, (.75, .35, .5), .15, 1, .3, 1.); e = dress(blob((0, 0, 0), (h * .04,) * 3, 7, (1, .8, .9)), 1, 1, 2.4, .3, 1.); b = b + t + e.xf(s[-1])
    return b
def fish(L, body, belly, seed):  # swims towards -Z
    b = loft([(0, 0, -.5), (0, .01, -.42), (0, .02, -.2), (0, .02, .05), (0, .01, .28), (0, 0, .42)], np.array([(.01, .012), (.055, .07), (.085, .13), (.078, .12), (.035, .055), (.012, .03)]), 18, smooth=26); q = b.P[:, 1]; sc = .5 + .5 * np.sin(b.P[:, 2] * 150) * np.sin(q * 150); b.C[:, :3] = mix(belly, body, sstep(-.05, .06, q)) * (.75 + .4 * sc)[:, None]
    fin = lambda p, w, side: ribbon(p, w, 5, .0, side, lambda t, v: mix(np.array(body) * .8, (.9, .5, .25), t), 0, .1, .3, 1.)
    b = dress(b, 0, .5, 0, .18, .2); e = sum((dress(blob((s * .055, .03, -.4), (.014, .018, .018), 10, (.01, .01, .01)), 0, 0, 0, .05, 0.) for s in (-1, 1)), Mesh())
    b = b + e + fin([(0, 0, .38), (0, .06, .5), (0, .16, .64)], lambda t: .05 + .03 * t, (0, 1, .6)) + fin([(0, 0, .38), (0, -.06, .5), (0, -.16, .64)], lambda t: .05 + .03 * t, (0, 1, -.6)) + fin([(0, .12, -.08), (0, .2, .02), (0, .25, .14)], lambda t: .07 * (1 - t * .5), (0, 0, 1)) + fin([(.06, -.02, -.2), (.15, -.05, -.12), (.2, -.07, -.02)], lambda t: .04, (0, 0, 1)) + fin([(-.06, -.02, -.2), (-.15, -.05, -.12), (-.2, -.07, -.02)], lambda t: .04, (0, 0, 1)); b.P *= L; return b
def drifter(s):  # a floating, glowing seed
    m = lathe(np.array([(0, .55), (.3, .5), (.46, .3), (.5, .12), (.44, .1), (.25, .34), (0, .4)])[::-1] * s, 24, lambda t, th: 1 + .06 * np.cos(8 * th)); m = dress(m.color((.8, .95, 1.)), 0, .3, 1.1, .2, 1.)
    for i in range(16): a = i * 2 * pi / 16; q = i % 2; m = m + stalk([(np.cos(a) * .4 * s, .1 * s, np.sin(a) * .4 * s), (np.cos(a) * .5 * s, -.45 * s, np.sin(a) * .5 * s), (np.cos(a) * (.25 + .4 * q) * s, -(1.1 + .5 * q) * s, np.sin(a) * (.25 + .4 * q) * s)], [.016 * s, .011 * s, .004 * s], 4, 10, (.7, .9, 1.), .2, 1, 1.1, 1.)
    return m

def limb(L, r, seed):  # huge side branch along -Z, starts inside the trunk; bark UVs and moss like the trunks
    r0 = np.random.default_rng(seed); tips = []
    def b(p, r1, r2, n, moss):
        k = len(p) * 6; m = loft(p, np.linspace(r1, r2, len(p)), n, smooth=k, shape=lambda t, a: 1 + .07 * np.sin(a * 5 + t * 9) + .05 * np.sin(a * 3 - t * 15)); ln = np.linalg.norm(np.diff(np.asarray(p), axis=0), axis=1).sum(); m.UV = np.stack([m.UV[:, 0] * max(1, round(r1 * .55)), m.UV[:, 1] * ln / 14], 1); N = m.normals(); m.C[:, :3] = 0; m.C[:, 0] = np.clip(N[:, 1] * moss + .15, 0, 1); m.C[:, 3] = 1; return m
    main = np.array([(0, -2, 9), (0, 0, 0), (r0.normal(0, 2), 2, -L * .3), (r0.normal(0, 4), 3, -L * .6), (r0.normal(0, 5), 7, -L * .85), (r0.normal(0, 6), 12, -L)]); m = b(main, r, r * .28, 28, 1.); c = catmull(main, 60)
    for i, q in enumerate((.42, .55, .66, .76, .85, .93)):
        o = c[int(q * 59)]; e = (-1) ** i; l = L * r0.uniform(.28, .42) * (1.25 - q * .5); p = [o, o + (e * l * .35, 2 + l * .1, -l * .2), o + (e * l * .7, 3 + l * .22, -l * .45), o + (e * l, 2 + l * .28, -l * .75)]; m = m + b(p, r * .34 * (1.2 - q * .6), r * .07, 14, .8); tips += list(catmull(p, 9)[3:])
    return m, np.array(tips + list(c[44:])), c
def leafage(tips, seed, per=8, scale=(.75, 1.35)):  # bent leaf cards cut from the periwinkle scan
    m = Mesh(); r0 = np.random.default_rng(seed); src = []
    for x0, y0, x1, y1, sx, sy, tx, ty, L in ((646, 1630, 1254, 1986, 662, 1966, 1240, 1650, 9), (1240, 1630, 1794, 1990, 1252, 1970, 1780, 1650, 9), (1200, 130, 1540, 300, 1212, 178, 1530, 235, 7), (420, 240, 756, 408, 432, 300, 748, 340, 7)):  # box, stem and tip of a green leaf
        d = np.array([tx - sx, ty - sy], float); l = np.linalg.norm(d); d /= l
        for bend in (.3, -.45):
            u, v = np.meshgrid(np.linspace(x0, x1, 4), np.linspace(y0, y1, 4)); q = np.stack([u - sx, v - sy], -1); al = (q @ d) / l; ac = (q @ np.array([-d[1], d[0]])) / l; y = np.abs(ac) * L * .45 - bend * L * np.maximum(al, 0) ** 2
            i = (np.arange(3)[:, None] * 4 + np.arange(3)[None]).ravel(); src.append(Mesh(np.stack([ac * L, y, al * L], -1).reshape(-1, 3), np.vstack([np.stack([i, i + 4, i + 1], 1), np.stack([i + 1, i + 4, i + 5], 1)]), UV=np.stack([u, v], -1).reshape(-1, 2) / 2048))
    for t in tips:
        for _ in range(per): m = m + src[r0.integers(len(src))].xf(t + r0.normal(0, 2.6, 3) + (0, .5, 0), r0.uniform(*scale), (r0.normal(-.3, .5), r0.uniform(0, 6.28), r0.normal(0, .5)))
    return m
def nestbowl(r):
    m = Mesh(); r0 = np.random.default_rng(9)
    for i in range(150):
        a = r0.uniform(0, 6.28); q = r0.uniform(.5, 1.05); s = r0.uniform(.5, 1.1); y = r * (.06 + .34 * max(q - .45, 0) ** 1.2) + r0.normal(0, .15); p = [(np.cos(a + d) * r * q, y + r0.normal(0, .12), np.sin(a + d) * r * q) for d in np.linspace(0, s, 5)]; m = m + loft(p, [.12, .16, .16, .14, .07], 6, color=mix((.16, .1, .05), (.42, .31, .17), r0.random()), smooth=9)
    f = lathe([(0, .5), (r * .8, .55), (r * .9, .2), (0, 0)][::-1], 40); f.P[:, 1] += .15 * noise3(f.P * .5, 3); m = m + f.color(lambda p: mix((.16, .15, .05), (.36, .33, .14), .5 + noise3(p * .7, 5))); return m.tag(rough=.9, coat=.2)

def build_things():  # what you can make from cut plants, and lake treasure
    P = {}; g = ((.05, .17, .04), (.25, .42, .12))
    P["i_stem"] = sum((loft([(x, .15 + y, -1.1), (x * .8, .2 + y, 0), (x, .15 + y, 1.1)], [.13, .15, .12], 9, color=mix(*g, .4 + .2 * i), smooth=8) for i, (x, y) in enumerate(((-.22, 0), (.12, .02), (-.05, .24)))), Mesh()).tag(rough=.5, coat=.4) + tube([(-.42, .2, 0), (0, .55, 0), (.34, .2, 0), (0, .0, 0), (-.42, .2, 0)], .045, 6, 16, (.7, .62, .4)).tag(rough=.9)
    lf = heart(2.3, 3).xf((-1.1, .35, 0)); lf.UV[:] = 0; lf.UV2[:, 1] = 0; P["i_bigleaf"] = lf.tag(rough=.35, coat=.5)
    P["i_petal"] = sum((ribbon([(0, .1, 0), (np.cos(a) * .5, .42, np.sin(a) * .5), (np.cos(a), .3, np.sin(a))], lambda t: .32 * np.sin(t * pi * .9 + .2), 5, .4, None, lambda t, w: mix((.75, .2, .5), (1, .75, .35), t)) for a in np.arange(5) * 1.257), Mesh()).tag(rough=.4, coat=.8, glow=.1); P["i_petal"].UV[:] = 0
    P["i_glowsap"] = blob((0, .5, 0), (.42, .55, .42), 20, (.25, .9, .8), axis="y").tag(rough=.05, coat=1, glow=.9)
    P["i_pearl"] = blob((0, .5, 0), (.5, .5, .5), 26, (.92, .88, .9)).tag(rough=.08, coat=1, glow=.12)
    up, lo = [lathe([(0, .5 * s), (1.1, .46 * s), (1.9, .2 * s), (2.2, 0), (1.85, .1 * s), (1.0, .32 * s), (0, .36 * s)], 44, lambda t, th: 1 + .06 * np.abs(np.sin(th * 9))).color(lambda p: mix((.35, .25, .3), (.85, .78, .72), .5 + .5 * np.sin(np.hypot(p[:, 0], p[:, 2]) * 11))) for s in (1.6, -1.2)]
    P["clam"] = (lo.xf((0, .5, 0)) + up.xf((0, 0, -1.9)).xf(rot=(-.75, 0, 0)).xf((0, .55, 1.9))).tag(rough=.35, coat=.9)
    t = Mesh()  # leaf tent
    for s in (-1, 1): l = heart(9.5, 5 + s).xf(rot=(0, 0, 0)); l.P = np.stack([s * (l.P[:, 2] * .5 + 2.4) , 5.4 - np.abs(l.P[:, 2] * .5 + 2.4) * 1.08 + l.P[:, 1] * .3, l.P[:, 0] - 4.6], 1); l.UV[:] = 0; l.UV2[:, 1] = 0; t = t + l.tag(rough=.4, coat=.7)
    for z in (-3.4, 3.4): t = t + sum((loft([(s * 4.4, -.4, z), (s * 2, 3.1, z), (-s * .5, 6.2, z)], [.2, .17, .1], 9, color=(.3, .36, .14), smooth=8).tag(rough=.6) for s in (-1, 1)), Mesh())
    t = t + loft([(0, 5.45, -4.8), (0, 5.5, 0), (0, 5.45, 4.8)], [.15, .17, .13], 9, color=(.33, .38, .15), smooth=8).tag(rough=.6); bed = blob((0, .25, .6), (1.7, .4, 3.1), 20, (.3, .42, .12)); bed.P += .12 * noise3(bed.P * 1.5, 2)[:, None]; P["tent"] = t + bed.tag(rough=.9, coat=.4)
    hull = lathe([(0, 0), (1.6, .12), (2.9, .9), (3.4, 2.2), (3.2, 2.25), (2.7, 1.1), (1.5, .45), (0, .35)], 60, lambda t, th: 1 + .03 * np.sin(th * 13 + t * 9)); hull.P[:, 2] *= 1.42; hull.P[:, 1] += .02 * hull.P[:, 2] ** 2; hull.color(lambda p: mix((.2, .11, .05), (.55, .37, .19), .5 + 1.1 * noise3(p * np.array([1.4, .7, 1.4]), 6))).tag(rough=.65, coat=.2)
    sail = heart(6.2, 8); sail.P = np.stack([sail.P[:, 1] * 1.2, sail.P[:, 0] + 5.0, sail.P[:, 2] - .3], 1); sail.UV[:] = 0; sail.C[:, :3] *= 1.7; sail.UV2[:, 1] = 0; P["boat"] = hull + loft([(0, .3, -.4), (0, 4, -.45), (0, 11.6, -.3)], [.17, .14, .07], 9, color=(.35, .3, .15), smooth=10).tag(rough=.7) + sail.tag(rough=.4, coat=.8) + tube([(-3, 1.5, .9), (0, 1.35, .9), (3, 1.5, .9)], .22, 10, color=(.45, .33, .17)).tag(rough=.8)
    st = loft([(0, -.5, 0), (.1, 1.7, 0), (.5, 3.2, 0), (1.3, 3.7, 0)], [.17, .14, .1, .06], 9, color=(.3, .32, .14), smooth=14).tag(rough=.7); P["lamp"] = st + tube([(1.3, 3.7, 0), (1.32, 3.3, 0)], .025, 6, color=(.8, .7, .5)).tag(rough=.9) + blob((1.32, 2.85, 0), (.42, .5, .42), 18, (.3, .95, .85), axis="y").tag(rough=.1, coat=1, glow=1.4)
    lad = Mesh()
    for s in (-1, 1): lad = lad + loft([(s * .8, 0, 0), (s * .85, 5, .15), (s * .8, 10, 0), (s * .82, 15, .1), (s * .8, 20, 0)], [.13] * 5, 7, color=(.62, .54, .33), smooth=40).tag(rough=.9)
    P["ladder"] = lad + sum((tube([(-1.05, .7 + i * 1.05, .08), (1.05, .7 + i * 1.05, .08)], .11, 8, color=mix(*g, .5 + .3 * (i % 3))) for i in range(19)), Mesh()).tag(rough=.5, coat=.3); P["podium"] = nestbowl(9); return P

if __name__ == "__main__":
    P = {}
    for i, (h, s) in enumerate(((7.5, 0), (4.6, 2.1), (10.5, 4.))): P[f"curlfan_{'abc'[i]}"] = curlfan(h, s)
    for i, (h, s) in enumerate(((13, 1), (8.5, 5))): P[f"lanternbell_{'ab'[i]}"] = lantern(h, s)
    for i, (h, s) in enumerate(((5, 2), (3.2, 7))): P[f"orbs_{'ab'[i]}"] = orbs(h, s)
    for i, (h, s) in enumerate(((17, 1), (11, 4), (23, 9))): P[f"broadleaf_{'abc'[i]}"] = broadleaf(h, s)
    for i, (h, s) in enumerate(((13, 3), (8, 6))): P[f"fiddle_{'ab'[i]}"] = fiddle(h, s)
    P["starflower_a"] = starflower(3.2, 1); P["starflower_b"] = starflower(2.1, 2, 7); P["vine_a"] = vine(70, 1); P["vine_b"] = vine(42, 2, 4); P["vine_c"] = vine(24, 3, 5, 18)
    P["glowtuft_a"] = tuft(3.4, 16, 1); P["glowtuft_b"] = tuft(2.0, 18, 2); P["lightmoss"] = sum((tuft(.62, 6, i, .05, 3., .7, k=4, c=2).xf((1.6 * np.sqrt((i + .5) / 26) * np.cos(i * 2.4), 0, 1.6 * np.sqrt((i + .5) / 26) * np.sin(i * 2.4))) for i in range(26)), Mesh())
    P["kelp_a"] = kelp(24, 1); P["kelp_b"] = kelp(14, 2, 6); P["seafan_a"] = seafan(9, 1); P["seafan_b"] = seafan(6, 4); P["anemone_a"] = anemone(2.6, 1); P["anemone_b"] = anemone(4.2, 3, 44); P["seagrass_a"] = tuft(5.5, 22, 3, .03, .5, .35, ((.03, .12, .05), (.2, .45, .16))); P["seagrass_b"] = tuft(3.2, 24, 4, .035, .5, .4, ((.03, .12, .05), (.22, .42, .12)))
    P["fish_a"] = fish(2.6, (.12, .3, .34), (.8, .85, .8), 1); P["fish_b"] = fish(1.5, (.75, .25, .08), (.95, .75, .5), 2); P["fish_c"] = fish(5.5, (.18, .2, .08), (.75, .7, .45), 3); P["drifter"] = drifter(1.)
    lines = {}
    for k, (L, r, s) in zip("ab", ((78, 6.2, 1), (60, 5.2, 5))): P["limb_" + k], tips, c = limb(L, r, s); P["limbleaf_" + k] = leafage(tips, s); lines["limb_" + k] = [[round(float(v), 2) for v in (*p, r * (1 - .72 * i / 59))] for i, p in enumerate(c)]
    P["lilystem"] = stalk([(0, 0, 0), (.6, .3, .3), (-.4, .7, -.2), (0, 1, 0)], [.22, .18, .16, .2], 8, 20, (.32, .2, .1), 0, 0, .12)
    (OUT.parent / "world" / "limbs.json").write_text(__import__("json").dumps(lines))
    P |= build_things()
    for k, m in P.items(): assert np.isfinite(m.P).all() and np.isfinite(m.C).all() and len(m.F), k
    write_glb(OUT / "flora.glb", P); print({k: len(m.F) for k, m in P.items()})
