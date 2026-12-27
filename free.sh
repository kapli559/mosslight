# holds only W from 240 random places, in 6 parallel parts
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe
for r in 0 1 2 3 4 5; do timeout 100 $E --headless --fixed-fps 60 --path . -- testfree@$r > ../logs/fr_$r.log 2>&1 & done; wait; cat ../logs/fr_*.log | grep -E "FREE|SCRIPT ERR"
