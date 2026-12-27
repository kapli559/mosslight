"""Small modelling toolkit: lofted tubes, blobs, noise, isosurfaces and a .glb writer. Forward is -Z, up is +Y."""
import json, struct
import numpy as np
from scipy import ndimage

def lattice(seed, n=32): return np.random.default_rng(seed).random((n, n, n)).astype(np.float32) * 2 - 1
_L = {}
def noise3(p, seed=0, octaves=4):
    p = np.asarray(p, float); out = 0; amp = 1; tot = 0
    for o in range(octaves):
        k = seed * 17 + o
        if k not in _L: _L[k] = lattice(k)
        out = out + amp * ndimage.map_coordinates(_L[k], np.moveaxis(p * 2 ** o + 5.3 * o, -1, 0), order=1, mode="grid-wrap"); tot += amp; amp *= .5
    return out / tot * 1.6

class Mesh:
    def __init__(s, P=None, F=None, C=None, UV=None, UV2=None):
        s.P = np.zeros((0, 3)) if P is None else np.asarray(P, float); n = len(s.P)
        s.F = np.zeros((0, 3), int) if F is None else np.asarray(F, int)
        s.C = np.ones((n, 4)) if C is None else C
        s.UV = np.zeros((n, 2)) if UV is None else UV
        s.UV2 = np.zeros((n, 2)) if UV2 is None else UV2
    def __add__(a, b):
        return Mesh(np.vstack([a.P, b.P]), np.vstack([a.F, b.F + len(a.P)]), np.vstack([a.C, b.C]), np.vstack([a.UV, b.UV]), np.vstack([a.UV2, b.UV2]))
    def __radd__(s, o): return s
    def copy(s): return Mesh(s.P.copy(), s.F.copy(), s.C.copy(), s.UV.copy(), s.UV2.copy())
    def xf(s, move=(0, 0, 0), scale=1, rot=None):
        m = s.copy(); m.P = m.P * np.asarray(scale)
        if rot is not None: m.P = m.P @ euler(*rot).T
        m.P = m.P + np.asarray(move); return m
    def mirror(s):
        m = s.copy(); m.P[:, 0] *= -1; m.F = m.F[:, ::-1]; return m
    def color(s, f):
        s.C[:, :3] = f(s.P) if callable(f) else f; return s
    def tag(s, part=None, w=None, rough=None, glow=None, coat=None):
        if part is not None: s.UV[:, 0] = part
        if w is not None: s.UV[:, 1] = w
        if rough is not None: s.UV2[:, 0] = rough
        if glow is not None: s.UV2[:, 1] = glow
        if coat is not None: s.C[:, 3] = coat
        return s
    def normals(s):
        _, inv = np.unique(np.round(s.P, 5), axis=0, return_inverse=True); inv = inv.ravel()
        t = s.P[s.F]; fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        N = np.zeros((inv.max() + 1, 3))
        for i in range(3): np.add.at(N, inv[s.F[:, i]], fn)
        N = N[inv]; return N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12)

def euler(x, y, z):
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])

def catmull(pts, n):
    p = np.asarray(pts, float); p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); k = len(p) - 3
    t = np.linspace(0, k - 1e-9, n); i = t.astype(int); f = (t - i)[:, None]
    a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
    return .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3)

def loft(path, radii, n=20, up=(0, 1, 0), shape=None, color=(1, 1, 1), cap=True, smooth=None):
    """Sweeps an ellipse along a path. radii: K, or Kx2 (sideways, up). shape(t, angle) scales the outline."""
    path = np.asarray(path, float); radii = np.asarray(radii, float)
    if radii.ndim == 1: radii = np.stack([radii, radii], 1)
    if smooth: x = np.linspace(0, 1, len(radii)); path = catmull(path, smooth); radii = np.maximum(np.stack([np.interp(np.linspace(0, 1, smooth), x, radii[:, i]) if len(radii) < 4 else catmull(radii[:, i:i + 1].repeat(3, 1), smooth)[:, 0] for i in (0, 1)], 1), 1e-4)
    K = len(path); T = np.gradient(path, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-12
    U = np.asarray(up, float); us, rs = [], []
    for k in range(K):
        r = np.cross(T[k], U); L = np.linalg.norm(r)
        r = r / L if L > 1e-3 else rs[-1] if rs else np.array([1., 0, 0])
        U = np.cross(r, T[k]); us.append(U); rs.append(r)
    us, rs = np.array(us), np.array(rs); a = np.linspace(0, 2 * np.pi, n + 1); t = np.linspace(0, 1, K)
    S = np.ones((K, n + 1)) if shape is None else np.broadcast_to(shape(t[:, None], a[None, :]), (K, n + 1))
    P = path[:, None] + rs[:, None] * (np.cos(a)[None, :, None] * radii[:, :1, None] * S[..., None]) + us[:, None] * (np.sin(a)[None, :, None] * radii[:, 1:, None] * S[..., None])
    P[:, -1] = P[:, 0]
    i = np.arange(K - 1)[:, None] * (n + 1) + np.arange(n)[None]; i = i.ravel()
    F = np.vstack([np.stack([i + 1, i, i + n + 1], 1), np.stack([i + n + 2, i + 1, i + n + 1], 1)])
    UV = np.stack(np.broadcast_arrays(a[None] / 2 / np.pi, t[:, None]), -1).reshape(-1, 2)
    m = Mesh(P.reshape(-1, 3), F, UV=UV.copy())
    if cap:
        for ring, rev in ((0, True), (K - 1, False)):
            c = Mesh(np.vstack([P[ring], path[ring]]), [[(j + 1, j, n + 1), (j, j + 1, n + 1)][rev] for j in range(n)]); c.UV[:, 1] = ring / (K - 1); m = m + c
    return m.color(color)

def blob(c, size, n=20, color=(1, 1, 1), power=1.0, shape=None, axis="z"):
    s = -np.cos(np.linspace(0.02, np.pi - .02, n)); r = np.maximum(1 - s * s, 0) ** (.5 * power)
    p = np.zeros((n, 3)); p[:, 2 if axis == "z" else 1] = -s if axis == "z" else s
    return loft(p, r, n + 4, up=(0, 1, 0) if axis == "z" else (0, 0, 1), shape=shape).xf(c, size).color(color)

def tube(pts, r, n=8, smooth=None, color=(1, 1, 1)): return loft(pts, np.full(len(pts), r) if np.isscalar(r) else r, n, color=color, smooth=smooth)

def hairs(m, count, length, seed=0, color=(.3, .2, .1), lean=(0, 0, .6), width=.012, keep=None):
    """Tiny spikes standing on the surface: insect hair."""
    rng = np.random.default_rng(seed); t = m.P[m.F]; ar = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
    f = rng.choice(len(t), count, p=ar / ar.sum()); b = rng.dirichlet((1, 1, 1), count); p = (t[f] * b[..., None]).sum(1)
    nrm = (m.normals()[m.F[f]] * b[..., None]).sum(1)
    if keep is not None: q = keep(p); p, nrm, f = p[q], nrm[q], f[q]
    k = len(p); d = nrm + np.asarray(lean) * rng.uniform(.4, 1, (k, 1)) + rng.normal(0, .15, (k, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    s = np.cross(d, rng.normal(size=(k, 3))); s /= np.linalg.norm(s, axis=1, keepdims=True) + 1e-9; L = length * rng.uniform(.5, 1.1, (k, 1))
    P = np.stack([p - s * width, p + s * width, p + d * L], 1).reshape(-1, 3); i = np.arange(k) * 3
    h = Mesh(P, np.vstack([np.stack([i, i + 1, i + 2], 1), np.stack([i + 1, i, i + 2], 1)])).color(color)
    src = m.F[f, 0].repeat(3); h.UV = m.UV[src].copy(); h.UV2 = m.UV2[src].copy(); return h

def isosurface(D, origin, cell):
    """Naive surface nets: a smooth mesh of D < 0."""
    s = D < 0; nx, ny, nz = D.shape
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    sl = lambda c, A: A[c[0]:nx - 1 + c[0], c[1]:ny - 1 + c[1], c[2]:nz - 1 + c[2]]
    cnt = sum(sl(c, s).astype(int) for c in corners); act = (cnt > 0) & (cnt < 8)
    idx = -np.ones(act.shape, int); idx[act] = np.arange(act.sum()); acc = np.zeros((act.sum(), 3)); num = np.zeros(act.sum())
    for a in range(8):
        for b in range(a + 1, 8):
            ca, cb = np.array(corners[a]), np.array(corners[b])
            if abs(ca - cb).sum() != 1: continue
            da, db = sl(ca, D)[act], sl(cb, D)[act]; x = (da < 0) != (db < 0); t = da[x] / (da[x] - db[x])
            acc[x] += ca + (cb - ca) * t[:, None]; num[x] += 1
    P = (np.argwhere(act) + acc / num[:, None]) * cell + np.asarray(origin); F = []
    for ax in range(3):
        o = [[(0, 0, 0), (0, -1, 0), (0, -1, -1), (0, 0, -1)], [(0, 0, 0), (0, 0, -1), (-1, 0, -1), (-1, 0, 0)], [(0, 0, 0), (-1, 0, 0), (-1, -1, 0), (0, -1, 0)]][ax]
        lo = [slice(1, d - 1) for d in D.shape]; hi = list(lo); lo[ax] = slice(0, D.shape[ax] - 1); hi[ax] = slice(1, D.shape[ax])
        lo, hi = tuple(lo), tuple(hi)
        A, B = s[lo], s[hi]; off = np.array([l.start for l in lo])
        for e, rev in ((A & ~B, False), (~A & B, True)):
            c = np.argwhere(e) + off; q = np.stack([idx[tuple((c + np.array(d)).T)] for d in o], 1)
            if rev: q = q[:, ::-1]
            F += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return Mesh(P, np.vstack(F))

def write_glb(path, meshes):
    buf = bytearray(); views, accs, js_m, nodes = [], [], [], []
    def add(a, typ, comp, target, mm=False):
        while len(buf) % 4: buf.append(0)
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": a.nbytes, "target": target}); buf.extend(a.tobytes())
        x = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": typ}
        if mm: x["min"] = a.min(0).tolist(); x["max"] = a.max(0).tolist()
        accs.append(x); return len(accs) - 1
    for name, m in meshes.items():
        f32 = lambda x: np.ascontiguousarray(x, np.float32)
        at = {"POSITION": add(f32(m.P), "VEC3", 5126, 34962, True), "NORMAL": add(f32(m.normals()), "VEC3", 5126, 34962), "TEXCOORD_0": add(f32(m.UV), "VEC2", 5126, 34962),
              "TEXCOORD_1": add(f32(m.UV2), "VEC2", 5126, 34962), "COLOR_0": add(f32(np.clip(m.C, 0, 1)), "VEC4", 5126, 34962)}
        ix = add(np.ascontiguousarray(m.F.ravel(), np.uint32), "SCALAR", 5125, 34963)
        js_m.append({"name": name, "primitives": [{"attributes": at, "indices": ix}]}); nodes.append({"name": name, "mesh": len(js_m) - 1})
    j = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": js_m, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(buf)}]}).encode()
    j += b" " * (-len(j) % 4); buf += b"\0" * (-len(buf) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))

if __name__ == "__main__":  # self-check: outward faces and closed isosurface volume
    b = blob((0, 0, 0), (1, 1, 1), 40); t = b.P[b.F]; v = np.einsum("ij,ij->i", t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() / 6
    assert 4.0 < v < 4.25, v
    g = np.stack(np.meshgrid(*[np.linspace(-1.5, 1.5, 40)] * 3, indexing="ij"), -1); s = isosurface(np.linalg.norm(g, axis=-1) - 1, (-1.5,) * 3, 3 / 39)
    t = s.P[s.F]; v = np.einsum("ij,ij->i", t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() / 6
    assert 4.0 < v < 4.25, v
    c = loft([(0, 0, 0), (0, 0, 1), (0, 0, 2)], [1, 1, 1], 60); t = c.P[c.F]; v = np.einsum("ij,ij->i", t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() / 6
    assert abs(v - 2 * np.pi) < .05, v
    print("meshkit ok")
