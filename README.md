# House of Douglas

A turn-based squad tactics game. You command a handful of soldiers from the House of Douglas, a mercenary company in an alternate-history 1898, against forces many times their size. Every shot is aimed by hand and travels through a destructible voxel world; battles are won by firepower, position and breaking the enemy's nerve.

Built with Godot 4.6.3 (GDScript, Compatibility renderer).

## Status

First playable battle in progress, milestone by milestone. See `docs/README.md` for the design and plan documents.

| Milestone | Status |
| --- | --- |
| 0. Foundation: project, data files, tests, Windows export | done |
| 1. Voxel map and camera | done |
| 2. Units and turns | next |

## Layout

| Folder | What lives there |
| --- | --- |
| `sim/` | Combat rules. Plain GDScript, integer maths, never reads the scene tree or physics, so results are identical on every machine. |
| `scenes/` | Presentation: meshes, camera, UI. Plays back what `sim/` decided. |
| `data/` | Every balance number (weapons, ammo, materials, armour, units, rules) as JSON. Each value says where it came from (canon, sourced, estimate, assumed). |
| `tests/` | Headless tests, run on every change. |
| `tools/` | Build and screenshot scripts. |

## Running

- **Play:** download a Windows build (`HouseOfDouglas.exe`) and run it. Windows may show a SmartScreen warning for unsigned test builds: choose "More info", then "Run anyway".
- **Open in the editor (optional):** install Godot 4.6.3 and open `project.godot`.
- **Tests:** `godot --headless --path . --script res://tests/run_tests.gd`
- **Build:** `tools/build.sh path/to/godot` runs the tests and exports `build/windows/HouseOfDouglas.exe` (needs the 4.6.3 export templates).

## Balance changes

Edit the JSON files in `data/`. The Lee-Enfield (`data/weapons/lee_enfield.json`) is the baseline: energy 100, and game energy = muzzle energy in ft-lb / 19.1. Tests fail if a file is malformed, a value is out of range, or a canon value changes.

## Web prototype (TypeScript)

An earlier browser prototype lives alongside the Godot project: a hex-map Abu Klea (1885) slice with the Night Walkers
point-buy, DSL-14 and DSL-CX, alerts, water, heat and reinforcements. Code is in `src/` and `test/`, design notes in
`docs/DESIGN.md`, `docs/HOD_ARMOURY.md` and `docs/DESIGN_REVIEW.md`.

```bash
npm install
npm run dev     # open the printed LAN URL on a phone
npm test
```
