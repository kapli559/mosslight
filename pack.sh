# makes the playable game: bash pack.sh <target folder>
cd "$(dirname "$0")"; mkdir -p dist; rm -f dist/Mosslight.pck
(cd game; ../engine/Godot_v4.8-stable_win64_console.exe --headless --path . --export-pack Windows ../dist/Mosslight.pck 2>&1 | grep -E "ERROR")
# shortcut: ships the full Godot program beside the game data; use export templates (1.3 GB download) for a smaller .exe with its own icon
cp engine/Godot_v4.8-stable_win64.exe dist/Mosslight.exe; ls -la dist
