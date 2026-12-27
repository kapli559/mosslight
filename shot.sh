#!/bin/bash
# usage: shot.sh file.json  - renders the listed test views
cd "$(dirname "$0")/game"
timeout 100 ../engine/Godot_v4.8-stable_win64_console.exe --path . --windowed --resolution 1600x900 -- shots=$1 2>&1 | grep -av "^$\|Godot Engine\|Vulkan" | awk '!s[$0]++' | head -${2:-40}
