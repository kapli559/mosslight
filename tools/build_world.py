"""Sculpts the 1536 x 1536 world and decides where everything grows. 1 unit = the hero's half height; x = east, z = south."""
import json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
from meshkit import Mesh, catmull, write_glb
ROOT = Path(__file__).resolve().parent.parent / "game" / "assets"; W = ROOT / "world"; W.mkdir(parents=True, exist_ok=True)
N, C, H = 1025, 1.5, 768; rng = np.random.default_rng(2024); ax = (np.arange(N) - 512) * C; X, Z = np.meshgrid(ax, ax)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def noise(seed, wl, octv=3):
    r = np.random.default_rng(seed); o = 0; a = 1; tot = 0
    for _ in range(octv):
        k = int(2 * H / wl) + 4; g = r.random((k, k)) * 2 - 1; o = o + a * ndimage.map_coordinates(g, [(Z + H) / wl + 1.2, (X + H) / wl + 1.2], order=3); tot += a; a *= .5; wl /= 2
    return o / tot * 1.5
def dist(x, z): return np.hypot(X - x, Z - z)

POI = {  # name: x, z, clearing radius
    "wake": (-565, 535, 13), "hollow": (-470, 430, 26), "shop": (-335, 520, 26), "bounce": (-400, 315, 30), "dot": (-275, 400, 15), "bridge1": (-175, 352, 12), "shore": (48, 405, 24), "lily": (190, 300, 5),
    "picnic": (385, 575, 40), "bridge2": (222, 575, 12), "meadow": (480, 90, 26), "wasps": (640, -90, 24), "hilltop": (490, -480, 26), "mantis": (270, -235, 34), "bridge3": (92, -22, 12), "nest": (-60, 20, 30),
    "brood": (-215, -150, 18), "gate": (-265, -245, 22), "moth": (-405, -300, 26), "stone1": (-600, -190, 13), "stone2": (-235, -480, 13), "stone3": (-460, -470, 13), "stone4": (-70, -600, 13), "weaver": (-325, -625, 36), "heart": (-610, -610, 46),
    "gus": (-520, 260, 12), "island": (268, 352, 9)}
LAKE = (235, 335, 165)
RIVERS = [([(225, -768), (165, -600), (110, -420), (155, -270), (75, -130), (100, 0), (130, 110), (190, 215), (225, 290)], 12, 40, 0), ([(-768, 130), (-640, 205), (-500, 175), (-360, 215), (-265, 320), (-175, 350), (-60, 325), (60, 335), (150, 340)], 9, 15, 0), ([(240, 440), (215, 530), (232, 640), (200, 768)], 11, 0, -5)]
TRAILS = [["wake", "hollow", "shop"], ["hollow", "bounce", "gus"], ["hollow", "dot", "shore", "bridge2", "picnic", "meadow", "wasps", "hilltop"], ["dot", "bridge1", "nest", "brood", "gate", "moth", "stone1"], ["nest", "bridge3", "meadow"], ["bridge3", "mantis", "hilltop"], ["gate", "stone2", "stone4"], ["moth", "stone3", "heart"], ["stone2", "weaver", "stone3"]]

h = 13 + 7 * noise(1, 260) + 2.2 * noise(2, 60) + .55 * noise(3, 14, 2)
gl_d = np.minimum(dist(-430, -420), dist(-300, -560) * 1.1) + 45 * noise(4, 130); gloom = ss(345, 235, gl_d)
h += gloom * (6 * np.abs(noise(5, 90)) - 2)
d = dist(490, -480) + 26 * noise(6, 90); h += 158 * ss(255, 18, d) ** 1.35 + 7 * noise(7, 45) * ss(260, 160, d) * ss(20, 70, d)
meadow = ss(250, 175, dist(495, 60) + 30 * noise(8, 110)); hill = ss(265, 215, d)
h = h * (1 - .45 * meadow) + 7 * .45 * meadow
e = np.maximum(np.abs(X), np.abs(Z)) + 14 * noise(9, 80); h += 95 * ss(690, 775, e) ** 1.4
h += 27 * ss(62, 9, dist(-60, 20) + 4 * noise(10, 25))
dl = dist(*LAKE[:2]) + 24 * noise(11, 90); lk = ss(.5, 1.3, dl / LAKE[2]); h = -(17 + 16 * ss(.66, .25, dl / LAKE[2]) + 3 * noise(13, 40)) * (1 - lk) + h * lk
isl = ss(30, 8, dist(268, 352)); h = np.maximum(h, 6.5 - 44 * (1 - isl))
water = np.where(dl < LAKE[2] * 1.12, 0., -999.); water = np.where((dl < LAKE[2] * 1.12), 0., water)
fx, fz = np.zeros_like(h), np.zeros_like(h); wet = ss(1.45, 1.0, dl / LAKE[2]); q = np.stack([X.ravel(), Z.ravel()], 1)
for pts, w, s0, s1 in RIVERS:
    n = int(np.linalg.norm(np.diff(np.array(pts, float), axis=0), axis=1).sum()); k = np.arange(n); c = catmull(pts, n) + np.stack([6 * np.sin(k * .05), 6 * np.cos(k * .041)], 1) * np.sin(np.linspace(0, np.pi, n))[:, None]; dd, i = cKDTree(c).query(q, workers=-1); dd = dd.reshape(N, N); i = i.reshape(N, N)
    t = i / (n - 1); sf = (s1 + (s0 - s1) * (1 - t) ** 1.25) * (ss(1.12, 1.9, dl / LAKE[2]) if s1 == 0 else 1); ww = w * (1 + .25 * np.sin(i * .045)); r = dd / ww
    bank = sf + 1.4 + .8 * noise(12, 20); h2 = np.where(r < 1, sf - 4.2 * (1 - r ** 2) - .2, bank * ss(1, 1.35, r) + (sf - .2) * (1 - ss(1, 1.35, r))); k = ss(1.3, 4.2, r)
    lakeish = ss(1.05, .75, dl / LAKE[2]); nh = np.where(r < 1.3, h2, h2 * (1 - k) + h * k); h = np.where(r < 4.2, np.minimum(nh, np.where(lakeish > .5, h, 1e9)) * (1 - lakeish) + np.minimum(h, nh) * lakeish, h)
    on = (r < 1.32) & (dl > LAKE[2] * .8); water = np.where(on, np.maximum(water, np.where(water > -900, water, sf)), water); tan = np.gradient(c, axis=0); tan /= np.linalg.norm(tan, axis=1, keepdims=True)
    f = ss(1.32, .4, r); fx = np.where(r < 1.32, tan[i, 0] * f, fx); fz = np.where(r < 1.32, tan[i, 1] * f, fz); wet = np.maximum(wet, ss(2.4, 1.1, r))
def at(A, x, z):
    v = ndimage.map_coordinates(A, [(np.atleast_1d(z).astype(float) + H) / C, (np.atleast_1d(x).astype(float) + H) / C], order=1, mode="nearest"); return v if np.ndim(x) else float(v[0])
clear = np.zeros_like(h)
for k, (x, z, r) in POI.items():
    d0 = dist(x, z); clear = np.maximum(clear, ss(r + 9, r, d0))
    if k not in ("lily", "nest", "island", "bridge1", "bridge2", "bridge3"): y = float(at(h, x, z)); f = ss(r * 1.7, r * .55, d0); h = h * (1 - f * .85) + y * f * .85
path = np.full_like(h, 99.); ways = []
for tr in TRAILS:
    pts = []
    for a, b in zip(tr, tr[1:]):
        a, b = np.array(POI[a][:2], float), np.array(POI[b][:2], float); n = max(2, int(np.linalg.norm(b - a) / 55)); s = np.array([-(b - a)[1], (b - a)[0]]) / np.linalg.norm(b - a)
        for k in range(n): t = k / n; pts.append(a + (b - a) * t + s * rng.normal(0, 13) * (0 < k))
    pts.append(np.array(POI[tr[-1]][:2], float)); cur = catmull(pts, 1600); ways.append(np.round(cur[::12], 1).tolist()); path = np.minimum(path, cKDTree(cur).query(q, workers=-1)[0].reshape(N, N))
pm = ss(8, 3, path); h -= pm * .35; bank = ndimage.gaussian_filter(h, 2.2); h = h * (1 - pm * .8) + bank * pm * .8
wd = np.where(water > -900, water - h, -9.); gy, gx = np.gradient(h, C); slope = np.hypot(gx, gy)
near_water = ndimage.maximum_filter((wd > .1).astype(np.float32), 5)

h.astype("<f4").tofile(W / "height.bin"); water.astype("<f4").tofile(W / "water.bin")
np.stack([gloom, np.maximum(meadow, hill * .75), np.maximum(pm, clear * .8), np.clip(wet, 0, 1)], -1).clip(0, 1).__mul__(255).astype(np.uint8).tofile(W / "mask.bin")
# water surface mesh, flow direction in the vertex colour
s = 2; w2 = water[::s, ::s]; ok = w2 > -900; keep = ok[:-1, :-1] & ok[1:, :-1] & ok[:-1, 1:] & ok[1:, 1:]; idx = np.arange(w2.size).reshape(w2.shape); a, b, c, d2 = idx[:-1, :-1][keep], idx[:-1, 1:][keep], idx[1:, :-1][keep], idx[1:, 1:][keep]
F = np.vstack([np.stack([a, c, b], 1), np.stack([b, c, d2], 1)]); u, inv = np.unique(F, return_inverse=True); wm = Mesh(np.stack([X[::s, ::s].ravel()[u], w2.ravel()[u], Z[::s, ::s].ravel()[u]], 1), inv.reshape(-1, 3))
wm.C[:, 0] = .5 + .5 * fx[::s, ::s].ravel()[u]; wm.C[:, 1] = .5 + .5 * fz[::s, ::s].ravel()[u]; write_glb(W / "water.glb", {"water": wm})

# ------------------------------------------------ where things grow
patch = .5 + .5 * noise(20, 75); patch2 = .5 + .5 * noise(21, 38); patch3 = .5 + .5 * noise(22, 50); dry = (1 - near_water) * (1 - ss(.9, 1.5, slope)); free = dry * (1 - ss(7.5, 3.5, path)) * (1 - clear); forest = (1 - gloom) * (1 - meadow) * (1 - hill); inside = ss(745, 735, np.maximum(np.abs(X), np.abs(Z)))
bins, recs, solids, off = [], [], [], 0
trees = []; tr = []
cand = rng.uniform(-735, 735, (6000, 2)); wt = at(np.clip(forest * 1.0 + gloom * 1.0 + .0, 0, 1) * dry * (1 - ss(17, 9, path)) , cand[:, 0], cand[:, 1])
pp = np.array([p[:2] for p in POI.values()]); pr = np.array([p[2] for p in POI.values()])
for (x, z), w in zip(cand, wt):
    if w < .6 or (np.hypot(*(pp - (x, z)).T) < pr + 26).any(): continue
    if tr and (np.hypot(*(np.array(tr) - (x, z)).T) < 74).any(): continue
    tr.append((x, z))
tr = np.array(tr); tree_d = cKDTree(tr).query(q, workers=-1)[0].reshape(N, N); free *= ss(20, 30, tree_d); print("trees", len(tr))

def basis(x, z, scale, yaw, tilt=0., align=0., sink=0., roll=None):
    n = len(x); nx, nz = -at(gx, x, z) * align, -at(gz_, x, z) * align; up = np.stack([nx, np.ones(n), nz], 1)
    if tilt: up += rng.normal(0, tilt, (n, 3)) * (1, 0, 1)
    up /= np.linalg.norm(up, axis=1, keepdims=True); f = np.stack([np.cos(yaw), np.zeros(n), np.sin(yaw)], 1); r = np.cross(up, f); r /= np.linalg.norm(r, axis=1, keepdims=True); f = np.cross(r, up); sc = np.broadcast_to(np.asarray(scale, float).reshape(n, -1), (n, 3))
    M = np.zeros((n, 3, 4)); M[:, :, 0] = r * sc[:, :1]; M[:, :, 1] = up * sc[:, 1:2]; M[:, :, 2] = f * sc[:, 2:3]; M[:, 0, 3] = x; M[:, 2, 3] = z; M[:, 1, 3] = at(h, x, z) - sink * sc[:, 1]; return M
gz_ = gy
BOX = {}  # size of every model, to keep solid things off the trails
for f_ in (W.parent / "models").glob("*.glb"):
    b_ = f_.read_bytes(); j_ = json.loads(b_[20:20 + int.from_bytes(b_[12:16], "little")])
    for nd in j_["nodes"]:
        if "mesh" in nd: a_ = j_["accessors"][j_["meshes"][nd["mesh"]]["primitives"][0]["attributes"]["POSITION"]]; BOX[nd["name"]] = np.array([a_["min"], a_["max"]])
def off_trail(mesh, m, gap=3.0):
    (x0, y0, z0), (x1, y1, z1) = BOX[mesh]; g_ = np.stack(np.meshgrid(np.linspace(x0, x1, 7), [y0, y1], np.linspace(z0, z1, 7)), -1).reshape(-1, 3) @ m[:, :3].T + m[:, 3]
    return float(at(path, g_[:, 0], g_[:, 2]).min()) > gap
def emit(mat, meshes, M, far, chunk=96, shadow=1, near=0, pick=None):
    global off
    pick = rng.integers(0, len(meshes), len(M)) if pick is None else pick; cx = np.floor((M[:, 0, 3] + H) / chunk).astype(int); cz = np.floor((M[:, 2, 3] + H) / chunk).astype(int); key = pick * 10 ** 6 + cx * 1000 + cz; o = np.argsort(key, kind="stable"); M, key = M[o], key[o]; u, st, ct = np.unique(key, return_index=True, return_counts=True)
    for k, s0, c0 in zip(u, st, ct):
        b = M[s0:s0 + c0]; ctr = b[:, :, 3].mean(0); b = b.copy(); b[:, :, 3] -= ctr; recs.append([mat, meshes[k // 10 ** 6], *[round(float(v), 2) for v in ctr], off, int(c0), near, far, shadow]); bins.append(b.astype("<f4").ravel()); off += c0 * 12
def grow(mat, meshes, per, field, scale, far, chunk=96, tilt=.08, align=.5, sink=0., shadow=1, solid=None, wide=None, cluster=None):
    n = int((2 * 745) ** 2 / per)
    if cluster: cn, cr = cluster; c0 = rng.uniform(-745, 745, (n // cn, 2)); p = (c0[:, None] + rng.normal(0, cr, (len(c0), cn, 2))).reshape(-1, 2).clip(-745, 745)
    else: p = rng.uniform(-745, 745, (n, 2))
    p = p[rng.random(len(p)) < at(field, p[:, 0], p[:, 1])]; x, z = p.T; sc = rng.uniform(*scale, len(x))
    if wide: sc = np.stack([sc * rng.uniform(*wide, len(x)), sc, sc * rng.uniform(*wide, len(x))], 1)
    M = basis(x, z, sc, rng.uniform(0, 6.283, len(x)), tilt, align, sink); pick = rng.integers(0, len(meshes), len(x))
    if solid: ok = np.array([off_trail(meshes[k], m) for m, k in zip(M, pick)], bool); M, pick = M[ok], pick[ok]
    emit(mat, meshes, M, far, chunk, shadow, pick=pick)
    if solid:
        for m, k in zip(M, pick): solids.append([meshes[k], solid, *[round(float(v), 4) for v in m.ravel()]])
    print(f"{meshes[0]:28s} {len(x):7d}"); return p

g1 = "grass_medium_01_"; g2 = "grass_medium_02_"; light = np.clip(forest + meadow + hill * .8, 0, 1); thick = ss(.46, .62, patch); mthick = ss(.32, .5, patch)
grow("grass_medium_01", [g1 + k for k in ("tall_a", "tall_b", "tall_c")], 34, free * np.clip(forest * thick + meadow * mthick * 1.0 + hill * .3 * thick + gloom * .05, 0, 1), (48, 82), 430, 96, .12)
grow("grass_medium_01", [g1 + k for k in ("mid_a", "mid_b", "mid_c", "small_a")], 62, free * np.clip(forest * ss(.4, .6, patch) + meadow * ss(.25, .45, patch) + hill * .55, 0, 1), (30, 56), 190, 96)
grow("grass_medium_02", [g2 + k for k in "abcde"], 150, free * np.clip(forest * ss(.5, .62, patch3) + meadow * .8 * ss(.4, .6, patch3) + ss(.35, .7, wet) * .9 + gloom * .12, 0, 1), (42, 78), 330, 96)
grow("bermuda", ["bermuda_patch_a", "bermuda_patch_b"], 16, free * np.clip(forest * ss(.35, .6, patch2) + meadow * .95 + hill * .9, 0, 1), (.7, 1.4), 80, 48, .05, .9, shadow=0)
grow("moss_01", ["moss_patch_a", "moss_patch_b", "moss_patch_c"], 5, dry * (1 - ss(5.5, 2.5, path)) * np.clip(forest * ss(.42, .66, patch3) * 1.0 + gloom * ss(.36, .6, patch3) + clear * .15 + ss(34, 20, tree_d) * .8, 0, 1), (.38, .95), 62, 48, .05, 1., shadow=0)
grow("shrub_sorrel_01", ["shrub_sorrel_01_" + k for k in "abcdefghij"], 26, dry * (1 - ss(6, 3, path)) * np.clip(forest * ss(.5, .7, patch2) + gloom * .25 * ss(.5, .7, patch2) + clear * .12, 0, 1), (40, 85), 130, 96, .1)
grow("weed_plant_02", ["weed_plant_02_" + k for k in "abcde"], 420, free * np.clip(forest * .8 + meadow * .5 + wet * .4, 0, 1), (45, 80), 260, 192, .1, .8)
grow("nettle_plant", ["nettle_plant_" + k for k in ("tall_a", "tall_b", "medium_a", "medium_b", "small_a")], 260, free * forest * ss(.55, .7, patch3), (60, 120), 260, 192, .1, .3, cluster=(9, 9))
grow("periwinkle_plant", ["periwinkle_plant_0" + k for k in "123456"], 1100, free * np.clip(forest * .8 + meadow * .3, 0, 1), (42, 75), 330, 192, .1, .3)
grow("celandine_01", ["celandine_01_" + k for k in "abcde"], 330, free * np.clip(meadow * .9 + forest * .3 * ss(.5, .7, patch2), 0, 1), (45, 85), 260, 192)
grow("dandelion_01", ["dandelion_01_" + k for k in "abcde"], 420, free * np.clip(meadow + hill * .7, 0, 1), (55, 90), 330, 192, .08, .6)
grow("flower_empodium", ["flower_empodium_" + k for k in "abcd"], 300, free * np.clip(meadow * .9 + hill * .3, 0, 1), (50, 85), 260, 192)
grow("fern_02", ["fern_02_" + k for k in "abcd"], 900, free * np.clip(forest * .7 + gloom, 0, 1), (42, 88), 560, 192, .06, .2)
grow("leaf", ["leaf_" + k for k in "abcdef"], 62, dry * (1 - .6 * pm) * np.clip(forest * .8 + gloom * .9 + meadow * .03, 0, 1) * (1 - .7 * clear), (.45, 1.0), 190, 96, .16, 1., .02)
grow("stone_01", ["stone_01"], 34, (1 - ss(1.2, 2, slope)) * np.clip(.25 + wet * .7 + pm * .5, 0, 1), (4, 16), 110, 48, .5, 1., .012, shadow=0)
grow("stone_01", ["stone_01"], 900, dry * (1 - pm) * (1 - clear) * (1 - .9 * thick * np.clip(forest + meadow, 0, 1)), (22, 60), 260, 192, .4, 1., .015, solid="hull")
grow("bark_debris_01", ["bark_debris_01_" + k for k in "abcd"], 1500, free * np.clip(forest + gloom, 0, 1), (22, 46), 260, 192, .12, 1., .01, solid="mesh")
grow("dry_branches_medium_01", ["dry_branches_medium_01_" + k for k in "abc"], 3200, free * np.clip(forest + gloom, 0, 1), (30, 62), 420, 384, .05, 1., .0, solid="mesh")
grow("rock_moss_set_01", ["rock_moss_set_01_rock0" + k for k in "123456"], 7500, free * np.clip(forest + gloom * .9 + hill + meadow * .25, 0, 1), (3, 8), 700, 384, .15, .8, .12, solid="hull")
grow("rock_moss_set_02", ["rock_moss_set_02_rock" + k for k in ("07", "08", "09", "10", "11", "12", "13")], 2600, dry * (1 - ss(9, 4, path)) * (1 - clear) * np.clip(.35 + wet + hill * .6, 0, 1), (2.5, 7), 420, 384, .2, .9, .08, solid="hull")
grow("prop", ["shroom_brown_a", "shroom_brown_b"], 5200, free * forest, (.7, 1.5), 420, 384, .08, .1, 0, solid="bounce_soft")
grow("prop", ["shroom_red_a", "shroom_red_b", "shroom_red_c"], 7800, free * np.clip(forest + gloom * .25 + meadow * .15, 0, 1), (.7, 1.3), 560, 384, .06, .1, 0, solid="bounce")
grow("prop", ["cluster_pale", "shroom_pale_a", "shroom_pale_b"], 850, free * np.clip(forest + gloom * .3, 0, 1), (.8, 1.8), 220, 192, .08, .2, solid="mesh")
grow("prop", ["cluster_glow", "shroom_glow_b"], 330, dry * (1 - ss(5, 2.5, path)) * (1 - clear * .6) * gloom, (.8, 1.9), 300, 192, .08, .2, solid="mesh")
gp = grow("prop", ["shroom_glow_a", "shroom_glow_c"], 1500, free * gloom, (.8, 1.9), 600, 192, .06, .1, 0, solid="bounce")
grow("clock", ["clock"], 1700, free * np.clip(meadow * .9 + hill * .5, 0, 1), (.7, 1.15), 420, 192, .05, .1)
# --------- glowing and giant-leaved plants
grove = ss(.68, .8, .5 + .5 * noise(23, 130)) * forest; glowy = np.clip(gloom + grove, 0, 1); soft = dry * (1 - ss(5, 2.5, path)); cl = 1 - clear * .75
grow("curlfan", ["curlfan_a", "curlfan_b", "curlfan_c"], 330, free * np.clip(gloom + grove * .7, 0, 1), (.7, 1.25), 330, 192, .06, .2, shadow=0, cluster=(6, 6))
lb = grow("lanternbell", ["lanternbell_a", "lanternbell_b"], 520, soft * cl * glowy, (.8, 1.7), 420, 192, .05, .2, shadow=0)
grow("orbs", ["orbs_a", "orbs_b"], 330, soft * cl * np.clip(glowy + wet * .15 * forest, 0, 1), (.8, 1.6), 300, 192, .06, .3, shadow=0, cluster=(4, 5))
grow("starflower", ["starflower_a", "starflower_b"], 210, soft * cl * glowy, (.7, 1.5), 230, 96, .12, .9, shadow=0, cluster=(5, 6))
grow("glowtuft", ["glowtuft_a", "glowtuft_b"], 13, soft * np.clip(gloom * ss(.3, .55, patch) + grove * .6, 0, 1), (.7, 1.6), 150, 48, .1, .8, shadow=0)
grow("lightmoss", ["lightmoss"], 9, dry * (1 - ss(3.5, 1.5, path)) * np.clip(gloom * ss(.4, .6, patch2) + grove * .8, 0, 1), (.7, 1.25), 75, 48, .05, 1., shadow=0)
grow("fiddle", ["fiddle_a", "fiddle_b"], 700, soft * cl * np.clip(gloom + forest * .5, 0, 1), (.7, 1.6), 420, 192, .06, .2)
grow("broadleaf", ["broadleaf_a", "broadleaf_b", "broadleaf_c"], 1300, free * np.clip(gloom + forest * .8 + wet * .3, 0, 1), (.7, 1.35), 560, 384, .05, .15)
grow("calathea_orbifolia_01", ["calathea_orbifolia_01_" + k for k in "abcde"], 520, free * np.clip(gloom * .7 + forest * ss(.35, .6, patch2), 0, 1), (30, 58), 330, 192, .06, .4)
grow("anthurium_botany_01", ["anthurium_botany_01_a", "anthurium_botany_01_b", "anthurium_botany_01_c", "anthurium_botany_04_d", "anthurium_botany_05_e"], 2100, free * np.clip(gloom * .8 + forest * .7, 0, 1), (30, 56), 330, 192, .06, .4)
grow("crystalline_iceplant", ["crystalline_iceplant_" + k for k in "abcdefgh"], 420, soft * np.clip(wet * .8 + hill * .5 + gloom * .3, 0, 1), (32, 62), 190, 96, .08, .9)
grow("flower_gazania", ["flower_gazania_" + k for k in "defgh"], 420, free * np.clip(meadow * .9 + hill * .35, 0, 1), (5, 10), 300, 192, .06, .5)
n = 150; x, z = rng.uniform(-735, 735, (2, 1500)); k = rng.random(1500) < at(free * np.clip(forest + gloom * .5, 0, 1), x, z); x, z = x[k][:n], z[k][:n]; pk = rng.integers(0, 4, len(x)); Q = basis(x, z, rng.uniform(34, 60, len(x)), rng.uniform(0, 6.28, len(x)), .05, .1)
emit("pachira_bark", ["pachira_aquatica_01_bark_" + k for k in "abcd"], Q, 620, 384, pick=pk); emit("pachira_aquatica_01", ["pachira_aquatica_01_leaves_" + k for k in "abcd"], Q, 620, 384, pick=pk)
for m, k in zip(Q, pk): solids.append(["pachira_aquatica_01_bark_" + "abcd"[k], "mesh", *[round(float(v), 4) for v in m.ravel()]])
# --------- life under water
deep = np.where(water > -900, water - h, 0) * (dl < LAKE[2] * 1.1); uw = lambda a, b, c=99., e=100.: ss(a, b, deep) * (1 - ss(c, e, deep)); reefs = ss(.42, .62, patch3)
grow("kelp", ["kelp_a"], 90, uw(14, 20) * ss(.4, .6, patch2), (.55, .95), 260, 96, .04, 0, shadow=0, cluster=(7, 5))
grow("kelp", ["kelp_b"], 80, uw(7, 10, 24, 30) * ss(.3, .55, patch), (.5, .9), 200, 96, .05, 0, shadow=0, cluster=(5, 4))
grow("seagrass", ["seagrass_a", "seagrass_b"], 9, uw(1.6, 3.5, 22, 30) * ss(.3, .5, patch2), (.6, 1.3), 130, 48, .08, .6, shadow=0)
grow("seafan", ["seafan_a", "seafan_b"], 130, uw(6, 10) * reefs, (.7, 1.5), 220, 96, .08, .3, shadow=0, cluster=(4, 5))
grow("anemone", ["anemone_a", "anemone_b"], 110, uw(5, 9) * reefs, (.6, 1.3), 180, 96, .05, .8, shadow=0, cluster=(4, 4))
grow("lambis_shell", ["lambis_shell"], 420, uw(3, 6), (24, 60), 220, 96, .4, .9, .0, solid="mesh")
grow("rock_moss_set_02", ["rock_moss_set_02_rock" + k for k in ("07", "08", "09", "10", "11")], 700, uw(6, 10), (2.5, 8), 320, 192, .3, .9, .1, solid="hull")
clams = []
for x, z in rng.uniform(-150, 150, (900, 2)) + LAKE[:2]:
    if len(clams) < 16 and 9 < float(at(deep, x, z)) and all(np.hypot(x - c_[0], z - c_[2]) > 28 for c_ in clams): clams.append([round(float(x), 1), round(float(at(h, x, z)), 2), round(float(z), 1), round(float(rng.uniform(0, 6)), 2)])
# lake dressing
def ring(n, r0, r1, jitter=0): a = rng.uniform(0, 6.283, n); r = rng.uniform(r0, r1, n); return LAKE[0] + np.cos(a) * r, LAKE[1] + np.sin(a) * r
x, z = ring(900, 90, 215); dep = -at(h, x, z); k = (dep > -.6) & (dep < 3.2) & (at(water, x, z) == 0) & (at(clear, x, z) < .2); M = basis(x[k], z[k], rng.uniform(.6, 1.05, k.sum()), rng.uniform(0, 6, k.sum())); emit("prop", ["reed"], M, 500, 192); print("reeds", k.sum())
lx, lz = ring(420, 0, 150); k = (at(h, lx, lz) < -2.5) & (at(noise(30, 60), lx, lz) > .02); lx, lz = lx[k], lz[k]; sel = []
for i in range(len(lx)):
    if all(np.hypot(lx[i] - lx[j], lz[i] - lz[j]) > 19 for j in sel): sel.append(i)
path_l = [(75, 392), (92, 380), (110, 368), (126, 352), (143, 338), (160, 324), (176, 312), (190, 300), (207, 308), (222, 320), (238, 332), (250, 343)]  # stepping pads from the shore to the island
lx, lz = np.append(lx[sel], [p[0] for p in path_l]), np.append(lz[sel], [p[1] for p in path_l]); M = basis(lx, lz, np.append(rng.uniform(.6, 1.2, len(sel)), np.full(len(path_l), .95)), rng.uniform(0, 6, len(lx))); M[:, 1, 3] = .02; emit("prop", ["lilypad"], M, 600, 192)
st = M.copy(); dp = -at(h, st[:, 0, 3], st[:, 2, 3]) + .3; st[:, :, 0] = st[:, :, 0] / np.linalg.norm(st[:, :, 0], axis=1, keepdims=True) * 1.6; st[:, :, 2] = st[:, :, 2] / np.linalg.norm(st[:, :, 2], axis=1, keepdims=True) * 1.6; st[:, 1, 1] = dp; st[:, 1, 3] = -dp + .1; emit("stem", ["lilystem"], st, 260, 192, 0)
for m in M: solids.append(["lilypad", "mesh", *[round(float(v), 4) for v in m.ravel()]])
f = rng.random(len(lx)) < .4; F2 = M[f].copy(); F2[:, 1, 3] = .15; F2[:, 0, 3] += 5; emit("prop", ["lily"], F2, 500, 192); print("lily pads", len(lx)); lilies = F2[:, :, 3]
# trees
n = len(tr); sc = rng.uniform(.8, 1.35, n); pick = rng.integers(0, 3, n); M = basis(tr[:, 0], tr[:, 1], np.stack([sc, np.ones(n), sc], 1), rng.uniform(0, 6.28, n)); M[:, 1, 3] -= 1.5; ok = np.array([off_trail("trunk_" + "abc"[k], m) for m, k in zip(M, pick)]); M, pick, tr = M[ok], pick[ok], tr[ok]; g = at(gloom, tr[:, 0], tr[:, 1])
emit("trunk", ["trunk_a", "trunk_b", "trunk_c"], M[g < .5], 2600, 512, pick=pick[g < .5]); emit("trunk_dark", ["trunk_a", "trunk_b", "trunk_c"], M[g >= .5], 2600, 512, pick=pick[g >= .5])
for m, k in zip(M, pick): solids.append([["trunk_a", "trunk_b", "trunk_c"][k], "mesh", *[round(float(v), 4) for v in m.ravel()]])
cm = np.repeat(M, 2, 0)[rng.random(2 * len(M)) < .72]; cm[:, :, :3] = 0; s0 = rng.uniform(.65, 1.1, len(cm)); yw = rng.uniform(0, 6.28, len(cm)); cm[:, 0, 0] = cm[:, 2, 2] = s0 * np.cos(yw); cm[:, 0, 2] = s0 * np.sin(yw); cm[:, 2, 0] = -s0 * np.sin(yw); cm[:, 1, 1] = s0; cm[:, 1, 3] += rng.uniform(235, 390, len(cm)); cm[:, 0, 3] += rng.normal(0, 38, len(cm)); cm[:, 2, 3] += rng.normal(0, 38, len(cm))
# open the leaf roof wherever its shadow would fall on an important clearing, so sunbeams land there
lx2, lz2 = cm[:, 0, 3] + cm[:, 1, 3] / np.tan(np.radians(56)) * .788, cm[:, 2, 3] + cm[:, 1, 3] / np.tan(np.radians(56)) * .616; open_ = np.ones(len(cm), bool)
for x0, z0, r0 in ((480, 60, 330), (-470, 430, 130), (235, 335, 210), (-335, 520, 110), (490, -480, 170), (-400, 315, 110), (-60, 20, 130), (-565, 535, 100), (385, 575, 130), (270, -235, 120), (48, 405, 110)): open_ &= np.hypot(lx2 - x0, lz2 - z0) > r0
print("canopies", open_.sum(), "of", len(cm)); emit("canopy", ["canopy_a", "canopy_b"], cm[open_], 2600, 512)
sh = []  # bracket fungus on trunks
for m, r in zip(M, sc):
    for _ in range(rng.integers(0, 5)):
        a = rng.uniform(0, 6.28); y = rng.uniform(10, 60); R = 19 * r; q0 = np.zeros((3, 4)); s1 = rng.uniform(.7, 1.4); d0 = np.array([np.cos(a), 0, np.sin(a)]); q0[:, 2] = -d0 * s1; q0[1, 1] = s1; q0[:, 0] = np.cross([0, 1, 0], -d0) * s1; q0[:, 3] = m[:, 3] + d0 * R + (0, y, 0); sh.append(q0)
sp = rng.integers(0, 2, len(sh)); emit("prop", ["shelf_a", "shelf_b"], np.array(sh), 420, 384, pick=sp)
for m, k in zip(sh, sp): solids.append(["shelf_" + "ab"[k], "mesh", *[round(float(v), 4) for v in m.ravel()]])

# --------- big side branches you can climb to, with leaves, vines and lookout nests
from build_patches import read as models_
TR = models_("props"); LIMB = json.loads((W / "limbs.json").read_text()); lm, lv, nests = {"a": [], "b": []}, [], []
def trunk_at(k, m, y):  # middle and radius of a trunk at a height
    P = TR["trunk_" + "abc"[k]].P @ m[:, :3].T + m[:, 3]; r = P[np.abs(P[:, 1] - y) < 9]; c = r.mean(0); return c, np.hypot(r[:, 0] - c[0], r[:, 2] - c[2]).mean()
for i, (m, k) in enumerate(zip(M, pick)):
    y0 = m[1, 3]; a0 = rng.uniform(0, 6.28); nl = rng.integers(1, 4)
    for j in range(nl):
        a = a0 + j * 2.3 + rng.normal(0, .3); y = y0 + (rng.uniform(30, 44) if j == 0 else rng.uniform(55, 120)); c, R = trunk_at(k, m, y); s1 = rng.uniform(.8, 1.15); t = "ab"[rng.integers(0, 2)]; d0 = np.array([np.cos(a), 0, np.sin(a)]); q0 = np.zeros((3, 4)); q0[:, 2] = -d0 * s1; q0[1, 1] = s1; q0[:, 0] = np.cross([0, 1, 0], -d0) * s1; q0[:, 3] = (c[0], y, c[2]) + d0 * (R - 1.5)
        L = np.array(LIMB["limb_" + t]); W3 = L[:, :3] @ q0[:, :3].T + q0[:, 3]
        if np.abs(W3[:, [0, 2]]).max() > 730 or (W3[8:, 1] - at(h, W3[8:, 0], W3[8:, 2])).min() < 14: continue
        lm[t].append(q0); solids.append(["limb_" + t, "mesh", *[round(float(v), 4) for v in q0.ravel()]])
        for _ in range(rng.integers(2, 6)):
            n_ = rng.integers(14, 58); p_ = W3[n_]; gap = p_[1] - float(at(h, p_[0], p_[2])) - 1.5; z = [ln for ln in (0, 1, 2) if (59, 36, 21)[ln] < gap * 1.15]
            if z: ln = z[0]; s2 = min(1.0, gap / (59, 36, 21)[ln]) * rng.uniform(.75, 1.); v = np.zeros((3, 4)); w_ = rng.uniform(0, 6.28); v[0, 0] = v[2, 2] = s2 * np.cos(w_); v[0, 2] = s2 * np.sin(w_); v[2, 0] = -v[0, 2]; v[1, 1] = s2; v[:, 3] = p_ - (0, L[n_, 3] * s1 * .7, 0); lv.append((ln, v))
        if j == 0: nests.append((W3[26], L[26, 3] * s1, a))
for t in "ab": Q = np.array(lm[t]); emit("trunk", ["limb_" + t], Q, 1500, 384); emit("branchleaf", ["limbleaf_" + t], Q, 620, 384)
emit("vine", ["vine_a", "vine_b", "vine_c"], np.array([v for _, v in lv]), 420, 192, pick=np.array([k for k, _ in lv])); print("limbs", len(lm["a"]) + len(lm["b"]), "vines", len(lv))
look = []  # spread the lookout nests over the map
for x, z in ((-430, 380), (-250, 470), (30, 470), (420, 480), (-520, 120), (-180, 60), (560, 300), (330, -120), (-330, -390), (-560, -520), (380, -380), (-90, -420)):
    o = sorted(nests, key=lambda n_: np.hypot(n_[0][0] - x, n_[0][2] - z))
    for p_, r_, a in o[:1]:
        if any(np.hypot(p_[0] - l[0], p_[2] - l[2]) < 60 for l in look): continue
        v = np.zeros((3, 4)); v[0, 0] = v[1, 1] = v[2, 2] = 1; v[:, 3] = p_ + (0, r_ - .9, 0); emit("prop", ["podium"], v[None], 900, 384); solids.append(["podium", "mesh", *[round(float(q_), 4) for q_ in v.ravel()]]); look.append([round(float(q_), 2) for q_ in p_ + (0, r_ - .3, 0)])
print("lookouts", len(look))

# --------- hand-placed landmarks: mat, mesh, x, z, scale, yaw, sink(units), collision
FIX = [("tree_stump_01", "tree_stump_01", -335, 548, 30, .4, 1, "mesh"), ("tree_stump_02", "tree_stump_02", -400, 290, 24, 1.2, .5, "mesh"), ("dead_tree_trunk_02", "dead_tree_trunk_02", -500, 360, 40, .9, 6, "mesh"), ("dead_tree_trunk_02", "dead_tree_trunk_02", 20, 480, 38, 2.4, 5, "mesh"), ("dead_tree_trunk_02", "dead_tree_trunk_02", -160, -60, 42, .2, 7, "mesh"), ("dead_tree_trunk_02", "dead_tree_trunk_02", -540, -330, 44, 2.0, 7, "mesh"),
       ("dead_tree_trunk", "dead_tree_trunk", -175, 352, 23, 1.45, None, "mesh"), ("dead_tree_trunk", "dead_tree_trunk", 222, 575, 25, .1, None, "mesh"), ("dead_tree_trunk", "dead_tree_trunk", 92, -22, 25, .3, None, "mesh"),
       ("root_cluster_01", "root_cluster_01", -294, -221, 24, .8, 2, "mesh"), ("root_cluster_01", "root_cluster_01", -230, -264, 24, 3.6, 2, "mesh"), ("root_cluster_01", "root_cluster_01", -430, -640, 22, 2.8, 2, "mesh"), ("root_cluster_01", "root_cluster_01", -640, 60, 20, 1.8, 2, "mesh"), ("boulder_01", "boulder_01", 455, -520, 16, .5, 2, "mesh"), ("boulder_01", "boulder_01", 540, -455, 12, 2.5, 2, "mesh"), ("boulder_01", "boulder_01", 90, 300, 14, 1.0, 3, "mesh"), ("boulder_01", "boulder_01", 330, -190, 17, 2.0, 3, "mesh"), ("boulder_01", "boulder_01", -20, 200, 18, .4, 4, "mesh"),
       ("tree_stump_02", "tree_stump_02", -610, -650, 78, .3, 3, "mesh"), ("tree_stump_01", "tree_stump_01", 620, 330, 46, 1.3, 2, "mesh"), ("pine_roots", "pine_roots_a", -430, -330, 44, .3, 1, "mesh"), ("pine_roots", "pine_roots_b", -230, 250, 40, 1.6, 1, "mesh"), ("single_root", "single_root", -330, -240, 38, .9, 1, "mesh"), ("single_root", "single_root", -560, -480, 40, 2.2, 1, "mesh")]
for i in range(11): a = i * 2 * np.pi / 11; FIX.append(("prop", "shroom_glow_b" if i % 2 else "shroom_pale_a", -565 + 9 * np.cos(a), 535 + 9 * np.sin(a), .8 + .3 * (i % 3), a, 0, "mesh"))
# the climb: ever higher bouncy caps up to the bounce-grove stump
for i, (x, z, s1) in enumerate([(-418, 330, .75), (-407, 322, 1.0), (-395, 314, 1.35), (-380, 330, .9), (-425, 312, .8)]): FIX.append(("prop", "shroom_red_a", x, z, s1, i, 0, "bounce"))
for i, (x, z, s1) in enumerate([(-575, -585, 1.0), (-590, -592, 1.5), (-640, -580, 1.2), (-655, -596, 1.7)]): FIX.append(("prop", "shroom_glow_c", x, z, s1, i, 0, "bounce"))
for x, z, s1 in ((478, -470, 1.15), (503, -472, 1.25), (497, -496, 1.05), (474, -494, 1.1)): FIX.append(("clock", "clock", x, z, s1, x, 0, None))
fixed_top = {}
for mat, mesh, x, z, s1, yaw, sink, col in FIX:
    for d_ in range(0, 60, 3 if col == "mesh" and sink is not None else 99):  # step aside until the trail is free (bridges stay)
        spots = [(x + d_ * np.cos(a_), z + d_ * np.sin(a_)) for a_ in np.arange(0, 6.28, .4)]; free_ = [v for v in spots if off_trail(mesh, basis(np.array([v[0]]), np.array([v[1]]), np.array([s1]), np.array([yaw]))[0])]
        if free_: print("moved", mesh, d_) if d_ else None; x, z = free_[0] if d_ else (x, z); break
    M = basis(np.array([x]), np.array([z]), np.array([s1]), np.array([yaw]))
    if sink is None: b = [at(h, x + np.cos(yaw) * k, z + np.sin(yaw) * k) for k in (-26, 26)]; M[0, 1, 3] = float(max(np.max(b), at(water, x, z) + 1.0)) - 1.2; ang = np.arctan2(b[1] - b[0], 60) * .0
    elif mesh.startswith("root_cluster"): a_ = np.arange(0, 6.28, .4); r_ = np.abs(BOX[mesh][:, [0, 2]]).max() * s1 * .8; M[0, 1, 3] = at(h, x + np.cos(a_) * r_, z + np.sin(a_) * r_).min() - sink * .5  # comes with a slab of soil: keep its rim buried
    else: M[0, 1, 3] -= sink
    emit(mat, [mesh], M, 2600 if s1 > 18 else 700, 384); solids += [[mesh, col, *[round(float(v), 4) for v in M[0].ravel()]]] if col else []

# --------- pickups that can be gathered again and again
pick = []
def drops(kind, n, field, tries=60000):
    p = rng.uniform(-730, 730, (tries, 2)); p = p[rng.random(tries) < at(field, *p.T)][:n]
    for x, z in p: pick.append([kind, round(float(x), 1), round(float(at(h, x, z)), 2), round(float(z), 1)])
start = ss(230, 120, dist(-440, 440)); fr2 = dry * (1 - ss(1.2, .2, path) * .5)
drops("fiber", 150, fr2 * light * (.25 + start)); drops("dew", 170, fr2 * np.clip(.25 + wet + start, 0, 1)); drops("berry", 110, fr2 * forest * .4); drops("thorn", 70, fr2 * forest * (.15 + start)); drops("nectar", 90, fr2 * np.clip(meadow + hill * .4, 0, 1)); drops("spore", 110, fr2 * gloom); drops("bark", 110, dry * ss(36, 26, tree_d) * (.3 + start)); drops("resin", 100, dry * ss(34, 26, tree_d) * (.3 + start))
gl = np.vstack([gp, lb[::2]])
LOST = [("coin", -655, 330), ("button", -120, 560), ("cap", 500, 640), ("key", 150, -430), ("matchbox", 660, 180), ("pencil", -330, 90), ("spool", 640, -330), ("coin", -120, -430)]
PAGES = [(-600, 455), (-245, 545), (-560, 40), (-30, 480), (268, 352), (560, 480), (690, 40), (560, -620), (330, -60), (20, -300), (-690, -300), (-430, -700)]
out = {k: [v[0], round(float(at(h, v[0], v[1])), 2), v[1], v[2]] for k, v in POI.items()}
json.dump({"poi": out, "trails": ways, "pickups": pick, "lost": [[k, x, round(float(at(h, x, z)), 2), z] for k, x, z in LOST], "pages": [[x, round(float(at(h, x, z)), 2), z] for x, z in PAGES], "lilies": np.round(lilies, 1).tolist(), "glow": np.round(np.stack([gl[:, 0], at(h, *gl.T), gl[:, 1]], 1), 1).tolist(), "clams": clams, "lookouts": look, "solids": solids, "scatter": recs}, open(W / "world.json", "w"), separators=(",", ":"), default=lambda o: o.item())
np.concatenate(bins).tofile(W / "scatter.bin"); print("groups", len(recs), "instances", off // 12, "solids", len(solids), "pickups", len(pick), f"{off * 4 / 1e6:.0f} MB")

# --------- painted map for the journal
lit = np.clip(.75 + (gx * -.5 + gy * -.6) * .7, .35, 1.3); col = np.array([.36, .42, .2]) * np.ones(h.shape + (3,)); lay = lambda c, m: col * (1 - m[..., None]) + np.array(c) * m[..., None]
col = lay((.62, .6, .28), meadow); col = lay((.5, .5, .33), hill); col = lay((.2, .19, .32), gloom); col = lay((.22, .3, .13), ss(26, 12, tree_d) * .8); col = lay((.72, .62, .42), pm * .8); col *= lit[..., None]; col = lay((.22, .42, .5), (wd > 0).astype(float)); col = lay((.13, .1, .07), ss(700, 760, e) * .9)
Image.fromarray((np.clip(col ** .9, 0, 1) * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(ROOT / "map.png")
assert np.isfinite(h).all() and len(tr) > 60
for k in ("wake", "hollow", "shop", "shore", "picnic", "meadow", "heart", "island"): assert at(h, *POI[k][:2]) > at(water, *POI[k][:2]), k + " is under water"
