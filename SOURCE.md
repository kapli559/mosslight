# Mosslight source
- `game/` Godot 4.8 project. `tools/` builds the models, world, nest, textures and sounds (Python, Blender).
- Put Godot 4.8 in `engine/`. `pack.sh` makes the playable game in `dist/`.
- Rebuild order: `prep_4k.py`, `build_props/patches/flora/bugs/hand.py`, `build_collision.py`, `build_world.py`, then open or import `game/` once.
- Checks (all without a window unless noted): `chk.sh` scripts load, `shapes.sh` solid shapes stop you from outside (with an inside-out control that must fail), `free.sh` holds W from 240 places, `climb.sh` trees, `picks.sh` and `picks.sh far` walk to every pickup, `testcrouch` crouching, `walk.sh` trails and tunnels, `story.sh` main story, `sides.sh` side stories, `fight.sh` fights + `save`, `keys.sh` real key presses (window), `pics.sh <list>` pictures (window) and `sheet.py` to put them on one sheet, `moves.sh` dodge, slide, map travel and sleeping, `smooth.sh` slow frames while running (window). Test windows open off the screen and leave the mouse alone.
- `assets_src/` holds the raw Poly Haven scans; only needed to rebuild textures or scanned models.
