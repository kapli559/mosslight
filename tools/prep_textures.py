"""Turns the raw scans into game textures: plants get transparency and bleed-safe edges, everything gets GPU-friendly import settings."""
import shutil
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / "assets_src", ROOT / "game" / "assets" / "tex"

def importcfg(p, normal=False):
    Path(str(p) + ".import").write_text(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\n'
        f'compress/high_quality=false\ncompress/normal_map={1 if normal else 2}\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')

def model(d):
    n, t = d.name, d / "textures"
    find = lambda k: next(t.glob(f"*_{k}_2k.jpg"), None)
    groups = {"": "diff"} if find("diff") else {}
    if n == "pine_roots": groups = {"": "a_diff"}
    for _, k in groups.items():
        diff = find(k) or next(t.glob("*diff*"))
        im = np.asarray(Image.open(diff).convert("RGB"))
        if (t / "alpha.png").exists():
            a = np.asarray(Image.open(t / "alpha.png").convert("L").resize((im.shape[1], im.shape[0])))
            idx = ndimage.distance_transform_edt(~ndimage.binary_erosion(a > 235, iterations=3), return_distances=False, return_indices=True)
            im = np.dstack([im[idx[0], idx[1]], a])  # spread leaf colour outwards so distant edges don't go black
        Image.fromarray(im).save(OUT / f"{n}_a.png", compress_level=1); importcfg(OUT / f"{n}_a.png")
    for k, normal in (("nor_gl", True), ("arm", False)):
        f = next(iter(sorted(t.glob(f"*{k}*"))), None)
        if f: shutil.copy(f, OUT / f"{n}_{k[0]}.jpg"); importcfg(OUT / f"{n}_{k[0]}.jpg", normal)
    if find("rough") and not find("arm"):  # some scans ship roughness alone: pack it like the others
        r = Image.open(find("rough")).convert("L"); Image.merge("RGB", (Image.new("L", r.size, 255), r, Image.new("L", r.size))).save(OUT / f"{n}_a.jpg", quality=92); importcfg(OUT / f"{n}_a.jpg")
    return n

def ground(d):
    # colour + height in alpha (for height blending); normal; arm
    c = np.asarray(Image.open(d / "diffuse.jpg").convert("RGB"))
    h = Image.open(d / "displacement.jpg").convert("L").resize((c.shape[1], c.shape[0]))
    h = np.asarray(h).astype(float); h = np.clip((h - np.percentile(h, 1)) / (np.ptp(np.percentile(h, [1, 99])) + 1e-6), 0, 1) * 255
    Image.fromarray(np.dstack([c, h.astype(np.uint8)])).save(OUT / f"{d.name}_a.png", compress_level=1); importcfg(OUT / f"{d.name}_a.png")
    for k, normal in (("nor_gl", True), ("arm", False)):
        shutil.copy(d / f"{k}.jpg", OUT / f"{d.name}_{k[0]}.jpg"); importcfg(OUT / f"{d.name}_{k[0]}.jpg", normal)
    return d.name

def canopy(_):
    """A leafy branch picture assembled from the scanned leaves, used for the tree tops far above the player."""
    rng = np.random.default_rng(4)
    src = Image.open(SRC / "models/periwinkle_plant/textures/periwinkle_plant_diff_2k.jpg").convert("RGB")
    src.putalpha(Image.open(SRC / "models/periwinkle_plant/textures/alpha.png").convert("L").resize(src.size))
    leaves = [src.crop(b) for b in ((665, 1628, 1244, 1986), (1239, 1628, 1812, 1986), (1200, 130, 1540, 300))]
    im = Image.new("RGBA", (1024, 1024))
    for i in range(420):
        r = 470 * np.sqrt(rng.random()); a = rng.random() * 2 * np.pi
        l = leaves[rng.integers(3)]; s = rng.uniform(.16, .3); l = l.resize((int(l.width * s), int(l.height * s))).rotate(rng.random() * 360, expand=True)
        x = np.asarray(l).astype(float); x[..., :3] *= rng.uniform(.55, 1.15); l = Image.fromarray(np.clip(x, 0, 255).astype(np.uint8))
        im.alpha_composite(l, (int(np.clip(512 + r * np.cos(a) - l.width / 2, 0, 1023 - l.width)), int(np.clip(512 + r * np.sin(a) - l.height / 2, 0, 1023 - l.height))))
    x = np.asarray(im).copy(); idx = ndimage.distance_transform_edt(~ndimage.binary_erosion(x[..., 3] > 235, iterations=2), return_distances=False, return_indices=True)
    x[..., :3] = x[idx[0], idx[1], :3]
    Image.fromarray(x).save(OUT / "canopy_a.png"); importcfg(OUT / "canopy_a.png")
    return "canopy"

def job(a): return globals()[a[0]](a[1])

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [("model", d) for d in (SRC / "models").iterdir()] + [("ground", d) for d in (SRC / "textures").iterdir()] + [("canopy", 0)]
    with ProcessPoolExecutor(8) as ex: print(len(list(ex.map(job, jobs))), "texture sets")
    for h in (SRC / "hdri").glob("*.hdr"): shutil.copy(h, OUT / h.name)
