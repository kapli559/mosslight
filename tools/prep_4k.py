"""4K pictures -> game textures. Replaces the 2K ones; colour gets the best compression (BC7), so no more blocky squares."""
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from scipy import ndimage
import prep_textures as pt
SRC, OUT = pt.SRC, pt.OUT
def cfg(p, normal=False, hq=False):
    pt.importcfg(p, normal)
    if hq: f = str(p) + ".import"; t = open(f).read().replace("high_quality=false", "high_quality=true"); open(f, "w").write(t)
def one(n):
    d = SRC / "4k" / n; new = not d.exists(); d = SRC / "models" / n.replace("pachira_bark", "pachira_aquatica_01") / "textures" if new else d
    pre = {"pine_roots": "pine_roots_a", "pachira_aquatica_01": "pachira_aquatica_01_leaves", "pachira_bark": "pachira_aquatica_01_bark"}.get(n, n); get = lambda k: Image.open(d / f"{pre}_{k}_4k.jpg")
    c = np.asarray(get("diff").convert("RGB")); al = SRC / "models" / n / "textures" / "alpha.png"; g = SRC / "textures" / n
    if al.exists():
        a = np.asarray(Image.open(al).convert("L").resize((c.shape[1], c.shape[0]), Image.LANCZOS)); idx = ndimage.distance_transform_edt(~ndimage.binary_erosion(a > 235, iterations=4), return_distances=False, return_indices=True).astype(np.int32)
        c = np.dstack([c[idx[0], idx[1]], a])
    elif g.exists():
        h = np.asarray(Image.open(g / "displacement.jpg").convert("L").resize((c.shape[1], c.shape[0]), Image.BICUBIC)).astype(np.float32); lo, hi = np.percentile(h[::8, ::8], [1, 99]); c = np.dstack([c, (np.clip((h - lo) / (hi - lo + 1e-6), 0, 1) * 255).astype(np.uint8)])
    if n == "crystalline_iceplant": m = c.max(-1) > 40; idx = ndimage.distance_transform_edt(~ndimage.binary_erosion(m, iterations=6), return_distances=False, return_indices=True).astype(np.int32); c = c[idx[0], idx[1]]
    Image.fromarray(c).save(OUT / f"{n}_a.png", compress_level=1); cfg(OUT / f"{n}_a.png", hq=True)
    (OUT / f"{n}_n.jpg").write_bytes((d / f"{pre}_nor_gl_4k.jpg").read_bytes()); cfg(OUT / f"{n}_n.jpg", True)
    if (d / f"{pre}_arm_4k.jpg").exists(): (OUT / f"{n}_a.jpg").write_bytes((d / f"{pre}_arm_4k.jpg").read_bytes())
    else: r = get("rough").convert("L"); Image.merge("RGB", (Image.new("L", r.size, 255), r, Image.new("L", r.size))).save(OUT / f"{n}_a.jpg", quality=93)
    cfg(OUT / f"{n}_a.jpg"); return n
if __name__ == "__main__":
    names = sys.argv[1:] or sorted(p.name for p in (SRC / "4k").iterdir()) + ["calathea_orbifolia_01", "anthurium_botany_01", "pachira_aquatica_01", "pachira_bark", "lambis_shell", "crystalline_iceplant", "flower_gazania"]
    with ProcessPoolExecutor(5) as e: print(len(list(e.map(one, names))), "sets")
