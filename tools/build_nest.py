"""The ant nest: chambers and tunnels hollowed out of soil."""
import json
from pathlib import Path
import numpy as np
from meshkit import *
from build_props import sd_caps, smin, OUT
# --- ant nest: chambers and tunnels hollowed out of soil, exported as an inward-facing cave
rooms = {"entry": (0, 0, 0, 13), "hub": (34, -13, 30, 18), "farm": (78, -22, 8, 21), "store": (8, -26, 66, 16), "brood": (62, -36, 74, 20), "queen": (118, -44, 60, 28)}
links = [("entry", "hub", (18, -9, 8)), ("hub", "farm", (56, -14, 30)), ("hub", "store", (14, -17, 46)), ("store", "brood", (34, -36, 82)), ("farm", "brood", (82, -30, 44)), ("brood", "queen", (90, -44, 82)), ("farm", "queen", (108, -26, 30))]
c = 1.0; lo = np.array([-22, -66, -24.]); g = np.stack(np.meshgrid(np.arange(-22, 156, c), np.arange(-66, 30, c), np.arange(-24, 108, c), indexing="ij"), -1); D = np.full(g.shape[:3], 99.)
for x, y, z, r in rooms.values():
    q = (g - (x, y, z)) / (1, .62, 1); D = smin(D, np.linalg.norm(q, axis=-1) - r, 3)
n1 = noise3(g * .06, 21, 3); n2 = noise3(g * .22, 22, 2); D = D + n1 * 2.6 + n2 * .8; Y = g[..., 1]
for x, y, z, r in rooms.values(): near = np.hypot(g[..., 0] - x, g[..., 2] - z) < r * 1.25; D = np.where(near, np.maximum(D, (y - r * .42) - Y + n2 * .7), D)
gx, gz = g[:, 0, :, 0], g[:, 0, :, 2]; ways = {}
for a, b, m in links:  # every tunnel is one even ramp from floor to floor, so the way back up can always be walked
    A, B = rooms[a], rooms[b]; w = catmull([A[:3], m, B[:3]], 60)[:, [0, 2]]; t = np.r_[0, np.cumsum(np.hypot(*np.diff(w, axis=0).T))]; e0, e1 = A[3] * .5, t[-1] - B[3] * .5
    yf = np.interp(t, [e0, e1], [A[1] - A[3] * .42, B[1] - B[3] * .42]); d2 = np.hypot(gx[..., None] - w[:, 0], gz[..., None] - w[:, 1]); k = d2.argmin(-1); dh = d2.min(-1)[:, None, :]; f = yf[k][:, None, :]
    fl = f - Y + n2 * .35; ramp = ((k > np.searchsorted(t, e0)) & (k < np.searchsorted(t, e1)))[:, None, :]
    D = np.where(ramp & (dh < 4.6) & (Y > f - 6) & (Y < f + 1), np.maximum(D, fl), D)
    D = np.minimum(D, np.where(ramp, np.maximum(np.hypot(dh, Y - f - 3.4) - 5.6 + n1 * 1.4 + n2 * .5, fl), 99)); ways[a, b] = np.c_[w[:, 0], yf, w[:, 1]]
cave = isosurface(D, lo, c); cave.F = cave.F[:, ::-1]  # seen from inside
cave.color(lambda p: np.array((.36, .23, .13)) * (1 + .35 * noise3(p * .12, 23)[:, None])).tag(rough=1); print("nest tris", len(cave.F))
ij = lambda x, z: (int((x - lo[0]) / c), int((z - lo[2]) / c)); floors = {}
for k, (x, y, z, r) in rooms.items():
    i0, k0 = ij(x, z); col = D[i0, :, k0]; j = int((y - lo[1]) / c)
    while col[j] < 0: j -= 1
    floors[k] = [x, float(lo[1] + (j + 1) * c), z, r]
def ride(a, m, b):  # floor height along a tunnel, one sample per unit
    out = []
    for x, y, z in ways[a, b] + (0, 3, 0):
        i0, k0 = ij(x, z); j = int((y - lo[1]) / c)
        while D[i0, j, k0] < 0: j -= 1
        out.append((x, z, lo[1] + j + 1, np.argmax(np.r_[D[i0, j + 1:, k0], 1] > 0)))
    return np.array(out)
for a, b, m in links:
    f = ride(a, m, b); s_ = np.r_[0, np.cumsum(np.hypot(np.diff(f[:, 0]), np.diff(f[:, 1])))]; g_ = np.interp(np.arange(0, s_[-1], 3), s_, f[:, 2]); r_ = np.diff(g_) / 3
    print(f"{a:>6} -> {b:6} length {s_[-1]:4.0f}  steepest up {np.degrees(np.arctan(r_.max())):3.0f}  down {np.degrees(np.arctan(-r_.min())):3.0f}  headroom {f[:, 3].min():.0f}  middle {ways[a, b][len(f) // 2].round(1).tolist()}")
    assert abs(r_).max() < .95 and f[:, 3].min() >= 5, "a player could get stuck here"
json.dump(floors, open(OUT.parent / "nest.json", "w")); write_glb(OUT / "nest.glb", {"nest": cave}); print(floors)
