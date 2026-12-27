# runs along three trails in a window and lists every frame that took too long
cd "$(dirname "$0")/game"; timeout 90 ../engine/Godot_v4.8-stable_win64_console.exe --path . -- testsmooth 2>&1 | grep -E "SMOOTH|slow|SCRIPT|Parse" | head -${1:-40}
