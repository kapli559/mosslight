# plays the start with real key presses and mouse clicks, quits, then continues from the save
cd "$(dirname "$0")/game"; E=../engine/Godot_v4.8-stable_win64_console.exe
for r in ${@:-testkeys testkeys2}; do [ $r = testkeys ] && rm -f "$APPDATA/Godot/app_userdata/Mosslight/test_save_keys.json"; timeout 100 $E --path . -- $r keys 2>&1 | grep -vE "^\s+at: |^\s*$|Unreferenced|RID alloc|Pages in use|Godot Engine|leaked|ObjectDB|Vulkan" | cut -c1-200; done
