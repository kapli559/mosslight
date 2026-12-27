# plays every side story by itself, side by side, without a window
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe; L=${@:-roof high pearls sail gus lost pages hunt farm}
for r in $L; do timeout 80 $E --headless --fixed-fps 60 --path . -- testside@$r > ../logs/sd_$r.log 2>&1 & done; wait
for r in $L; do echo "== $r"; grep -vE "^\s+at: |^\s*$|Unreferenced|RID alloc|Pages in use|Godot Engine|leaked|ObjectDB" ../logs/sd_$r.log | awk '!s[$0]++' | cut -c1-200 | head -${LINES_MAX:-26}; done
