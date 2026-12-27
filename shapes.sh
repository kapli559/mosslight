# do all solid shapes stop you from outside? second run is a control with shapes inside out: that one must fail
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe
timeout 55 $E --headless --path . --script res://scripts/shapetest.gd > ../logs/shape.log 2>&1 & timeout 55 $E --headless --path . --script res://scripts/shapetest.gd -- flip > ../logs/flip.log 2>&1 & wait
echo "== real"; grep -E "SHAPES|Parse|SCRIPT" ../logs/shape.log | head -5; grep "SHAPE " ../logs/shape.log | grep -v "walks in  0"; echo "== control, inside out"; grep -E "SHAPES|Parse|SCRIPT" ../logs/flip.log | head -5
