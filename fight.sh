# every story fight without cheats, side by side; "save" checks dying, saving and continuing
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe
for r in ${@:-0 1 2 3 4 5 6 7 8}; do a=testfight@$r; [ $r = save ] && a=testsave; timeout 100 $E --headless --fixed-fps 60 --path . -- $a > ../logs/ft_$r.log 2>&1 & done; wait
for r in ${@:-0 1 2 3 4 5 6 7 8}; do echo "== $r"; grep -vE "^\s+at: |^\s*$|Unreferenced|RID alloc|Pages in use|Godot Engine|leaked|ObjectDB|still in use" ../logs/ft_$r.log | cut -c1-420 | head -12; done
