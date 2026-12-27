# dodging, map travel, sleeping until the morning, without a window
cd "$(dirname "$0")/game"; timeout 60 ../engine/Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . -- testmoves 2>&1 | grep -E "ok  |FAIL|travel|SCRIPT|Parse" | cut -c1-240 | head -40
