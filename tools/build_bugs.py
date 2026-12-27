"""All insects. UV.x = moving part (1-8 legs, 9/10 fore wings, 11/12 hind wings or wing cases, 13/14 jaws or claws, 15/17 antennae, 16 head), UV2 = roughness, glow; COLOR.a = shine."""
import json
from pathlib import Path
import numpy as np
from meshkit import *
OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "models"; pi = np.pi
out, piv = {}, {}
def mix(a, b, t): t = np.clip(np.asarray(t), 0, 1)[..., None]; return np.asarray(a) * (1 - t) + np.asarray(b) * t
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def speck(c, f=6, k=.3, seed=1): return lambda p: np.asarray(c) * (1 + k * noise3(p * f, seed)[:, None])

class Bug:
    def __init__(s, name): s.n, s.m, s.w, s.p, s.knee, s.far = name, Mesh(), Mesh(), {}, [], []
    def add(s, *ms):
        for m in ms: s.m = s.m + m
        return s
    def pair(s, part, pivot, m, wing=False):  # m modelled on the right (+X), mirrored to the left
        for k, q, x in ((0, m, 1), (1, m.mirror(), -1)):
            n = part + k * (2 if part == 15 else 1); q = q.copy(); q.UV[:, 0] = n; s.p[n] = [pivot[0] * x, pivot[1], pivot[2]]
            if wing: s.w = s.w + q
            else: s.m = s.m + q
        return s
    def legs(s, specs, r, c, hair=0, hl=.12, hc=(.2, .12, .06), rough=.35, coat=.6):
        for i, (pv, knee, ank, foot) in enumerate(specs):
            pv, knee, ank, foot = map(np.array, (pv, knee, ank, foot)); mid = pv + (knee - pv) * .25
            m = loft([pv, mid, (mid + knee) / 2 + (0, r * .6, 0), knee], np.array([1.1, 1.0, 1.35, .8]) * r, 12, smooth=16, color=c) + loft([knee, knee + (ank - knee) * .15, (knee + ank) / 2, ank], np.array([.95, .8, .75, .5]) * r, 10, smooth=16, color=c) + blob(knee, (r * 1.05,) * 3, 8, np.asarray(c) * .7)
            m = m + loft([ank, ank + (foot - ank) * .3, ank + (foot - ank) * .7, foot], np.array([.5, .42, .36, .15]) * r, 8, smooth=16, shape=lambda t, a: 1 + .22 * np.sin(t * 28), color=np.asarray(c) * .8)
            m.tag(rough=rough, coat=coat); chain = np.array([pv, knee, ank, foot]); best = np.full(len(m.P), 9e9); w = np.zeros(len(m.P))
            for q in range(3):
                ab = chain[q + 1] - chain[q]; h = np.clip((m.P - chain[q]) @ ab / (ab @ ab), 0, 1); e = np.linalg.norm(m.P - chain[q] - h[:, None] * ab, axis=1); near = e < best; best[near] = e[near]; w[near] = q + h[near]
            m.UV[:, 1] = w; s.knee += [[float(knee[0]), float(knee[1]), float(knee[2])]]; s.far += [float(np.hypot(*(foot - pv)[[0, 2]]))]  # UV.y: 0 hip, 1 knee, 2 ankle, 3 foot
            if hair: m = m + hairs(m, hair, hl, i, hc, (0, -.6, 0), .008)
            s.pair(1 + i * 2, pv, m)
        return s
    def eyes(s, c, size, col=(.02, .02, .03), part=0):
        e = blob(c, size, 18, col).tag(rough=.08, coat=1, part=part); return s.add(e, e.mirror())
    def done(s):
        out[s.n] = s.m; piv[s.n] = {str(k): v for k, v in s.p.items()}; b = s.m.P
        if len(s.w.F): out[s.n + "_wings"] = s.w
        if s.far: piv[s.n]["knee"] = s.knee; piv[s.n]["reach"] = float(np.mean(s.far))
        piv[s.n]["size"] = [float(np.ptp(b[:, 0])), float(b[:, 1].max()), float(np.ptp(b[:, 2]))]

def feeler(pts, r, c, n=26): m = loft(pts, np.linspace(r, r * .55, len(pts)), 8, smooth=n, shape=lambda t, a: 1 + .16 * np.sin(t * n * 2.2), color=c); return m.tag(rough=.45, coat=.5)
def membrane(L, W, back=.6, sweep=.0, tint=(.85, .8, .65), nu=34, nv=16, base=(0, 0, 0)):
    """Clear veined wing stretching to +X, front edge towards -Z."""
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv)); ch = W * np.sin(np.clip(u * .93 + .07, 0, 1) * pi) ** .55 * (.55 + .45 * u)
    x = u * L; z = -W * .12 * np.sin(u * pi) + (v - .12) * ch * 1.0 + sweep * u * L; y = .035 * L * np.sin(u * 2.4) - .02 * L * v + .006 * L * np.sin(v * 22 + u * 5)
    p = np.stack([x, y, z], -1).reshape(-1, 3) + base; i = (np.arange(nv - 1)[:, None] * nu + np.arange(nu - 1)[None]).ravel()
    m = Mesh(p, np.vstack([np.stack([i, i + nu, i + 1], 1), np.stack([i + 1, i + nu, i + nu + 1], 1)])); U, V = u.ravel(), v.ravel()
    vein = np.maximum.reduce([ss(.1, 0, np.abs(np.sin(V * 11 + U * 3.0)) * .8), ss(.08, 0, np.abs(np.sin(U * 26 + np.sin(V * 9) * 1.2)) * (.5 + V)), ss(.07, 0, V)])
    m.color(mix(tint, (.1, .06, .03), vein)); m.C[:, 3] = .1 + .75 * vein; m.UV[:, 1] = U; m.tag(rough=.12); return m
def scale_wing(outline, pattern, nu=70, nv=46, dome=.05):
    """Opaque butterfly wing: outline(u) -> (front z, back z), length on +X."""
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv)); L, f, b = outline(u); x = u * L; z = f + (b - f) * v
    y = dome * np.sin(u * 3) + .012 * np.sin(v * 30 + u * 6); p = np.stack([x, y, z], -1).reshape(-1, 3); i = (np.arange(nv - 1)[:, None] * nu + np.arange(nu - 1)[None]).ravel()
    m = Mesh(p, np.vstack([np.stack([i, i + nu, i + 1], 1), np.stack([i + 1, i + nu, i + nu + 1], 1)])); m.UV[:, 1] = u.ravel(); c = pattern(u.ravel(), v.ravel(), p); vein = ss(.09, 0, np.abs(np.sin((v.ravel() - .3) * 16 / (.35 + u.ravel()))))
    m.color(c[:, :3] * (1 - .45 * vein[:, None])); m.tag(rough=.75, coat=.9)
    if c.shape[1] > 3: m.UV2[:, 1] = c[:, 3]
    return m

# ---- ants
def ant(name, c, c2, head=1., queen=False, hair=260):
    b = Bug(name); dk = np.array(c2)
    h = blob((0, .78, -1.12), (.38 * head, .33 * head, .42 * head), 26, speck(c), shape=lambda t, a: 1 + .12 * np.sin(t * pi) * np.abs(np.cos(a)) - .1 * (t > .75)).tag(rough=.3, coat=.7, part=16)
    b.add(h, hairs(h, hair // 4, .1, 1, (.7, .45, .25), width=.006))
    th = loft([(0, .74, -.74), (0, .8, -.6), (0, .82, -.35), (0, .74, -.08), (0, .7, .12), (0, .66, .3)], [(.13, .12), (.22, .22), (.25, .25), (.19, .19), (.2, .19), (.07, .08)], 22, smooth=44, color=speck(c)).tag(rough=.32, coat=.6)
    pt = loft([(0, .64, .28), (0, .74, .4), (0, .64, .5)], [(.07, .07), (.1, .17), (.06, .06)], 14, smooth=18, color=dk).tag(rough=.3, coat=.6)
    k = 1.9 if queen else 1.; g = blob((0, .74 + .1 * (k - 1), .48 + .66 * k), (.43 * (1 + .35 * (k - 1)), .42 * (1 + .35 * (k - 1)), .68 * k), 60, lambda p: mix(dk, np.array(c) * 1.1 + .05, ss(.65, 1, np.sin((p[:, 2]) * 15 / k))), shape=lambda t, a: 1 + .025 * np.sin(t * 38), power=.95).tag(rough=.16, coat=1)
    b.add(th, pt, g, hairs(th, hair // 3, .13, 2, (.7, .45, .25), width=.006), hairs(g, hair // 2, .13, 3, (.75, .55, .3), width=.006)); b.eyes((.32 * head, .88, -1.2), (.07, .1, .11), part=16)
    b.p[16] = [0, .78, -.76]
    an = feeler([(.12 * head, .95, -1.44), (.4, 1.25, -1.6), (.5, 1.32, -1.75)], .032, c, 12) + feeler([(.5, 1.32, -1.75), (.52, 1.12, -2.15), (.44, .86, -2.5)], .032, dk, 22); an.UV[:, 0] = 15; b.pair(15, (.12 * head, .95, -1.44), an)
    j = loft([(.15, .66, -1.42), (.27, .62, -1.58), (.23, .6, -1.76), (.05, .6, -1.88)], [(.07, .05), (.075, .045), (.05, .035), (.008, .008)], 12, smooth=22, color=dk).tag(rough=.25, coat=.8).xf((0, 0, 0), 1); j.P = (j.P - (.15, .66, -1.42)) * head ** 1.8 + (.15 * head, .66, -1.42 * (1 + .08 * (head - 1))); b.pair(13, (.15 * head, .66, -1.42), j)
    b.legs([((.16, .66, -.5), (.72, 1.0, -.95), (1.05, .34, -1.4), (1.2, 0, -1.7)), ((.18, .66, -.22), (.88, 1.04, -.22), (1.3, .34, -.18), (1.6, 0, -.12)), ((.16, .64, .06), (.78, 1.1, .5), (1.15, .38, 1.05), (1.35, 0, 1.5))], .062, c, 26, .1, (.6, .4, .2)); b.done()
ant("ant_red", (.5, .1, .03), (.2, .03, .015)); ant("ant_soldier", (.42, .05, .03), (.1, .015, .012), 1.5); ant("ant_black", (.06, .045, .04), (.03, .025, .025)); ant("ant_queen", (.45, .2, .05), (.22, .08, .02), 1.12, True, 500)

# ---- stag beetle (Barnaby and the Gloomwarden)
b = Bug("stag"); c = (.16, .06, .025)
for sx in (1,):
    th = np.linspace(0, pi / 2 + .12, 22); ph = np.linspace(0, 1, 46); T, Q = np.meshgrid(th, ph); w = np.sin(np.clip(.2 + Q * .8, 0, 1) * pi) ** .5; x = np.sin(T) * .98 * w + .012; y = .62 + np.cos(T) * .62 * w; z = -.25 + Q * 2.15
    i = (np.arange(45)[:, None] * 22 + np.arange(21)[None]).ravel(); el = Mesh(np.stack([x, y, z], -1).reshape(-1, 3), np.vstack([np.stack([i, i + 22, i + 1], 1), np.stack([i + 1, i + 22, i + 23], 1)]))
    el.color(lambda p: np.array((.2, .07, .025)) * (1 + .5 * noise3(p * np.array([9, 9, 2]), 3)[:, None])).tag(rough=.2, coat=1); b.pair(11, (.1, 1.2, -.25), el)
b.add(blob((0, .6, .8), (.88, .42, 1.15), 26, (.06, .03, .02)).tag(rough=.4)); pr = blob((0, .78, -.62), (.96, .52, .52), 34, speck(c, 8), power=.6).tag(rough=.22, coat=1); b.add(pr)
hd = blob((0, .74, -1.22), (.72, .36, .42), 28, speck(c, 8), power=.6).tag(rough=.25, coat=1, part=16); b.add(hd); b.p[16] = [0, .74, -.95]; b.eyes((.62, .8, -1.32), (.12, .12, .15), part=16)
mj = loft([(.3, .72, -1.5), (.62, .74, -1.95), (.7, .8, -2.5), (.5, .84, -3.0), (.16, .86, -3.2)], [(.2, .14), (.15, .11), (.12, .09), (.09, .07), (.012, .012)], 16, smooth=44, color=speck((.2, .06, .02), 6)).tag(rough=.2, coat=1) + loft([(.68, .78, -2.35), (.5, .8, -2.5), (.34, .8, -2.56)], [.1, .06, .008], 10, smooth=14, color=c).tag(rough=.2, coat=1) + loft([(.55, .84, -2.92), (.64, .86, -3.12), (.6, .88, -3.3)], [.08, .05, .008], 10, smooth=14, color=c).tag(rough=.2, coat=1); b.pair(13, (.3, .72, -1.5), mj)
b.pair(15, (.6, .66, -1.45), feeler([(.6, .66, -1.45), (.95, .8, -1.7), (1.05, .82, -1.85), (1.3, .7, -2.0)], .035, c)); b.pair(9, (.12, 1.0, -.2), membrane(3.0, 1.15, base=(.12, 1.0, -.1)), True)
b.legs([((.55, .5, -.75), (1.2, .85, -1.15), (1.55, .25, -1.6), (1.7, 0, -1.95)), ((.6, .48, -.05), (1.4, .85, -.05), (1.85, .25, .05), (2.15, 0, .15)), ((.55, .48, .55), (1.25, .85, 1.05), (1.65, .28, 1.6), (1.85, 0, 2.05))], .1, c, 40, .1, (.4, .25, .1), .25, .9); b.done()

# ---- ladybug: rideable
b = Bug("ladybug"); red = np.array((.72, .035, .015)); th = np.linspace(0, pi / 2 + .08, 40); T, Q = np.meshgrid(th, np.linspace(0, 1, 64)); w = np.sin(np.clip(.13 + Q * .87, 0, 1) * pi) ** .56
el = Mesh(np.stack([np.sin(T) * 1.36 * w + .008, .5 + np.cos(T) * 1.2 * w ** 1.2, -.85 + Q * 2.5], -1).reshape(-1, 3)); i = (np.arange(63)[:, None] * 40 + np.arange(39)[None]).ravel(); el.F = np.vstack([np.stack([i, i + 40, i + 1], 1), np.stack([i + 1, i + 40, i + 41], 1)])
def spots(p):
    k = np.zeros(len(p))
    for sx, sz, r in ((.0, -.62, .3), (.72, -.28, .27), (.5, .52, .29), (1.12, .62, .22), (.62, 1.2, .2)): k = np.maximum(k, ss(r, r - .035, np.hypot(p[:, 0] - sx, p[:, 2] - sz)))
    return mix(red * (1 + .12 * noise3(p * 3, 4)[:, None]), (.02, .015, .015), k)
el = Mesh(el.P, el.F).color(spots).tag(rough=.1, coat=1); b.pair(11, (.1, 1.45, -.8), el); b.add(blob((0, .52, .35), (1.15, .32, 1.3), 24, (.05, .03, .03)).tag(rough=.4))
pr = blob((0, .92, -1.05), (.86, .52, .44), 40, lambda p: mix((.02, .018, .018), (.93, .88, .75), ss(.3, .22, np.hypot(np.abs(p[:, 0]) - .62, p[:, 1] - 1.0))), power=.6).tag(rough=.12, coat=1); b.add(pr)
hd = blob((0, .76, -1.45), (.42, .33, .27), 26, lambda p: mix((.02, .018, .018), (.93, .88, .75), ss(.1, .06, np.hypot(np.abs(p[:, 0]) - .2, p[:, 1] - .93)))).tag(rough=.15, coat=1, part=16); b.add(hd); b.p[16] = [0, .78, -1.25]; b.eyes((.37, .82, -1.52), (.1, .13, .12), part=16)
b.pair(15, (.2, .74, -1.66), feeler([(.2, .74, -1.66), (.42, .86, -1.95), (.5, .84, -2.15)], .035, (.35, .18, .06), 14)); b.pair(13, (.1, .6, -1.66), loft([(.1, .6, -1.66), (.16, .56, -1.76), (.05, .54, -1.84)], [.05, .04, .008], 8, smooth=10, color=(.3, .15, .05)).tag(rough=.3)); b.pair(9, (.15, 1.2, -.75), membrane(3.3, 1.35, base=(.15, 1.2, -.7), tint=(.8, .65, .45)), True)
b.legs([((.5, .45, -.85), (1.12, .62, -1.2), (1.4, .2, -1.45), (1.5, 0, -1.65)), ((.6, .42, -.1), (1.4, .62, -.1), (1.72, .2, -.05), (1.9, 0, .05)), ((.5, .42, .6), (1.2, .62, .95), (1.5, .2, 1.25), (1.62, 0, 1.5))], .085, (.03, .025, .025), 20, .07, (.4, .3, .2)); b.done()

# ---- snail (Sela)
b = Bug("snail"); L = [(0, .55, -3.0), (0, .95, -2.7), (0, .75, -2.1), (0, .5, -1.0), (0, .5, .6), (0, .32, 2.2), (0, .12, 3.7)]
bd = loft(L, [(.3, .28), (.55, .52), (.6, .62), (.82, .5), (.95, .5), (.6, .3), (.06, .05)], 44, smooth=120, color=(.6, .48, .34)); f = bd.P[:, 1] < .32; bd.P[f, 0] *= 1.25; bd.P[:, 1] = np.maximum(bd.P[:, 1], .0 + .02 * np.sin(bd.P[:, 2] * 9)); r = noise3(bd.P * np.array([4, 4, 2.6]), 5, 3); bd.P += bd.normals() * (r * .05)[:, None]
bd.color(lambda p: mix((.33, .24, .16), (.75, .64, .48), .5 + 1.1 * noise3(p * np.array([4, 4, 2.6]), 5, 3))).tag(rough=.16, coat=1); b.add(bd)
n = 420; t = np.linspace(0, 1, n); a = t * 2 * pi * 3.6; R = 1.72 * np.exp(-1.55 * (1 - t)) ** 1.18; ct = np.stack([(1 - t) * .5, 1.95 + R * np.sin(a + .75), .55 + R * np.cos(a + .75)], 1); tr = R * .62
sh = loft(ct, np.stack([tr, tr], 1), 40, up=(1, 0, 0), color=(1, 1, 1)); tt = sh.UV[:, 1]; aa = sh.UV[:, 0]; st = .5 + .5 * np.sin(aa * 2 * pi * 3 + .6); gr = .5 + .5 * np.sin(tt * 900 ** 1.0)
sh.color(mix(mix((.76, .55, .28), (.33, .15, .05), ss(.55, .75, st)), (.9, .76, .5), .25 * gr) * (1 + .22 * noise3(sh.P * 2.4, 6)[:, None])).tag(rough=.22, coat=.9); sh.P += sh.normals() * (.012 * np.sin(tt * 900))[:, None]; sh.P[:, 0] -= .35; b.add(sh)
eye = loft([(.22, 1.25, -2.85), (.36, 1.75, -3.1), (.45, 2.2, -3.25)], [.14, .085, .075], 14, smooth=26, color=(.6, .48, .34)).tag(rough=.2, coat=1) + blob((.46, 2.27, -3.27), (.13, .13, .13), 16, (.03, .025, .03)).tag(rough=.05, coat=1); b.pair(15, (.22, 1.25, -2.85), eye); b.add(*[loft([(s * .2, .6, -3.15), (s * .3, .5, -3.45)], [.09, .05], 10, smooth=10, color=(.6, .48, .34)).tag(rough=.2, coat=1) for s in (1, -1)]); b.done()

# ---- spider: wolf spider and the Weaver
b = Bug("spider"); fur = lambda p: mix((.13, .08, .05), (.42, .3, .19), .5 + .8 * noise3(p * np.array([3, 3, 1.6]), 7))
ce = blob((0, .85, -.75), (.62, .46, .82), 34, lambda p: mix(fur(p), (.6, .47, .32), ss(.13, .05, np.abs(np.abs(p[:, 0]) - .3)) * .7), power=.8).tag(rough=.7, coat=.3); ab = blob((0, .95, .95), (.78, .7, 1.05), 40, lambda p: mix(fur(p), (.68, .52, .34), ss(.5, .9, np.sin(p[:, 2] * 9 + np.abs(p[:, 0]) * 7)) * ss(.5, .1, np.abs(p[:, 0])) * .9)).tag(rough=.75, coat=.3)
b.add(ce, ab, hairs(ce, 900, .16, 1, (.45, .33, .22), width=.007), hairs(ab, 1800, .22, 2, (.4, .29, .2), width=.008)); b.eyes((.13, 1.07, -1.5), (.115, .115, .09)); b.eyes((.36, 1.12, -1.33), (.09, .09, .09))
for x in (.08, .21): b.eyes((x, .9, -1.56), (.05, .05, .04))
fg = blob((.17, .62, -1.55), (.16, .3, .18), 16, fur).tag(rough=.6) + loft([(.17, .42, -1.65), (.16, .22, -1.72), (.08, .06, -1.6)], [.08, .055, .006], 12, smooth=16, color=(.05, .02, .02)).tag(rough=.1, coat=1); b.pair(13, (.17, .8, -1.45), fg)
b.legs([((.4, .8, -1.15), (1.35, 1.9, -2.0), (2.0, .8, -2.9), (2.3, 0, -3.5)), ((.5, .8, -.9), (1.75, 1.95, -1.15), (2.6, .8, -1.55), (3.1, 0, -1.8)), ((.5, .8, -.6), (1.7, 1.85, -.1), (2.5, .75, .35), (3.0, 0, .7)), ((.42, .8, -.35), (1.5, 2.0, .95), (2.1, .85, 2.1), (2.5, 0, 3.0))], .13, (.27, .18, .11), 230, .15, (.42, .3, .2), .7, .3); b.done()

# ---- wasp
b = Bug("wasp"); Y, K = (.88, .58, .03), (.025, .02, .018); hd = blob((0, .95, -1.05), (.36, .36, .24), 24, lambda p: mix(K, Y, ss(.0, -.08, p[:, 1] - .95))).tag(rough=.25, coat=.8, part=16); b.add(hd); b.p[16] = [0, .95, -.85]; b.eyes((.28, 1.02, -1.1), (.13, .23, .14), (.1, .03, .02), 16)
th = blob((0, 1.0, -.4), (.42, .42, .5), 28, lambda p: mix(K, Y, (np.abs(p[:, 0]) > .24) * (p[:, 1] > 1.1) * 1.)).tag(rough=.45, coat=.5); g = loft([(0, .98, .15), (0, .98, .32), (0, 1.0, .6), (0, .92, 1.1), (0, .72, 1.65), (0, .55, 1.95)], [.06, .1, .36, .42, .24, .03], 28, smooth=90, shape=lambda t, a: 1 + .02 * np.sin(t * 60), color=lambda p: mix(Y, K, ss(.1, .35, np.sin(p[:, 2] * 14 + 1.5) + .3 * np.cos(p[:, 0] * 9)))).tag(rough=.18, coat=1)
b.add(th, g, hairs(th, 500, .14, 1, (.75, .6, .3), width=.006), loft([(0, .56, 1.92), (0, .45, 2.12), (0, .3, 2.32)], [.045, .025, .002], 8, smooth=12, color=(.1, .05, .02)).tag(rough=.15, coat=1)); b.pair(15, (.1, 1.15, -1.25), feeler([(.1, 1.15, -1.25), (.3, 1.45, -1.55), (.55, 1.4, -1.95), (.7, 1.2, -2.2)], .035, K)); b.pair(13, (.12, .7, -1.15), loft([(.12, .7, -1.15), (.18, .58, -1.25), (.04, .52, -1.32)], [.07, .05, .01], 8, smooth=12, color=Y).tag(rough=.3))
b.pair(9, (.2, 1.3, -.5), membrane(2.3, .75, base=(.2, 1.3, -.5), sweep=.25, tint=(.75, .5, .2)), True); b.pair(11, (.2, 1.28, -.2), membrane(1.6, .55, base=(.2, 1.28, -.15), sweep=.3, tint=(.75, .5, .2)), True)
b.legs([((.2, .7, -.6), (.55, .5, -.95), (.65, .1, -.8), (.7, -.15, -.65)), ((.24, .68, -.35), (.7, .5, -.35), (.8, .0, -.1), (.85, -.3, .15)), ((.2, .68, -.1), (.6, .5, .4), (.75, -.1, .8), (.75, -.5, 1.2))], .055, (.7, .42, .04), 10, .06); b.done()

# ---- mantis
b = Bug("mantis"); G = np.array((.27, .45, .09)); gs = speck(G, 2.5, .3)
b.add(loft([(0, 1.7, .4), (0, 2.1, -.3), (0, 3.0, -1.2), (0, 3.75, -1.75), (0, 3.95, -1.9)], [(.36, .32), (.3, .3), (.2, .2), (.3, .24), (.12, .12)], 22, smooth=60, color=gs).tag(rough=.4, coat=.8)); b.add(loft([(0, 1.75, .1), (0, 1.8, .8), (0, 1.6, 2.2), (0, 1.3, 3.6), (0, 1.15, 4.3)], [(.3, .3), (.52, .46), (.62, .5), (.4, .3), (.04, .04)], 26, smooth=70, shape=lambda t, a: 1 + .025 * np.sin(t * 60), color=gs).tag(rough=.4, coat=.8))
for s in (1, -1): w = blob((s * .22, 2.12, 2.2), (.42, .09, 2.35), 30, lambda p: mix(G * 1.1, G * .55, ss(.12, .02, np.abs(np.sin(p[:, 0] * 14 + p[:, 2] * .8))) * .8)).tag(rough=.45, coat=.9); b.add(w.xf((0, 0, 0)))
hd = loft([(0, 4.25, -1.75), (0, 4.2, -2.05), (0, 3.95, -2.3), (0, 3.7, -2.42)], [(.52, .2), (.5, .28), (.22, .18), (.05, .05)], 28, up=(0, 1, .4), smooth=40, color=gs).tag(rough=.35, coat=.8, part=16); b.add(hd); b.p[16] = [0, 3.95, -1.9]; b.eyes((.5, 4.3, -1.95), (.2, .27, .22), (.32, .5, .16), 16)
b.pair(15, (.12, 4.4, -2.1), feeler([(.12, 4.4, -2.1), (.4, 5.2, -2.6), (.9, 5.8, -3.4), (1.2, 5.7, -4.1)], .026, (.4, .35, .1), 40))
arm = loft([(.26, 3.6, -1.75), (.42, 3.0, -2.1), (.5, 2.55, -2.35)], [.16, .13, .12], 12, smooth=18, color=gs) + loft([(.5, 2.55, -2.35), (.5, 3.1, -2.95), (.45, 3.85, -3.45)], [(.1, .14), (.13, .27), (.08, .13)], 16, smooth=30, color=gs) + loft([(.45, 3.85, -3.45), (.4, 3.4, -3.75), (.36, 2.75, -3.85), (.34, 2.45, -3.7)], [(.07, .1), (.06, .12), (.05, .08), (.004, .004)], 12, smooth=30, color=lambda p: mix(G, (.45, .2, .05), ss(3.0, 2.5, p[:, 1])))
for k in range(9): z = k / 8; q = np.array([.5, 2.75, -2.62]) * (1 - z) + np.array([.46, 3.7, -3.45]) * z; arm = arm + loft([q, q + (0, -.1, -.16), q + (0, -.16, -.3 - .1 * (k % 2))], [.045, .025, .003], 7, smooth=7, color=(.12, .06, .02))
b.pair(13, (.26, 3.6, -1.75), arm.tag(rough=.35, coat=.8)); b.legs([((.24, 1.75, -.1), (1.7, 2.7, -.9), (2.4, 1.0, -1.6), (2.7, 0, -2.1)), ((.28, 1.7, .5), (1.9, 2.8, 1.3), (2.6, 1.1, 2.3), (3.0, 0, 3.1))], .085, G * .9, 20, .08); b.done()

# ---- butterfly, moth
def fly(name, f_out, h_out, f_pat, h_pat, bc, size, fuzz):
    b = Bug(name); bd = loft([(0, 0, -.75), (0, .02, -.5), (0, .04, -.2), (0, 0, .15), (0, -.04, .8), (0, -.06, 1.35)], np.array([.1, .17, .24, .18, .15, .03]) * fuzz, 20, smooth=60, color=speck(bc, 6, .4)).tag(rough=.85, coat=.2); b.add(bd, hairs(bd, int(700 * fuzz), .12 * fuzz, 1, np.array(bc) * 1.3, width=.008)); b.eyes((.1 * fuzz, .05, -.76), (.08, .1, .09))
    an = feeler([(.05, .1, -.8), (.3, .35, -1.3), (.55, .4, -1.75)], .016, (.1, .07, .05)) + (blob((.56, .4, -1.78), (.035, .035, .1), 8, (.1, .07, .05)).tag(rough=.6) if fuzz < 1.3 else sum((tube([(x := .05 + .5 * k, .1 + .3 * k ** .6, -.8 - .95 * k), (x + s * .16, .1 + .3 * k ** .6, -.88 - .95 * k)], .006, 4, color=(.75, .65, .45)) for k in np.linspace(.1, 1, 22) for s in (1, -1)), Mesh()).tag(rough=.8)); b.pair(15, (.05, .1, -.8), an)
    b.pair(9, (.1, .1, -.3), scale_wing(f_out, f_pat).xf((.1, .1, -.3))); b.pair(11, (.1, .08, .0), scale_wing(h_out, h_pat).xf((.1, .06, .0))); b.done()
def bpat(base, edge, hind=False):
    def f(u, v, p):
        r = np.maximum(ss(.72, .9, u), np.maximum(ss(.1, .02, v), ss(.9, .97, v))); c = mix(np.array(base) * (.75 + .35 * u[:, None]), edge, r); d = ss(.035, .02, np.hypot((u - .88) * 1.0, ((v * 7) % 1 - .5) * .12)); c = mix(c, (.95, .92, .85), d)
        return mix(c, edge, 0 if hind else ss(.09, .06, np.hypot(u - .5, (v - .22) * .7)))
    return f
fo = lambda u: (2.9, -1.35 * np.sin(np.clip(u * 1.05, 0, 1) * pi * .62) - .15, .55 * np.sin(np.clip(u, 0, 1) * pi) ** .6 + .1 - .95 * u ** 2); ho = lambda u: (2.1, -.3 - .3 * np.sin(u * pi), .35 + 1.75 * np.sin(np.clip(u * .96 + .04, 0, 1) * pi) ** .55 * (1 - .25 * u))
fly("butterfly", fo, ho, bpat((.12, .35, .85), (.02, .02, .03)), bpat((.15, .4, .9), (.02, .02, .03), True), (.08, .07, .07), 1, 1.)
def mpat(hind):
    def f(u, v, p):
        c = mix((.62, .8, .66), (.85, .93, .8), .5 + .5 * noise3(p * 1.2, 3)); c = mix(c, (.45, .3, .5), ss(.07, .02, v) if not hind else np.zeros_like(u)); e = np.hypot((u - .52) * 1.0, (v - .42) * .75); c = mix(c, (.12, .1, .2), ss(.12, .1, e)); c = mix(c, (.55, .95, 1), ss(.085, .07, e)); c = mix(c, (.1, .08, .18), ss(.035, .025, e)); return np.hstack([c, (ss(.1, .06, e) * .7 + .05)[:, None]])
    return f
mh = lambda u: (2.0, -.35 - .3 * np.sin(u * pi), .5 + 3.4 * np.sin(np.clip(u * .9 + .1, 0, 1) * pi) ** 2.2 * (1 - .5 * u) + 1.0 * np.sin(u * pi) ** .5); fly("moth", fo, mh, mpat(False), mpat(True), (.85, .85, .78), 1, 1.7)

# ---- grasshopper (Captain Thistle)
b = Bug("hopper"); G = np.array((.36, .48, .12)); gs = speck(G, 3, .35)
bd = loft([(0, 1.35, -1.6), (0, 1.5, -1.2), (0, 1.5, -.5), (0, 1.35, .6), (0, 1.15, 1.9), (0, 1.1, 2.7)], [(.32, .36), (.46, .52), (.48, .55), (.42, .45), (.3, .3), (.05, .05)], 26, smooth=90, shape=lambda t, a: 1 + .02 * np.sin(t * 80) * (t > .45), color=gs).tag(rough=.45, coat=.6); b.add(bd)
hd = loft([(0, 1.85, -1.55), (0, 1.8, -1.95), (0, 1.35, -2.15), (0, .95, -1.95)], [(.3, .25), (.38, .33), (.3, .28), (.12, .12)], 24, up=(0, .3, 1), smooth=40, color=gs).tag(rough=.4, coat=.7, part=16); b.add(hd); b.p[16] = [0, 1.55, -1.5]; b.eyes((.33, 1.85, -1.9), (.12, .2, .16), (.22, .1, .04), 16); b.pair(15, (.12, 2.05, -2.05), feeler([(.12, 2.05, -2.05), (.4, 2.7, -2.7), (.8, 2.9, -3.5), (1.0, 2.7, -4.2)], .03, (.4, .28, .1), 36))
for s in (1, -1): b.add(blob((s * .3, 1.62, .95), (.16, .42, 2.0), 26, lambda p: mix(G * .85, (.42, .3, .14), ss(.4, .8, noise3(p * 2, 9) + .5))).tag(rough=.5, coat=.7))
hl = np.array; b.legs([((.32, 1.15, -1.1), (.95, 1.3, -1.5), (1.15, .5, -1.8), (1.25, 0, -2.0)), ((.36, 1.12, -.5), (1.05, 1.3, -.5), (1.3, .5, -.4), (1.45, 0, -.3)), ((.42, 1.3, .2), (.95, 2.7, 1.9), (1.05, .5, 2.5), (1.1, 0, 2.9))], .1, G * .9, 24, .1); fm = loft([(.42, 1.3, .2), (.6, 1.75, .75), (.8, 2.3, 1.4), (.95, 2.7, 1.9)], [(.16, .3), (.2, .36), (.13, .2), (.09, .1)], 18, smooth=40, color=lambda p: mix(G, (.3, .2, .06), ss(.5, .9, np.sin(p[:, 2] * 22 + p[:, 1] * 10)) * .6)).tag(rough=.4, coat=.7); b.pair(5, (.42, 1.3, .2), fm)
th = blob((0, 2.2, -1.72), (.42, .3, .42), 20, (.3, .17, .07), shape=lambda t, a: 1 + .06 * np.sin(a * 12) * np.sin(t * 40)).tag(rough=.8, part=16) + sum((tube([(0, 2.4, -1.72), (np.cos(k * 2.4) * .22 * (k % 5) / 4, 2.95, -1.72 + np.sin(k * 2.4) * .22 * (k % 5) / 4)], [.03, .008], 5, color=(.65, .15, .6)) for k in range(40)), Mesh()).tag(rough=.9, part=16); b.add(th); b.done()

# ---- caterpillar (Gus)
b = Bug("caterpillar"); n = 11; z = np.linspace(-2.3, 2.5, n * 2 + 1); pts = np.stack([z * 0, .62 + 0 * z, z], 1); bd = loft(pts, np.array([.05] + [.52 if i % 2 else .44 for i in range(1, n * 2)] + [.05]), 30, smooth=150, color=lambda p: mix(mix((.35, .62, .1), (.95, .85, .2), ss(.15, .05, np.abs(p[:, 1] - .75)) * .8), (.03, .03, .03), ss(.1, .06, np.hypot((p[:, 2] * 2.29 + .5) % 1 - .5, (p[:, 1] - .98) * 2)))).tag(rough=.35, coat=1); b.add(bd, hairs(bd, 700, .35, 1, (.9, .85, .6), (0, .3, 0), .007))
hd = blob((0, .68, -2.55), (.42, .42, .34), 24, (.5, .1, .04)).tag(rough=.2, coat=1, part=16); b.add(hd); b.p[16] = [0, .65, -2.2]; b.eyes((.26, .78, -2.76), (.08, .09, .07), part=16)
for k in range(7): q = loft([(.25, .35, -1.9 + k * .62), (.36, .15, -1.92 + k * .62), (.38, 0, -1.94 + k * .62)], [.15, .13, .11], 10, smooth=10, color=(.3, .5, .1)).tag(rough=.4, coat=.8); b.add(q, q.mirror())
b.done()

# ---- water strider, dragonfly
b = Bug("strider"); b.add(loft([(0, .8, -1.5), (0, .85, -1.0), (0, .85, 0), (0, .8, 1.0), (0, .78, 1.5)], [.12, .2, .24, .16, .03], 16, smooth=50, color=speck((.16, .12, .08), 5)).tag(rough=.4, coat=.8)); b.eyes((.13, .9, -1.45), (.1, .1, .1)); b.pair(15, (.06, .9, -1.55), feeler([(.06, .9, -1.55), (.3, 1.1, -2.1), (.4, 1.0, -2.5)], .025, (.15, .1, .06)))
b.legs([((.1, .75, -1.0), (.4, .8, -1.5), (.45, .4, -1.9), (.5, .02, -2.1)), ((.16, .78, -.1), (1.8, 1.15, -1.0), (3.0, .3, -2.0), (3.9, .02, -2.7)), ((.14, .78, .4), (1.7, 1.1, 1.3), (2.8, .3, 2.6), (3.5, .02, 3.5))], .05, (.12, .09, .06), 30, .05); b.done()
b = Bug("dragonfly"); T = np.array((.05, .45, .5)); b.add(blob((0, 0, -.7), (.36, .4, .6), 26, speck(T, 5, .5)).tag(rough=.18, coat=1), loft([(0, .02, -.2), (0, .05, .4), (0, .05, 2), (0, 0, 4), (0, -.03, 4.5)], [.16, .13, .1, .12, .03], 16, smooth=90, shape=lambda t, a: 1 + .06 * np.sin(t * 70), color=lambda p: mix(T, (.02, .03, .05), ss(.6, .9, np.sin(p[:, 2] * 12.5)))).tag(rough=.15, coat=1), blob((0, .02, -1.35), (.28, .26, .2), 18, T * .6).tag(rough=.2, coat=1)); b.eyes((.2, .1, -1.42), (.2, .24, .2), (.05, .25, .3))
b.pair(9, (.12, .3, -.8), membrane(4.4, .95, base=(.12, .3, -.8)), True); b.pair(11, (.12, .28, -.35), membrane(4.1, 1.15, base=(.12, .28, -.35)), True); b.legs([((.1, -.25, -.9), (.3, -.5, -1.2), (.3, -.7, -1.0), (.25, -.8, -.8))], .035, (.03, .03, .03)); b.done()

if __name__ == "__main__":
    write_glb(OUT / "bugs.glb", out); json.dump(piv, open(OUT.parent / "bugs.json", "w")); print({k: len(m.F) for k, m in out.items()}); assert all(np.isfinite(m.P).all() for m in out.values())
