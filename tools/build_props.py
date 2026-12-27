"""Mushrooms, giant trunks, leaves, tools, weapons, lost human things and the ant-nest caves."""
from pathlib import Path
import numpy as np
from meshkit import *
OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "models"
rng = np.random.default_rng(7); pi = np.pi
def mix(a, b, t): t = np.clip(np.asarray(t), 0, 1)[..., None]; return np.asarray(a) * (1 - t) + np.asarray(b) * t
def sstep(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def lathe(prof, n=48, shape=None):
    """prof: (radius, height) list from bottom to top."""
    p = np.asarray(prof, float); a = np.linspace(0, 2 * pi, n + 1); S = 1 if shape is None else shape(np.arange(len(p))[:, None] / (len(p) - 1), a[None])
    r = p[:, :1] * S; P = np.stack([r * np.cos(a), np.broadcast_to(p[:, 1:], r.shape if np.ndim(S) else (len(p), n + 1)) + 0., r * np.sin(a)], -1)
    P[:, -1] = P[:, 0]
    i = (np.arange(len(p) - 1)[:, None] * (n + 1) + np.arange(n)[None]).ravel()
    F = np.vstack([np.stack([i, i + n + 1, i + 1], 1), np.stack([i + 1, i + n + 1, i + n + 2], 1)])
    UV = np.stack(np.broadcast_arrays(a[None] / 2 / pi, np.linspace(0, 1, len(p))[:, None]), -1).reshape(-1, 2).copy()
    return Mesh(P.reshape(-1, 3), F, UV=UV)

def mushroom(R, H, dome, stem, top, spot=None, under=(.85, .78, .66), stemc=(.86, .8, .7), glow=0., seed=0, lean=.0, gills=64, rim=.12, ring=False, warts=0, lod=.75):
    """UV2.y = glow. COLOR.a = translucency."""
    n_ = lambda k: max(6, int(k * lod)); a = np.linspace(0, 1, n_(40)); wob = lambda t, th: 1 + .05 * np.sin(3 * th + seed) + .035 * np.sin(5 * th + seed * 2) + .02 * np.sin(11 * th)
    capr = np.sin(a * pi / 2) ** .85; cap = lathe(np.stack([R * capr, H + dome * np.cos(a * pi / 2) ** .9], 1)[::-1], n_(84), wob)
    cap.P[:, 1] += R * .05 * noise3(cap.P / R * .8 + seed, 3); q = np.hypot(cap.P[:, 0], cap.P[:, 2]) / R
    cap.color(lambda p: mix(np.array(top) * .75, top, q) * (1 + .22 * noise3(p / R * 2.5, 5)[:, None])).tag(rough=.33, coat=.5, glow=glow * .25)
    if spot is not None:
        cap.C[:, :3] = mix(cap.C[:, :3], spot, sstep(.32, .5, noise3(cap.P / R * 2.2 + 9, 8, 2)) * .8)
    g = np.linspace(0, 1, n_(22)); th = gills * (4 if lod > .5 else 3)
    under_m = lathe(np.stack([stem * .9 + (R * .985 - stem * .9) * g, H + dome * .3 * (1 - g) ** 1.4 - rim * R * np.sin(g * pi) * .4], 1), th, wob)
    gg = np.abs(np.sin(under_m.UV[:, 0] * pi * gills)); under_m.P[:, 1] += gg * R * .055 * np.sin(np.clip(under_m.UV[:, 1], 0, 1) * pi) ** .5
    under_m.color(lambda p: mix(under, np.array(under) * .45, gg)).tag(rough=.7, glow=glow, coat=.9)
    under_m.F = under_m.F[:, ::-1]
    h = np.linspace(0, 1, n_(26)); st = lathe(np.stack([stem * (1 + .55 * (1 - h) ** 5 + .1 * np.sin(h * 7 + seed)), H * h * 1.04], 1), n_(30), lambda t, th: 1 + .03 * np.sin(th * 14 + t * 5))
    st.color(lambda p: mix(np.array(stemc) * .55, stemc, sstep(-.02, .35, p[:, 1] / H)) * (1 + .16 * noise3(p / stem * np.array([1, .25, 1]), 2)[:, None])).tag(rough=.75, glow=glow * .35, coat=.6)
    m = cap + under_m + st
    if ring:
        rr = lathe([(stem * .98, H * .72), (stem * 1.7, H * .66), (stem * 2.1, H * .585), (stem * 2.0, H * .58), (stem * .98, H * .7)], 60, lambda t, th: 1 + .07 * t * np.sin(9 * th)); m = m + rr.color(np.array(stemc) * 1.05).tag(rough=.8, coat=.8)
    for i in range(warts):
        q = np.sqrt((i + .5) / warts) * .93; t = i * 2.39996 + rng.normal(0, .1); y = H + dome * np.cos(np.arcsin(min(q ** (1 / .85), 1))) ** .9; s = R * rng.uniform(.045, .1) * (1.15 - q * .5)
        w = blob((0, 0, 0), (1, .6, 1), 8).xf((0, 0, 0)); w.P *= 1 + .3 * noise3(w.P * .8 + i, 4)[:, None]
        m = m + w.xf((R * q * np.cos(t), y + R * .05 * noise3(np.array([[q * np.cos(t), H / R, q * np.sin(t)]]) * .8 + seed, 3)[0], R * q * np.sin(t)), s, (q * .9 * np.sin(t), 0, -q * .9 * np.cos(t))).color((.95, .9, .8)).tag(rough=.85, coat=.4)
    y = m.P[:, 1] / H; m.P[:, 0] += lean * H * y ** 2 * .5; return m

def sd_caps(p, a, b, r0, r1):
    a, b = np.array(a, float), np.array(b, float); h = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1); return np.linalg.norm(p - a - h[..., None] * (b - a), axis=-1) - (r0 + (r1 - r0) * h)
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)

def build():
    global P
    P = {}
    for i, (R, H, l) in enumerate([(5.2, 7.5, .1), (3.6, 5.2, -.15), (7.4, 10.5, .05)]):
        P[f"shroom_red_{'abc'[i]}"] = mushroom(R, H, R * .62, R * .17, (.72, .045, .02), seed=i, lean=l, ring=True, warts=46)
    for i, (R, H, l) in enumerate([(3.0, 4.2, .1), (4.4, 5.6, -.05)]):
        P[f"shroom_brown_{'ab'[i]}"] = mushroom(R, H, R * .8, R * .34, (.36, .17, .07), under=(.78, .66, .36), stemc=(.8, .7, .52), seed=4 + i, lean=l, gills=90)
    for i, (R, H, l) in enumerate([(2.6, 8.5, .22), (1.5, 5.5, -.3), (4.4, 15, .12)]):
        P[f"shroom_glow_{'abc'[i]}"] = mushroom(R, H, R * .95, R * .1, (.12, .42, .55), under=(.35, .95, 1.), stemc=(.45, .7, .75), glow=1., seed=8 + i, lean=l, gills=40)
    for i, (R, H) in enumerate([(1.1, 3.4), (.8, 2.2)]):
        P[f"shroom_pale_{'ab'[i]}"] = mushroom(R, H, R * .9, R * .13, (.78, .7, .6), under=(.7, .6, .5), seed=12 + i, lean=.25, gills=30)
    P["cluster_glow"] = sum((mushroom(r, h, r, r * .12, (.12, .42, .55), under=(.35, .95, 1.), stemc=(.45, .7, .75), glow=1., seed=i, lean=.3, gills=24, lod=.36).xf((np.cos(i * 2.4) * i * .33, 0, np.sin(i * 2.4) * i * .33), 1, (0, i * 2.4, 0)) for i, (r, h) in enumerate([(.8, 3.0), (.6, 2.3), (.45, 1.7), (.7, 2.6), (.35, 1.2), (.5, 1.5)])), Mesh())
    P["cluster_pale"] = sum((mushroom(r, h, r, r * .13, (.62, .4, .2), under=(.75, .6, .4), seed=i, lean=.3, gills=24, lod=.36).xf((np.cos(i * 2.4) * i * .4, 0, np.sin(i * 2.4) * i * .4), 1, (0, i * 2.4, 0)) for i, (r, h) in enumerate([(1.0, 2.8), (.8, 2.1), (.55, 1.5), (.9, 2.4), (.5, 1.1), (.7, 1.6), (.4, .9)])), Mesh())
    def shelf(R, c, seed):  # bracket fungus growing from a trunk, flat side at z=0, sticks out to -Z
        a = np.linspace(0, 1, 26); m = lathe(np.vstack([np.stack([R * a, -.28 * R * (1 - a ** 3) * .7], 1), np.stack([R * a, R * .16 * np.cos(a * pi / 2) ** .6], 1)[::-1]]), 60, lambda t, th: 1 + .05 * np.sin(7 * th + seed))
        q = np.hypot(m.P[:, 0], m.P[:, 2]) / R; m.color(lambda p: mix(np.array(c) * .5, c, .5 + .5 * np.sin(q * 26)) * (.8 + .3 * noise3(p / R * 3, seed)[:, None])); m.C[:, :3] = mix(m.C[:, :3], (.9, .82, .65), sstep(.86, .97, q)); m.tag(rough=.6, coat=.3)
        m.P[:, 2] = np.where(m.P[:, 2] > 0, m.P[:, 2] * .25, m.P[:, 2]); return m
    P["shelf_a"] = shelf(6, (.5, .28, .12), 1); P["shelf_b"] = shelf(4, (.42, .22, .1), 2) + shelf(3, (.5, .3, .14), 3).xf((2.5, 2.4, 0)) + shelf(2.3, (.5, .3, .14), 4).xf((-2, -2, 0))

    # --- giant trunks: UV in bark repeats, COLOR.r = moss amount
    def trunk(R, H, seed, lean=(0, 0)):
        n, K = 144, 90; h = np.concatenate([np.linspace(0, 1, 46) ** 1.6 * 70 - 14, np.linspace(60, H, K - 46)]); a = np.linspace(0, 2 * pi, n + 1); r0 = np.random.default_rng(seed)
        lob = sum(r0.uniform(.5, 1) * np.maximum(0, np.cos((a - r0.uniform(0, 2 * pi)) * .5)) ** r0.uniform(26, 60) for _ in range(7))
        lob[-1] = lob[0]; hh = np.maximum(h, -14)[:, None]; fl = np.exp(-np.maximum(hh + 2, 0) / 13); r = R * (1 - .28 * hh / H) + R * .28 * np.exp(-np.maximum(hh, 0) / 26) + R * 1.15 * lob[None] * fl
        p = np.stack([np.cos(a)[None] * r, np.broadcast_to(hh, r.shape), np.sin(a)[None] * r], -1)
        nn = noise3(p * np.array([.07, .012, .07]) + seed, 6); nn[:, -1] = nn[:, 0]; f = noise3(p * np.array([.3, .05, .3]) + seed, 7); f[:, -1] = f[:, 0]
        r = r * (1 + .1 * nn) + f * 1.1; p[..., 0] = np.cos(a) * r + lean[0] * (hh / H) ** 2 * 60; p[..., 2] = np.sin(a) * r + lean[1] * (hh / H) ** 2 * 60; p[:, -1] = p[:, 0]
        i = (np.arange(K - 1)[:, None] * (n + 1) + np.arange(n)[None]).ravel(); F = np.vstack([np.stack([i, i + n + 1, i + 1], 1), np.stack([i + 1, i + n + 1, i + n + 2], 1)])
        uv = np.stack(np.broadcast_arrays(a[None] / 2 / pi * round(2 * pi * R / 26), -hh / 26), -1).reshape(-1, 2); m = Mesh(p.reshape(-1, 3), F, UV=uv.copy())
        m.C[:, 0] = np.clip(.75 * np.exp(-np.maximum(m.P[:, 1], 0) / 30) + .5 * noise3(m.P * .05, 9) - .05, 0, 1); return m
    P["trunk_a"] = trunk(17, 420, 1, (.3, .2)); P["trunk_b"] = trunk(23, 460, 2, (-.2, .3)); P["trunk_c"] = trunk(12, 380, 3, (.5, -.4))

    # --- canopy: clumps of leafy cards high above
    def canopy(seed, spread, n):
        r0 = np.random.default_rng(seed); m = []
        for i in range(n):
            s = r0.uniform(24, 44); q = Mesh([[-1, 0, -1], [1, 0, -1], [1, 0, 1], [-1, 0, 1]], [[0, 2, 1], [0, 3, 2]], UV=np.array([[0, 0], [1, 0], [1, 1], [0, 1.]]))
            d = np.sqrt(r0.random()) * spread; a = r0.random() * 2 * pi; m.append(q.xf((d * np.cos(a), r0.normal(0, 26) - d * .22, d * np.sin(a)), s, (r0.normal(0, .55), r0.random() * 6.3, r0.normal(0, .55))))
        o = Mesh()
        for x in m: o = o + x
        return o
    P["canopy_a"] = canopy(1, 135, 95); P["canopy_b"] = canopy(2, 110, 75)

    # --- fallen leaves cut from the leaf scans. UV2.x: 0 = dock leaf atlas, 1 = periwinkle atlas
    def leaf(box, L, W, curl, twist, atlas, flip=False):
        x0, y0, x1, y1 = [v / 2048 for v in box]; u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 17)); a = (u - .5) * W; b = (v - .5) * L
        y = curl * (np.cos((u - .5) * 2.6) * -1 + 1) * W * .5 + curl * .25 * L * (v - .5) ** 2 * 2 + twist * (u - .5) * (v - .5) * W + .06 * W * np.sin(v * 9 + u * 4)
        p = np.stack([a, y, b], -1).reshape(-1, 3); uv = np.stack([x0 + u * (x1 - x0), y0 + v * (y1 - y0)] if not flip else [x0 + v * (x1 - x0), y0 + u * (y1 - y0)], -1).reshape(-1, 2)
        i = (np.arange(16)[:, None] * 9 + np.arange(8)[None]).ravel(); m = Mesh(p, np.vstack([np.stack([i, i + 9, i + 1], 1), np.stack([i + 1, i + 9, i + 10], 1)]), UV=uv.copy()); m.UV2[:, 0] = atlas; m.P[:, 1] -= m.P[:, 1].min() - .05; return m
    D1, D2, D3, W1, W2, W3 = (15, 230, 512, 1185), (537, 15, 1365, 589), (700, 1010, 1420, 1590), (297, 886, 589, 1423), (870, 282, 1239, 471), (1520, 292, 1961, 527)
    P["leaf_a"] = leaf(D1, 14, 7.4, .5, .5, 0); P["leaf_b"] = leaf(D1, 11, 6, -.45, -.7, 0); P["leaf_c"] = leaf(D2, 13, 8, .7, .4, 0, True); P["leaf_d"] = leaf(W1, 9, 5, .5, .8, 1); P["leaf_e"] = leaf(W2, 8, 4.4, -.5, .5, 1, True); P["leaf_f"] = leaf(W3, 10, 5.6, .8, -.5, 1, True)

    # --- lily pads, reeds
    a = np.linspace(.12, 2 * pi - .12, 60); rr = np.linspace(0, 1, 12)
    p = np.stack([np.outer(rr, np.cos(a)) * 9, .12 + .5 * rr[:, None] ** 10 * (1 + .3 * np.sin(a * 5)) + .1 * np.abs(np.sin(a * 11)) * rr[:, None], np.outer(rr, np.sin(a)) * 9], -1); i = (np.arange(11)[:, None] * 60 + np.arange(59)[None]).ravel()
    lp = Mesh(p.reshape(-1, 3), np.vstack([np.stack([i, i + 60, i + 1], 1), np.stack([i + 1, i + 60, i + 61], 1)])); q = np.hypot(lp.P[:, 0], lp.P[:, 2]) / 9; vein = np.abs(np.sin(np.arctan2(lp.P[:, 2], lp.P[:, 0]) * 11))
    lp.color(mix((.12, .3, .05), (.3, .45, .12), (1 - vein) ** 4 * .9 + .2 * noise3(lp.P * .3, 3))); lp.C[:, :3] = mix(lp.C[:, :3], (.4, .16, .08), sstep(.93, 1, q)); P["lilypad"] = lp.tag(rough=.6, coat=.8)
    fl = Mesh()
    for ring, (n, L, tilt) in enumerate([(10, 4.6, .35), (9, 4.0, .75), (7, 3.1, 1.1)]):
        for k in range(n):
            pt = blob((0, 0, -.5), (.24, .06, .5), 12, power=.8).xf((0, 0, 0), L); pt.P[:, 1] += (pt.P[:, 2] / L) ** 2 * L * .25
            fl = fl + pt.color(lambda p: mix((.95, .6, .75), (1, .95, .97), -p[:, 2] / L)).tag(rough=.5, coat=1).xf((0, .5 + ring * .2, 0), 1, (tilt, k / n * 2 * pi + ring * .3, 0))
    P["lily"] = fl + blob((0, 1.3, 0), (.8, .7, .8), 12, (1, .75, .1)).tag(rough=.6, glow=.15)
    P["reed"] = sum((loft([(x, -4, z), (x * 1.1, 12, z), (x * 1.4 + bx, 26, z * 1.3), (x * 1.8 + bx * 3, 36, z * 1.7)], [(.9, .35), (.8, .3), (.5, .2), (.02, .02)], 8, smooth=16, color=lambda p: np.array((.38, .46, .2)) * (1 + .5 * noise3(p * np.array([1.4, .05, 1.4]), 7)[:, None])).tag(rough=.7, coat=.8) for x, z, bx in rng.uniform(-3, 3, (7, 3))), Mesh()) + tube([(0, -4, 0), (.3, 20, 0), (.6, 40, 0)], .35, 8, 12, (.3, .4, .15)).tag(rough=.6) + tube([(.5, 32, 0), (.52, 33, 0), (.56, 38, 0), (.6, 39, 0)], [.3, 1.15, 1.15, .3], 14, 14, (.2, .09, .04)).tag(rough=.95)

    # --- dandelion clock (seed head) and the single seed used as a glider
    def seed_m(fil=26, L=1., th=.012, sc=(.85, .8, .7)):
        m = tube([(0, 0, 0), (0, L * .62, 0)], th * L, 7, color=sc) + blob((0, -.07 * L, 0), (.035 * L, .09 * L, .035 * L), 8, (.35, .2, .08), axis="y")
        for k in range(fil):
            t = k * 2.39996; el = .15 + .5 * (k % 3) / 3; d = np.array([np.cos(t) * np.cos(el), np.sin(el), np.sin(t) * np.cos(el)]) * L * .5; b = np.array([0, L * .62, 0]); s = np.cross(d, (0, 1, 0)); s = s / np.linalg.norm(s) * .009 * L
            m = m + Mesh([b - s, b + s, b + d * .6 + s * .8 + (0, .02 * L, 0), b + d * .6 - s * .8 + (0, .02 * L, 0), b + d], [[0, 1, 2], [0, 2, 3], [3, 2, 4]]).color((.84, .83, .78))
        return m.tag(rough=.95, coat=.8)
    stem = tube([(0, -1, 0), (.8, 10, .3), (.3, 20, .2), (0, 27, 0)], [.62, .5, .45, .4], 12, 24, (.35, .42, .16)).tag(rough=.5, coat=.7); core = blob((0, 27.4, 0), (1.1, .8, 1.1), 14, (.5, .45, .3)).tag(rough=.9); head = Mesh()
    sd = seed_m(16)
    for k in range(130):
        y = 1 - 1.86 * (k + .5) / 130; t = k * 2.39996; r = np.sqrt(1 - y * y); d = np.array([r * np.cos(t), y, r * np.sin(t)]); head = head + sd.xf(d * 1. + (0, 27.6, 0), 5.2, (np.arccos(y), pi / 2 - t, 0))
    P["clock"] = stem + core + head; P["clock_bare"] = stem + core; P["glider"] = seed_m(90, 3.2, .0065, (.5, .4, .24)); P["glider"].C[:, 3] = np.minimum(P["glider"].C[:, 3], .3) if P["glider"].C.shape[1] > 3 else 1

    # --- resin drop, gems, dewdrop, berry, thorns, fibres (pickups)
    P["dew"] = blob((0, .42, 0), (.5, .46, .5), 22, (.8, .93, 1)).tag(rough=.02, coat=1)
    P["resin"] = blob((0, .5, 0), (.5, .62, .45), 20, (.95, .42, .04), shape=lambda t, a: 1 + .12 * np.sin(3 * a + t * 5)).tag(rough=.08, coat=1, glow=.12)
    P["berry"] = blob((0, .8, 0), (.8, .8, .8), 24, (.5, .02, .05)).tag(rough=.2, coat=.8) + sum((loft([(0, 1.5, 0), (.4 * np.cos(k), 1.75, .4 * np.sin(k)), (.8 * np.cos(k), 1.65, .8 * np.sin(k))], [.1, .14, .01], 6, color=(.2, .35, .08)) for k in np.arange(5) * 1.257), Mesh()).tag(rough=.6)
    P["thorn"] = loft([(0, 0, .5), (0, .05, 0), (0, .25, -.7), (0, .7, -1.3)], [.34, .24, .13, .005], 12, smooth=18, color=lambda p: mix((.3, .12, .05), (.7, .5, .3), -p[:, 2])).tag(rough=.4)
    P["fiber"] = sum((tube([(x, .1, -1), (x * 2 + .1, .3 + z, 0), (x, .1, 1)], .045, 6, 14, (.5, .6, .25)) for x, z in rng.uniform(-.15, .15, (12, 2))), Mesh()).tag(rough=.7) + tube([(-.32, .25, 0), (0, .5, 0), (.36, .25, 0), (0, .05, 0), (-.32, .25, 0)], .05, 6, 16, (.35, .4, .15)).tag(rough=.7)
    bk = blob((0, .15, 0), (.8, .16, 1.1), 18, (.33, .21, .13)); bk.P += .12 * noise3(bk.P * np.array([1.2, 1, .25]), 4)[:, None]; P["bark"] = bk.color(lambda p: (.33, .21, .13) * (1 + .7 * noise3(p * np.array([2, 1, .4]), 6)[:, None])).tag(rough=.9)
    P["chitin"] = blob((0, .1, 0), (.7, .35, .9), 20, (.3, .04, .02), shape=lambda t, a: np.where(np.sin(a) < 0, .35, 1)).tag(rough=.18, coat=1)
    P["silk"] = sum((lathe([(.42 + .05 * np.sin(k), -.45 + k * .09), (.5, -.4 + k * .09), (.42, -.35 + k * .09)], 24).xf((0, .5, 0), 1, (.06 * np.sin(k * 3), 0, .06 * np.cos(k * 5))) for k in range(10)), Mesh()).color((.95, .95, 1)).tag(rough=.35, coat=.8, glow=.1)
    P["spore"] = blob((0, .5, 0), (.45, .45, .45), 16, (.4, .95, 1), shape=lambda t, a: 1 + .1 * np.sin(a * 6) * np.sin(t * 20)).tag(rough=.6, glow=.4)
    P["nectar"] = blob((0, .5, 0), (.45, .5, .45), 18, (1, .7, .1)).tag(rough=.05, coat=1, glow=.35)
    P["larva"] = loft([(0, .5, .9), (0, .55, .5), (0, .6, 0), (0, .55, -.5), (0, .5, -.9)], [.15, .42, .5, .4, .12], 18, smooth=40, shape=lambda t, a: 1 + .06 * np.sin(t * 50), color=(.93, .85, .7)).tag(rough=.35, coat=1, glow=.06)
    P["page"] = Mesh([[x, .04 + .12 * np.sin(x * 2 + z) + .03 * z, z] for z in np.linspace(-1, 1, 9) for x in np.linspace(-.72, .72, 7)], [f for j in range(8) for i in range(6) for f in ([j * 7 + i, j * 7 + i + 7, j * 7 + i + 1], [j * 7 + i + 1, j * 7 + i + 7, j * 7 + i + 8])]).color(lambda p: mix((.85, .76, .55), (.16, .1, .08), (np.abs(np.sin(p[:, 2] * 14)) > .8) * (np.abs(p[:, 0]) < .55) * .8)).tag(rough=.9, glow=.12)
    P["stinger"] = loft([(0, .3, 1), (0, .35, .3), (0, .3, -.4), (0, .1, -1.2)], [.25, .3, .14, .005], 14, smooth=20, color=(.12, .07, .03)).tag(rough=.15, coat=1)
    P["jelly"] = blob((0, .5, 0), (.6, .5, .6), 18, (.95, .85, .5), shape=lambda t, a: 1 + .08 * np.sin(a * 4 + t * 7)).tag(rough=.05, coat=1, glow=.4)
    P["claw"] = loft([(0, .2, 1.2), (0, .5, .4), (0, .5, -.6), (0, .1, -1.4)], [(.1, .25), (.1, .3), (.06, .2), (.01, .01)], 12, smooth=24, color=(.35, .5, .12)).tag(rough=.25, coat=.8)

    # --- Mosslight stone: a leaning mossy pillar with a glowing seam, inset ring
    ms = lathe([(0, -2), (3.4, -2), (3.1, 0), (2.7, 4), (2.3, 9), (1.6, 13), (.5, 14.4), (0, 14.6)], 40); ms = Mesh(ms.P, ms.F, UV=ms.UV); ms.P[:, [0, 2]] *= np.array([1, .6]); hi = lathe(np.stack([np.interp(np.linspace(0, 1, 70), np.linspace(0, 1, 8), [0, 3.4, 3.1, 2.7, 2.3, 1.6, .5, 0]), np.interp(np.linspace(0, 1, 70), np.linspace(0, 1, 8), [-2, -2, 0, 4, 9, 13, 14.4, 14.6])], 1), 80)
    hi.P[:, 2] *= .62; hi.P += .5 * noise3(hi.P * .16, 11)[:, None] * np.array([1, .2, 1]); g = sstep(.16, .03, np.abs(np.hypot(hi.P[:, 0], (hi.P[:, 1] - 8) * .8) - 1.25)) + sstep(.14, .02, np.abs(hi.P[:, 0] + .35 * np.sin(hi.P[:, 1]))) * (hi.P[:, 1] < 6.2)
    g = np.clip(g, 0, 1) * (hi.P[:, 2] < 0); hi.color(lambda p: mix((.25, .25, .24), (.13, .2, .06), .5 + .9 * noise3(p * .3, 12))).tag(rough=.85); hi.UV2[:, 1] = g; hi.C[:, :3] = mix(hi.C[:, :3], (.4, 1, .9), g); P["mosstone"] = hi

    # --- things humans lost (huge!)
    coin = lathe([(0, 0), (11.6, 0), (12, .3), (12, 1.5), (11.6, 1.8), (10.8, 1.8), (10.5, 1.45), (0, 1.45)], 120).color((.75, .5, .22)).tag(rough=.28); P["coin"] = coin + sum((blob((np.cos(k) * 6.2, 1.5, np.sin(k) * 6.2), (.5, .35, 1.6), 10, (.8, .55, .25)).tag(rough=.25) for k in np.arange(0, 6.2, .52)), Mesh()) + blob((0, 1.4, 0), (3.4, .5, 3.4), 20, (.8, .55, .25), shape=lambda t, a: 1 + .15 * np.sin(5 * a)).tag(rough=.25); P["coin"].C[:, 3] = 0
    hexa = lambda t, a: np.cos(pi / 6) / np.cos((a % (pi / 3)) - pi / 6)
    P["pencil"] = loft([(0, 0, 0), (0, 0, -.3), (0, 0, -70)], [2.4, 2.4, 2.4], 48, shape=hexa, color=(.85, .55, .04)).tag(rough=.3) + loft([(0, 0, -70), (0, 0, -78)], [2.35, .7], 48, color=(.78, .58, .38)).tag(rough=.8) + loft([(0, 0, -78), (0, 0, -81)], [.7, .08], 24, color=(.05, .05, .06)).tag(rough=.4) + loft([(0, 0, 4), (0, 0, 0)], [2.5, 2.5], 48, shape=lambda t, a: 1 + .03 * np.sin(t * 40), color=(.6, .6, .62)).tag(rough=.25) + loft([(0, 0, 8), (0, 0, 7), (0, 0, 4)], [1.8, 2.3, 2.3], 32, color=(.8, .35, .38)).tag(rough=.9)
    btn = lathe([(0, 0), (6, 0), (6.6, .5), (6.6, 1.2), (6, 1.7), (5, 1.4), (4.4, 1.1), (0, 1.1)], 80).color((.1, .22, .5)).tag(rough=.2, coat=.6); P["button"] = btn + sum((lathe([(0, 1.13), (.75, 1.13), (.95, 1.3), (.98, 1.12)], 20).color((.02, .04, .1)).tag(rough=.6).xf((x, 0, z)) for x in (-1.5, 1.5) for z in (-1.5, 1.5)), Mesh())
    P["pin"] = tube([(0, 0, 0), (0, 0, -26)], [.32, .3], 12, color=(.75, .76, .8)).tag(rough=.12) + tube([(0, 0, -26), (0, 0, -29)], [.3, .01], 12, color=(.8, .8, .85)).tag(rough=.1) + blob((0, 0, .9), (1.5, 1.5, 1.5), 24, (.75, .05, .08)).tag(rough=.12, coat=1)
    ck = np.arange(21) * 2 * pi / 21; P["cap"] = lathe([(0, 4.4), (9, 4.4), (10.6, 4.1), (11.4, 3), (11.9, 1), (12.8, 0), (12.5, -.05), (11.4, .9), (10.8, 3), (0, 3.9)][::-1], 210, lambda t, a: 1 + .035 * np.sin(21 * a) * (t < .6) * (t > .2)).color(lambda p: mix((.62, .05, .05), (.9, .88, .82), (np.hypot(p[:, 0], p[:, 2]) < 6.5) * (p[:, 1] > 4.2))).tag(rough=.25, coat=.6)
    bx = lambda x, y, z, c, r=.7: Mesh([[i, j, k] for i in (-x, x) for j in (0, y) for k in (-z, z)], [[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
    def box(x, y, z, c, r=.7):
        m = bx(x, y, z, c); m = Mesh(m.P[m.F.ravel()], np.arange(36).reshape(-1, 3)); m.P += np.repeat(np.cross(m.P[1::3] - m.P[::3], m.P[2::3] - m.P[::3]), 3, 0) * 1e-6; return m.color(c).tag(rough=r)
    P["matchbox"] = box(14, 8, 24, (.1, .25, .5), .8) + box(14.05, 6, 20, (.25, .1, .06), .95).xf((0, 1, 0)) + box(10, 8.06, 16, (.88, .78, .5), .8) + box(5, 8.1, 8, (.75, .1, .06), .8) + sum((box(.9, 1.6, 20, (.8, .65, .42), .9).xf((x, y, -18 - z), 1, (0, r, 0)) + blob((x - np.sin(r) * 20, y + .9, -38 - z), (1.5, 1.4, 2.2), 12, (.55, .06, .04)).tag(rough=.9) for x, y, z, r in ((-6, 2, 0, .1), (1, 2, 6, -.08), (6, 2, 3, .03))), Mesh())
    P["key"] = tube([(0, 1, 6), (0, 1, -24)], 1.3, 16, color=(.72, .55, .25)).tag(rough=.3) + tube([(np.cos(a) * 6, 1, 12 + np.sin(a) * 6) for a in np.linspace(0, 2 * pi, 28)], 1.4, 14, color=(.72, .55, .25)).tag(rough=.3) + sum((box(.7, 5 + k % 2 * 2, 1.4, (.72, .55, .25), .3).xf((2.6, 1, -14 - k * 3.4), 1, (0, 0, -pi / 2)) for k in range(3)), Mesh())
    for k in ("coin", "pin", "key"): P[k].C[:, 3] = 0; P[k].UV[:, 0] = 1  # UV.x = 1 means metal
    st = P["spool"] = lathe([(0, 0), (9, 0), (9, 1.6), (4, 3), (4, 21), (9, 22.4), (9, 24), (0, 24)], 60).color((.7, .5, .3)).tag(rough=.7) + lathe([(4, 3), (7.6, 3.4), (7.8, 12), (7.6, 20.6), (4, 21)], 60).color((.7, .08, .1)).tag(rough=.8); 

    # --- web, cocoon, ant hole ring
    web = Mesh(); th = np.linspace(0, 2 * pi, 17)[:-1]
    for a in th: web = web + tube([(0, 0, 0), (np.cos(a) * 14, np.sin(a) * 14, 0)], .035, 4)
    for r in np.linspace(1.4, 13, 13):
        for a, b in zip(th, np.roll(th, -1)): m1 = (a + ((b - a) % (2 * pi)) / 2); web = web + tube([(np.cos(a) * r, np.sin(a) * r, 0), (np.cos(m1) * r * .9, np.sin(m1) * r * .9, 0), (np.cos(b) * r, np.sin(b) * r, 0)], .022, 3)
    P["web"] = web.color((.9, .93, 1)).tag(rough=.3, coat=1, glow=.12)
    P["cocoon"] = loft([(0, 7, 0), (0, 6, 0), (0, 3.4, 0), (0, .8, 0), (0, 0, 0)], [.1, 1.2, 2, 1.4, .3], 22, up=(0, 0, 1), smooth=40, shape=lambda t, a: 1 + .04 * np.sin(t * 90 + a * 3), color=(.86, .87, .92)).tag(rough=.5, coat=.9)
    nestp = lathe([(.4, 19), (1.4, 17.5), (4.6, 15.5), (6.6, 11.5), (6.3, 7), (4.4, 3), (2.1, 1.2), (1.7, 2.2), (1.5, 4)], 80, lambda t, a: 1 + .025 * np.sin(t * 70 + 1.5 * np.sin(a * 3)) + .02 * np.sin(a * 9 + t * 12))
    P["waspnest"] = nestp.color(lambda p: mix((.5, .43, .33), (.2, .16, .12), .5 + .5 * np.sin(p[:, 1] * 4.2 + 1.6 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 3)))).tag(rough=.95)
    hole = lathe([(5.2, -5), (5.0, -1), (5.4, 1.4), (6.8, 2.4), (8.8, 1.8), (12, -.6), (15, -3)], 72, lambda t, a: 1 + .06 * np.sin(5 * a) + .03 * np.sin(13 * a)); hole.P += .7 * noise3(hole.P * .35, 13)[:, None]; P["anthole"] = hole.color(lambda p: np.array((.32, .2, .11)) * (1 + .5 * noise3(p, 14)[:, None])).tag(rough=1)
    P["darkdisc"] = lathe([(0, 0), (5.6, 0)], 40).color((0, 0, 0)).tag(rough=1)

    # --- first-person weapons (grip at origin, blade towards -Z); the hand is in build_hand.py
    cord = lambda z0, z1, r, c: tube([(0, 0, z0), (0, 0, z1)], [r, r], 14, 40, c)
    def wrap(z0, z1, r, c): m = loft(np.stack([np.zeros(50), np.zeros(50), np.linspace(z0, z1, 50)], 1), np.full(50, r), 14, shape=lambda t, a: 1 + .1 * np.sin(t * 70 + a), color=c); return m.tag(rough=.9)
    P["w_dagger"] = wrap(.12, -.12, .026, (.4, .32, .16)) + loft([(0, 0, -.1), (0, 0, -.2), (0, .015, -.5), (0, .06, -.78)], [(.035, .05), (.03, .045), (.018, .03), (.001, .001)], 14, smooth=30, color=lambda p: mix((.35, .14, .06), (.8, .62, .4), (-p[:, 2] - .1) * 1.5)).tag(rough=.35, coat=.4)
    P["w_pin"] = wrap(.15, -.13, .024, (.3, .1, .08)) + blob((0, 0, .2), (.055, .055, .055), 18, (.75, .05, .08)).tag(rough=.1, coat=1) + tube([(0, 0, .1), (0, 0, -1.1)], [.013, .012], 12, color=(.75, .76, .8)).tag(rough=.1, part=1) + tube([(0, 0, -1.1), (0, 0, -1.3)], [.012, .0005], 12, color=(.85, .85, .9)).tag(rough=.08, part=1) + tube([(-.1, 0, -.14), (0, .0, -.15), (.1, 0, -.14)], [.012, .02, .012], 10, 14, (.4, .25, .12)).tag(rough=.6)
    bl = loft([(0, 0, -.12), (0, .02, -.4), (0, .07, -.8), (0, .0, -1.15), (0, -.12, -1.38)], [(.018, .05), (.016, .075), (.013, .085), (.009, .06), (.001, .001)], 16, smooth=50, shape=lambda t, a: 1 + .22 * (np.sin(a) < -.6) * np.abs(np.sin(t * 40)), color=lambda p: mix((.16, .32, .05), (.75, .85, .4), (-p[:, 2] - .1) * .8)).tag(rough=.2, coat=1)
    P["w_mantis"] = wrap(.16, -.14, .027, (.18, .13, .1)) + bl + blob((0, 0, .17), (.03, .03, .035), 14, (.42, .16, .03)).tag(rough=.25, coat=1)
    P["w_moss"] = wrap(.16, -.14, .026, (.2, .16, .2)) + loft([(0, 0, -.12), (0, 0, -.5), (0, 0, -1.0), (0, 0, -1.42)], [(.014, .06), (.013, .055), (.012, .05), (.001, .001)], 14, smooth=40, color=(.35, .9, .95)).tag(rough=.08, coat=1, glow=.8) + tube([(-.13, .03, -.17), (0, 0, -.14), (.13, .03, -.17)], [.01, .024, .01], 10, 16, (.25, .3, .25)).tag(rough=.4)
    P["w_sling"] = tube([(0, -.16, 0), (0, 0, 0)], [.024, .022], 12, 12, (.35, .22, .12)).tag(rough=.8) + tube([(0, 0, 0), (.06, .08, 0), (.085, .2, 0)], [.022, .017, .014], 10, 14, (.38, .24, .13)).tag(rough=.8) + tube([(0, 0, 0), (-.06, .08, 0), (-.085, .2, 0)], [.022, .017, .014], 10, 14, (.38, .24, .13)).tag(rough=.8) + tube([(-.085, .19, 0), (0, .17, .09), (.085, .19, 0)], .005, 6, 12, (.9, .9, .95)).tag(rough=.4)
    P["lantern"] = tube([(0, .28, 0), (.05, .33, 0), (0, .38, 0), (-.05, .33, 0), (0, .28, 0)], .008, 6, 14, (.4, .3, .15)).tag(rough=.8) + tube([(0, .27, 0), (0, .2, 0)], .01, 6, color=(.4, .3, .15)).tag(rough=.8) + mushroom(.13, .15, .11, .03, (.12, .42, .55), under=(.35, .95, 1.), stemc=(.45, .7, .75), glow=1., seed=3, gills=24).xf((0, .06, 0))
    write_glb(OUT / "props.glb", P); print(len(P), "props", sum(len(m.F) for m in P.values()), "tris"); print({k: len(m.F) for k, m in P.items() if len(m.F) > 15000})

if __name__ == "__main__": build()
