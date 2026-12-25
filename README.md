# RUSH

Top-down bike messenger survival in Manhattan, from 125th Street down. Made with Godot 4.8.

## Run it
Open the folder in Godot 4.8 and press Play, or run `godot --path .`. Ride with WASD, the arrows or a gamepad. Tab opens the map, Esc pauses, 1 to 3 take a call.

## Build it
Install the 4.8 export templates, then `godot --headless --path . --export-release Windows build/windows/RUSH.exe` (or `Linux build/linux/RUSH.x86_64`). Keep `RUSH.pck` next to the program.

## Check it
Each runs with `godot --headless --path . --script tests/NAME.gd`:
- `run` checks the rules.
- `robot` rides every way across every junction and lists where it gets stuck.
- `shift -- --runs=4 --len=600` lets a robot rider play whole shifts.
- `profile` finds the longest pause each part of the game causes.

`python3 tools/mapgen/check.py data` checks that every address can be reached. `tests/film.gd` and `tests/ui_shots.gd` take pictures and need a screen.

## Where things are
- `docs/PLAN.md` feature and map plan, `docs/SPEC.md` contracts and tuning, `docs/LICENSES.md` map data terms
- `game/` code, `assets/` art and sound, `data/` the baked city
- `tools/mapgen/` builds the city, `tools/art/` and `tools/audio/` build the art and sound

Map data © OpenStreetMap contributors, Overture Maps Foundation. Contains modified Copernicus Sentinel data 2026.
