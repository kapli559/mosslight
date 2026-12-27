cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe
for f in player story ui sfx bug world weather life cuts builder hands g main selftest story_data; do timeout 40 $E --headless --path . --check-only --script res://scripts/$f.gd > ../logs/chk_$f.log 2>&1 & done; wait
A=$(grep -hE -A1 "Parse Error|SHADER ERROR" ../logs/chk_*.log | grep -v "^--" | paste - - | grep -vE "Could not resolve|Could not parse" | sort -u | cut -c1-260)
R=$(echo "$A" | grep -v "Cannot infer the type"); if [ -n "$R" ]; then echo "$R" | head -12; else echo "$A" | sed '/^$/d' | head -12; fi # one real mistake causes dozens of "Cannot infer"
