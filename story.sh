# plays the story in parallel parts, without a window
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe; i=0
for r in ${@:-0-5 6-9 10-13 14-16 17-20 21-24}; do timeout 100 $E --headless --fixed-fps 60 --path . -- test@$r > ../logs/st_$r.log 2>&1 & done; wait
for r in ${@:-0-5 6-9 10-13 14-16 17-20 21-24}; do echo "== $r"; grep -vE "^\s+at: |^\s*$|Unreferenced|RID alloc|Pages in use|Godot Engine|leaked|ObjectDB" ../logs/st_$r.log | awk '!s[$0]++' | cut -c1-240 | grep -vE "^ *[0-9]+  .*(go|say|get)$" | head -${LINES_MAX:-45}; done
