"""Run inside Blender: strips materials, simplifies heavy scans, writes one small .glb per scan."""
import bpy, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
LIMIT = {"stone_01": 700, "boulder_01": 8000, "bark_debris_01": 2500, "dry_branches_medium_01": 2500, "dead_tree_trunk": 12000, "dead_tree_trunk_02": 15000,
         "pine_roots": 14000, "rock_moss_set_01": 3500, "rock_moss_set_02": 3000, "root_cluster_01": 30000, "root_cluster_02": 6000, "single_root": 7000,
         "tree_stump_01": 16000, "tree_stump_02": 16000, "dandelion_01": 6000, "lambis_shell": 5000}
out = ROOT / "game" / "assets" / "models"; out.mkdir(parents=True, exist_ok=True)
for name in sys.argv[sys.argv.index("--") + 1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / "assets_src" / "models" / name / f"{name}.gltf"))
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        o.location = (0, 0, 0); o.data.materials.clear()
        o.name = o.name.replace("_LOD0", "")
        n = sum(len(p.vertices) - 2 for p in o.data.polygons); lim = LIMIT.get(name, 10**9)
        if n > lim:
            m = o.modifiers.new("d", "DECIMATE"); m.ratio = lim / n
    bpy.ops.export_scene.gltf(filepath=str(out / f"{name}.glb"), export_format="GLB", export_apply=True, export_materials="NONE", export_animations=False)
    print("DONE", name)
