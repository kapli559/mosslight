"""Merges single moss sprigs and grass tufts into patches (one draw covers more ground)."""
import json, struct
from pathlib import Path
import numpy as np
from meshkit import Mesh, write_glb
OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "models"
def read(name):
    d = open(OUT / f"{name}.glb", "rb").read(); n = struct.unpack_from("<I", d, 12)[0]; j = json.loads(d[20:20 + n]); b = d[28 + n:]; r = {}
    def acc(i): a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]; k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]; return np.frombuffer(b, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    for nd in j["nodes"]:
        if "mesh" in nd: p = j["meshes"][nd["mesh"]]["primitives"][0]; r[nd["name"]] = Mesh(acc(p["attributes"]["POSITION"]), acc(p["indices"]).reshape(-1, 3).astype(int), UV=acc(p["attributes"]["TEXCOORD_0"]).astype(float))
    return r
rng = np.random.default_rng(3)
def patch(src, n, r, scale, tilt):
    o = Mesh()
    for i in range(n): a = i * 2.39996; d = r * np.sqrt((i + .5) / n); o = o + src[rng.integers(len(src))].xf((d * np.cos(a) + rng.normal(0, .25), 0, d * np.sin(a) + rng.normal(0, .25)), rng.uniform(*scale), (rng.normal(0, tilt), rng.uniform(0, 6.28), rng.normal(0, tilt)))
    return o
if __name__ == "__main__":
    m = read("moss_01"); g = read("grass_bermuda_01"); ms = list(m.values()); gs = [v for k, v in g.items() if any(x in k for x in ("medium", "small", "single", "seedling"))]
    out = {f"moss_patch_{k}": patch(ms, 42, 2.3, (28, 62), .25) for k in "abc"} | {f"bermuda_patch_{k}": patch(gs, 16, 2.9, (22, 60), .15) for k in "ab"}
    write_glb(OUT / "patches.glb", out); print({k: len(v.F) for k, v in out.items()})
