"""Fetches the free CC0 nature scans (polyhaven.com) and the Godot engine, checking every checksum."""
import hashlib, json, sys, urllib.request, zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets_src"
MODELS = """grass_medium_01 grass_medium_02 grass_bermuda_01 fern_02 dandelion_01 moss_01 celandine_01 periwinkle_plant
nettle_plant weed_plant_02 shrub_sorrel_01 flower_empodium tree_stump_01 tree_stump_02 dead_tree_trunk dead_tree_trunk_02
pine_roots root_cluster_01 root_cluster_02 single_root bark_debris_01 dry_branches_medium_01 rock_moss_set_01
rock_moss_set_02 boulder_01 stone_01""".split()
TEXTURES = """forest_ground_04 forrest_ground_01 forest_leaves_03 brown_mud_leaves_01 brown_mud_02 leafy_grass mossy_rock
river_small_rocks bark_brown_02 pine_bark excavated_soil_wall roots""".split()
HDRIS = "mossy_forest meadow sunset_forest".split()
GODOT = ("https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip",
         "a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001")

def fetch(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()

def save(job):
    dest, url, md5 = job
    if dest.exists() and hashlib.md5(dest.read_bytes()).hexdigest() == md5: return 0
    data = fetch(url)
    if hashlib.md5(data).hexdigest() != md5: raise SystemExit(f"checksum mismatch: {url}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)
    return len(data)

def jobs(kind_name):
    kind, name = kind_name
    f = json.loads(fetch(f"https://api.polyhaven.com/files/{name}"))
    if kind == "m":
        g = f["gltf"]["2k"]["gltf"]; base = ASSETS / "models" / name
        yield base / f"{name}.gltf", g["url"], g["md5"]
        for rel, x in g["include"].items():
            p = (base / rel).resolve()
            assert base.resolve() in p.parents, rel
            yield p, x["url"], x["md5"]
        a = f.get("Alpha") or f.get("opacity")  # the gltf jpgs carry no transparency
        if a: yield base / "textures" / "alpha.png", a["2k"]["png"]["url"], a["2k"]["png"]["md5"]
    elif kind == "t":
        for k in ("Diffuse", "nor_gl", "arm", "Displacement"):
            x = f[k]["2k"]["jpg"]; yield ASSETS / "textures" / name / f"{k.lower()}.jpg", x["url"], x["md5"]
    else:
        x = f["hdri"]["2k"]["hdr"]; yield ASSETS / "hdri" / f"{name}.hdr", x["url"], x["md5"]

def godot():
    exe = ROOT / "engine" / "Godot_v4.8-stable_win64.exe"
    if exe.exists(): return
    data = fetch(GODOT[0])
    if hashlib.sha256(data).hexdigest() != GODOT[1]: raise SystemExit("Godot checksum mismatch")
    z = ROOT / "engine" / "godot.zip"; z.write_bytes(data)
    zipfile.ZipFile(z).extractall(ROOT / "engine"); z.unlink()

if __name__ == "__main__":
    names = [("m", n) for n in MODELS] + [("t", n) for n in TEXTURES] + [("h", n) for n in HDRIS]
    with ThreadPoolExecutor(12) as ex:
        g = ex.submit(godot)
        todo = [j for js in ex.map(lambda n: list(jobs(n)), names) for j in js]
        total = sum(ex.map(save, todo)); g.result()
    print(f"{len(todo)} files ok, {total/1e6:.0f} MB fetched, engine ok")
