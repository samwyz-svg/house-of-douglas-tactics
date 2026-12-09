# House of Douglas: source handoff (state as of 9 Dec 2026)

This ZIP is the complete, editable source of the House of Douglas battle prototype. It contains every script, scene, data file, test, build script and design doc written so far. It is meant to be opened in Godot and continued by another developer or assistant.

The game: an original turn-based squad tactics game. A private mercenary company (the House of Douglas) fights Mahdist forces in an alternate-history Sudan, 1898. The battlefield is a destructible voxel world, with combat resolved deterministically in integer maths.

## 1. Engine and dependencies

| Item | Version / detail | Where to get it |
| --- | --- | --- |
| Godot Engine | **4.6.3 stable, standard build (not .NET/Mono)** | https://github.com/godotengine/godot/releases/tag/4.6.3-stable, or godotengine.org/download/archive/4.6.3-stable |
| Language | GDScript only. No C#, no C++ modules, no GDExtension | n/a |
| Renderer | `gl_compatibility` (OpenGL 3.3 / GLES3). Chosen so it runs headless and on any PC; Forward+ can be switched on later in Project Settings | n/a |
| Export templates | 4.6.3 stable templates (only needed to build an .exe) | `Godot_v4.6.3-stable_export_templates.tpz` from the same release page, or Editor > Manage Export Templates > Download |
| Addons / plugins | **None.** No godot_voxel, no Terrain3D, no Jolt settings, no asset store packages | n/a |
| External art, audio, fonts | **None.** All visuals are generated in code (voxel meshes with vertex colours) | n/a |
| Build tooling (optional) | bash, plus `xvfb-run` for screenshots on Linux | Linux package manager |

Nothing else is required. There is no package manifest to restore.

## 2. Opening and running

1. Install Godot 4.6.3 standard.
2. Unzip this folder anywhere. In the Godot Project Manager choose Import, then pick `project.godot`.
3. The first open re-imports the project and rebuilds the hidden `.godot/` cache folder (deliberately not shipped, Godot regenerates it).
4. Press F5. The main scene is `scenes/battle.tscn` (the village-edge voxel map).
   - Tab switches between the battle map and the weapon test range (`scenes/test_range.tscn`).
   - Camera: WASD pan, Q/E rotate, mouse wheel zoom, right-drag orbit, R reset.
   - Hovering a voxel shows its material, durability and HP in the HUD.

## 3. Tests and builds

Run the headless test suite (20 tests, all passing at handoff):

```
godot --headless --path . --script res://tests/run_tests.gd
```

The runner finds every `tests/test_*.gd`, runs each `test_*` method, prints PASS/FAIL, and exits with code 1 on any failure.

Full build (tests, then Windows export, then a Linux smoke test that launches the exported game and checks it loads its data):

```
tools/build.sh /path/to/godot
```

Output: `build/windows/HouseOfDouglas.exe` (single file, PCK embedded). On Windows without bash, export from the editor instead: Project > Export > "Windows Desktop" > Export Project.

Export presets live in `export_presets.cfg`. Note the include filter `data/*.json, data/*/*.json`: the JSON data files are read at runtime with `DirAccess`/`FileAccess`, so they must be packed explicitly. If you add a deeper folder under `data/`, extend that filter or the exported game will not find the files.

Screenshots (Linux, virtual display):

```
xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 \
  --script res://tools/screenshot.gd -- res://scenes/battle.tscn out.png 30 [tx tz yaw pitch dist]
```

## 4. Project structure

```
project.godot              Godot project (name, main scene, 1600x900, gl_compatibility)
export_presets.cfg         Windows Desktop + Linux smoke-test presets
README.md                  Original repo README (status per milestone, balance notes)
HANDOFF_README.md          This file
data/                      ALL tunable numbers, JSON, each with a "source" field
  rules.json               Global rules: 3 s per turn, 4 AP, energy scale, voxel size 500 mm,
                           map 192x32x192 voxels, chunk 16, mob size 12, morale bands
  materials.json           Material model (ids 0-10), used by voxels, armour and alloys
  weapons/*.json           13 weapons (Lee-Enfield baseline 100, Express Mk1/Mk3/LMG,
                           Spats-25A, DSL-CX, Remington, Martini-Henry, muzzle-loader,
                           Enfield revolver, spear, throwing spear, sword)
  ammo/*.json              .45 Express Type A/B, Spats-25 canister and slug
  armour/*.json            Buff coat, mail and helmet
  units/*.json             5 House units, 6 Mahdist unit types
sim/                       RULES LAYER: deterministic, integer-only, no nodes
  game_data.gd             GameData: loads and validates every JSON file
  rng.gd                   SimRng: seeded 32-bit xorshift (golden values tested)
  voxel_grid.gd            VoxelGrid: material + HP arrays, damage, dirty chunks, checksum
  maps/village_edge.gd     VillageEdgeMap: procedural map generator (integer only)
scenes/                    PRESENTATION LAYER: reads sim/, never changes rules
  battle.gd / .tscn        Builds map, sun, environment, HUD, hover info
  voxel_world.gd           Node3D holding chunk meshes; rebuilds dirty chunks; ray pick
  voxel_mesher.gd          Chunk mesher (terrain / smooth / block render modes)
  orbit_camera.gd          Tactics camera
  test_range.gd / .tscn    Weapon table and range scene vs. the Lee-Enfield baseline
tests/                     Headless test runner + 20 tests (data, rng, voxel/map)
tools/build.sh             Tests + exports
tools/screenshot.gd        Renders a scene to PNG
screenshots/               Reference images of each milestone's look
docs/
  README.md                Code rules for this repo (read first)
  COMBAT_DESIGN_v0.1.md    Full combat design (AP, Nerve, ballistics, morale, AI, weapons)
  reference/               Older material kept for context:
    HOD_ARMOURY.md         Samuel's lore on House weapons (from an earlier prototype)
    OLD_TS_PROTOTYPE_DESIGN.md  Superseded TypeScript hex prototype design
    research_notes/        Historical research on Abu Klea, Atbara, Omdurman, etc.
```

### Architecture rules (please keep them)

1. **`sim/` is the rules.** It never touches nodes, physics, `randf()`/`randi()`, or floats that feed a result. It uses `SimRng` and integers (millimetres, integer energy). This is so the same seed gives the same result on every PC (needed for replays and later co-op).
2. **`scenes/` is presentation only.** Meshes, lighting, camera and noise for colour variation live there. Changing how something looks must never change `VoxelGrid.checksum()`.
3. **Every tunable number lives in `data/`** with a `source` field (`"assumed"` marks a placeholder awaiting approval).
4. **Every rule in `sim/` gets a headless test.** The map checksum golden value is `598716008`; it changes only when the map generator intentionally changes (update the test in the same commit).

## 5. Implementation status against the Milestone 2 request

Naming note: in the original plan, "Milestone 2" meant units and turns. Samuel now uses "Milestone 2" for the Nile Valley environment. Nothing from either is built yet.

| # | Requested | Status | Where |
| --- | --- | --- | --- |
| 1 | Complete editable project | **Included** | whole ZIP |
| 2 | All source, scripts, config | **Included** (1,540 lines of GDScript) | `sim/`, `scenes/`, `tests/`, `tools/`, `project.godot`, `export_presets.cfg` |
| 3 | Voxel terrain generation and material definitions | **Included.** Procedural village-edge map: dunes, a 1.5 m deep dry stream bed (khor), packed earth ground 2 m thick. 11 materials with resistance, deflection angle, durability, density | `sim/maps/village_edge.gd`, `data/materials.json` |
| 4 | Building and architecture generation | **Included, basic.** Six mud-brick houses (1 m walls, timber doors, firing slits, beam ends), one ruined; a walled compound; stone well; ruin wall; sheet-iron shed; thorn zariba; sandbag rings. All hand-coded functions with box fills, no templates or prefab system | `sim/maps/village_edge.gd` (`_house`, `_compound`, ...) |
| 5 | Rendering, shaders, asset dependencies | **Included.** No custom shaders: one `StandardMaterial3D` with vertex colours, cull disabled. Mesher modes: `terrain` (smoothed heightmap), `smooth` (surface-nets style, per-material wobble), `block` (hard edges). Sun with shadows, ambient light, fog. **No external assets exist** | `scenes/voxel_mesher.gd`, `scenes/battle.gd` |
| 6 | Collision, durability, destruction | **Partial.** Each voxel has HP from its material's durability. `VoxelGrid.damage(x,y,z,amount)` removes a voxel at 0 HP and marks chunks dirty; `VoxelWorld` remeshes dirty chunks (6 per frame). Mouse picking uses a custom DDA ray walk. See "not implemented" below | `sim/voxel_grid.gd`, `scenes/voxel_world.gd` |
| 7 | Build instructions, dependencies | **Included** | this file, `tools/build.sh` |

### Not implemented yet (nothing is hidden; it does not exist yet)

- **Ballistics:** no projectile ray walk through voxels, no penetration/energy loss, no deflection, no body zones. The data for it exists (`resistance`, `hardness_deg` in materials; energy in weapons/ammo) and the method is specified in `docs/COMBAT_DESIGN_v0.1.md`.
- **Structural collapse:** no support/connectivity check. Voxels left floating after damage stay floating.
- **Physics collision:** no `CollisionShape3D`, no `StaticBody3D`, no Jolt. Nothing in the game uses Godot physics; picking is a custom ray walk. Units do not exist yet, so nothing walks on terrain.
- **Sub-voxel (finer) collision:** not started.
- **Units, turns, AP, pathfinding, AI, morale, win/loss:** not started (planned milestones 2 to 6).
- **Nile river and water, vegetation (date palms, acacia, dom palms, grass), agriculture (fields, irrigation channels, shaduf/saqiya):** not started. No water material exists yet.
- **Custom shaders, textures, character models, audio, UI art:** none.
- **Save/load, menus, settings:** none.

## 6. What is not in this ZIP, and how to get it

| Missing | Why | How to retrieve |
| --- | --- | --- |
| Godot 4.6.3 editor and export templates | Third-party binaries (about 1.2 GB with templates) | GitHub release page in section 1 |
| `.godot/` folder | Generated cache, rebuilt automatically on first open | Open the project in Godot |
| `build/` (the exported .exe) | Build output, not source. Samuel already has the M1 build in `Documents\House of Douglas builds` | Run `tools/build.sh` or export from the editor |
| Git history (commits, branches, pull requests) | A ZIP carries files, not history | GitHub repo `samwyz-svg/house-of-douglas-tactics`. Branches stack: `m0-foundation` (PR #2) → `m1-voxel-map` (PR #3) → `m1b-less-blocky` (PR #4). This ZIP equals `m1b-less-blocky` plus the docs added for handoff. Merge PRs #2, #3, #4 in that order. PR #1 is an older, superseded TypeScript prototype |
| First Battle Prototype Plan (milestones, scope, enemy weapon sources) | Lives as a Claude Doc; could not be exported to a file in this pass | https://claude.ai/artifact/QLFUSse7mrjuc7csrQ1ib9. Open it and use ⋯ > Export > Markdown. Summary below |
| Scope doc v0.1 (whole-game scope: workshop, research, 4X, social) | Claude Doc | https://claude.ai/artifact/5DQXAVFJkuiAvpNnBtGZHQ, export the same way |
| Samuel's own company files (Night Walkers ballistics, DMHAS armour, SPATS docs) | Never shared as files with this project; only pasted excerpts, which are already folded into the combat doc and `data/` | Samuel's own files |

### Plan summary (from the Prototype Plan doc)

Goal: one playable battle, 5 House units vs. about 40 Mahdist enemies in mobs, on a 96 m x 96 m x 16 m map of 0.5 m voxels.

| # | Milestone | State |
| --- | --- | --- |
| 0 | Foundation: project, data, tests, Windows export | Done (PR #2) |
| 1 | Voxel map: grid, mesher, village edge, camera (+ "less blocky" pass) | Done (PRs #3, #4) |
| 2 | Units and turns: placement, 4 AP, Move from load, movement ring, pathfinding (AStarGrid2D on a 1 m walkable grid) | Not started |
| 3 | Free aim and ballistics: spread rings, voxel ray bullets, penetration/deflection, body zones, voxel damage, demolition charge | Not started |
| 4 | Morale: suppression, Nerve, band morale | Not started |
| 5 | Enemy AI: mob volleys, flow fields, charges, riders, overwatch | Not started |
| 6 | Full battle: win/loss, report | Not started |
| 7 | Tuning | Not started |

Weapon decisions by Samuel: the Lee-Enfield is the energy-100 baseline and appears only on the test range (later, as the rifle of English allies). Enemies carry historically accurate arms: spears, throwing spears, swords; captured Remington rolling-blocks (.43 Egyptian, energy 82); a few Martini-Henrys (about 95); old muzzle-loaders. Baggara riders: spear and sword, no carbines; one in three carries a captured revolver (a game choice).

## 7. Suggested approach for the next work (unified material-aware ballistics and structure)

These are recommendations that fit the existing code; nothing here is built.

**Projectile walk (in `sim/`, integers only).** Represent a shot as an origin and direction in millimetres. Walk voxels with an integer 3D DDA (Amanatides-Woo with fixed-point `t`). For each solid voxel entered, compute path length inside it (mm) and subtract `resistance * path_mm / 500` from the shot's energy. Deflect when the impact angle against the face normal is shallower than `hardness_deg` (use an integer angle lookup table, not `acos`). Apply voxel damage proportional to energy spent. Stop when energy ≤ 0. Return a list of events (voxels hit, damage, exit energy, units hit) so `scenes/` can draw tracers and debris without affecting rules. Seed any randomness through `SimRng.for_shot(match_seed, shot_number)`.

**Thickness.** It falls out of the walk: a 1 m mud-brick wall is 2 voxels, so a round loses 2 x 45 = 90 energy at a straight angle and more at an oblique one, because the path inside is longer.

**Finer collision where needed.** Keep 0.5 m voxels as the rule grid. For thin things (doors, sheet iron, palm trunks, people) add per-voxel "sub-shape" data: a material id plus a fill mask or a thickness in mm (e.g. a 5 cm plank in one 0.5 m voxel). The ray walk then uses the thin thickness instead of 500 mm. Body zones for units should be their own small shapes (capsules or boxes in mm) tested along the same ray, not voxels.

**Structural collapse.** After a damage batch, run a flood fill from ground-anchored voxels (earth at y = 0, or a `support` flag) over the voxels near the change. Anything solid not reached is unsupported: convert it to rubble (drop it down the column, or remove and spawn presentation-only debris). Keep the region bounded to the touched chunks plus a margin to stay fast. Optionally add per-material `max_span` so long unsupported mud-brick roofs sag and fall even when connected.

**Godot physics.** If units need physics bodies or Jolt debris, generate collision only in `scenes/` (e.g. a `ConcavePolygonShape3D` per chunk from the mesher's triangles, rebuilt with the mesh). Never let physics decide a rule result.

**Nile Valley environment.** Add materials for water, wet silt/mud, palm wood, foliage, crops and reed/thatch to `materials.json`. Write a new generator in `sim/maps/` (e.g. `nile_bank.gd`) beside `village_edge.gd`: river channel and banks, cultivated strip with irrigation ditches, dom and date palms as voxel trunks with presentation-only fronds, mud-brick compounds reusing `_house`/`_compound`. Water needs a new `render` mode in the mesher (flat transparent surface) and probably a simple shader, which is the first shader this project would have.

## 8. Contact for decisions

Design decisions belong to Samuel (project owner). Many numbers in `data/` are marked `"assumed"` and need his approval before they are treated as final.
