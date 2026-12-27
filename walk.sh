# walks between all places as a player would, faster than real time
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe
for r in ${@:-0 1 2 3 4 5 6 7 8}; do timeout 110 $E --headless --fixed-fps 60 --path . -- testwalk@$r > ../logs/wk_$r.log 2>&1 & done; wait
for r in ${@:-0 1 2 3 4 5 6 7 8}; do echo "== $r"; grep -vE "^\s+at: |^\s*$|Unreferenced|RID alloc|Pages in use|Godot Engine|leaked|ObjectDB|still in use" ../logs/wk_$r.log | cut -c1-300 | head -20; done
