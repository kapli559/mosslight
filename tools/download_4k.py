"""Fetches the approved 4K Poly Haven (CC0) pictures and new plant models. File lists with sizes: assets_src/4k_list.json."""
import json, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent / "assets_src"; L = json.loads((ROOT / "4k_list.json").read_text()); jobs = []
for name, fs in L["maps"].items():
    for url, size in fs: jobs.append((url, size, ROOT / "4k" / name / url.rsplit("/", 1)[1]))
for name, fs in L["models"].items():
    for url, size, rel in fs: jobs.append((url, size, ROOT / "models" / name / rel))
def get(j):
    url, size, p = j
    assert url.startswith("https://dl.polyhaven.org/") and ".." not in p.parts and p.is_relative_to(ROOT)
    if p.exists() and p.stat().st_size == size: return 0
    p.parent.mkdir(parents=True, exist_ok=True)
    for t in range(3):
        try:
            b = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-lookup/1.0"}), timeout=180).read()
            if len(b) == size: p.write_bytes(b); return size
        except OSError as e: err = e
    return f"FAILED {url}"
with ThreadPoolExecutor(8) as e: r = list(e.map(get, jobs))
bad = [x for x in r if isinstance(x, str)]; print(len(jobs), "files", round(sum(j[1] for j in jobs) / 1e6), "MB, new", round(sum(x for x in r if not isinstance(x, str)) / 1e6), "failed", bad)
