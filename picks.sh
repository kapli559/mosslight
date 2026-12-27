# walks to every pickup near the start from six sides, in 8 parallel parts; "picks.sh far" = the rest of the map from three sides
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe
for r in 0 1 2 3 4 5 6 7; do timeout 100 $E --headless --fixed-fps 60 --path . -- testpicks$1@$r > ../logs/pk_$r.log 2>&1 & done; wait; cat ../logs/pk_*.log | grep -E "PICKS|blocked|SCRIPT ERR"
