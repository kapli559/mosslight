"""Hitboxes: every solid thing gets a closed, smooth shape that hugs what you see (cracks and curls filled in). Rocks become convex hulls."""
import json, struct, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from meshkit import isosurface
ROOT = Path(__file__).resolve().parent.parent / "game" / "assets"
HULL = ("stone_01", "boulder_01", "rock_moss")
SKIN = ("bark_debris", "dry_branches", "dead_tree", "root_cluster_01", "pine_roots", "single_root", "tree_stump", "shroom_", "cluster_", "shelf_", "lambis", "limb_", "podium", "pachira_aquatica_01_bark")
KEEP = ("trunk_", "lilypad")

def load():
    out = {}
    for f in (ROOT / "models").glob("*.glb"):
        b = f.read_bytes(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); base = 28 + n
        if not any(nd.get("name", "").startswith(HULL + SKIN + KEEP) for nd in j["nodes"]): continue
        def acc(i):
            a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; o = base + v.get("byteOffset", 0) + a.get("byteOffset", 0); t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]; k = {"VEC3": 3, "SCALAR": 1}[a["type"]]
            assert v.get("byteStride", 0) in (0, 4 * k); return np.frombuffer(b, t, a["count"] * k, o).reshape(-1, k)
        for nd in j["nodes"]:
            if "mesh" in nd and nd["name"].startswith(HULL + SKIN + KEEP):
                P, F = [], []; k = 0
                for p in j["meshes"][nd["mesh"]]["primitives"]: v = acc(p["attributes"]["POSITION"]).astype(float); P.append(v); F.append(acc(p["indices"]).reshape(-1, 3).astype(int) + k); k += len(v)
                out[nd["name"]] = np.vstack(P)[np.vstack(F)]
    return out

def shape(a):
    name, T = a
    if name.startswith(HULL):
        P = T.reshape(-1, 3); i = np.arange(60) + .5; ph = np.arccos(1 - 2 * i / 60); th = np.pi * (1 + 5 ** .5) * i
        D = np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1); return name, "hull", P[np.unique((P @ D.T).argmax(0))], 0.
    if name.startswith(KEEP): return name, "mesh", T.reshape(-1, 3), 0.
    lo, hi = T.min((0, 1)), T.max((0, 1)); size = hi - lo; n = 88 if name.startswith(("root", "tree_stump", "dry", "cluster")) else 60; c = max(size.max() / n, np.sort(size)[1] / 40); r = 2.2 if name.startswith(("shroom", "cluster", "dry", "shelf", "limb")) else 3.2
    rng = np.random.default_rng(1); ar = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1); m = int(min(max(ar.sum() / c ** 2 * 5, 20000), 1500000)); w = rng.dirichlet((1, 1, 1), m)
    S = (T[rng.choice(len(T), m, p=ar / ar.sum())] * w[..., None]).sum(1); pad = 7; dim = np.ceil(size / c).astype(int) + 2 * pad; o = lo - pad * c
    occ = np.zeros(dim, bool); occ[tuple(((S - o) / c + .5).astype(int).T)] = True
    lab, _ = ndimage.label(ndimage.distance_transform_edt(~occ) > r); full = lab != lab[0, 0, 0]
    D = r - ndimage.distance_transform_edt(full) + ndimage.distance_transform_edt(~full); D = ndimage.gaussian_filter(D, .7)
    s = isosurface(D, o, c); v = s.P[s.F]; err = cKDTree(s.P).query(S[:: max(1, m // 4000)])[0]
    return name, "mesh", v.reshape(-1, 3), float(np.percentile(err, 90))

if __name__ == "__main__":
    out, blob, off = {}, [], 0
    with ProcessPoolExecutor(8) as e:
        for name, kind, P, err in e.map(shape, load().items()):
            if kind == "mesh": # Godot's front is clockwise, ours is not: unflipped, you walk in from outside and are caught inside
                T = P.reshape(-1, 3, 3)[:, ::-1]; Q = T - [0, T[..., 1].min(), 0] if name.startswith("trunk") else T - T.mean((0, 1)); P = T.reshape(-1, 3)
                assert np.einsum("ij,ij->i", Q[:, 0], np.cross(Q[:, 1], Q[:, 2])).sum() < 0, name + " is inside out"
            P = P.astype("<f4"); out[name] = [kind, off, len(P)]; blob.append(P.ravel()); off += P.size
            if kind == "mesh": print(f"{name:26s} {len(P) // 3:6d} triangles, off by {err:.3f}")
            assert np.isfinite(P).all() and len(P) > 3, name
    np.concatenate(blob).tofile(ROOT / "world" / "col.bin"); (ROOT / "world" / "col.json").write_text(json.dumps(out)); print(len(out), "shapes", round(off * 4 / 1e6, 1), "MB")
