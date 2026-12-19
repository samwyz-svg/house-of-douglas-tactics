# House of Douglas: First Battle Prototype Plan

Dec 9, 2026 · Samuel

The first build is one playable battle: 5 House units against about 40 enemies in mobs, on a small destructible voxel map, in Godot 4 with placeholder art. It follows the v0.1 prototype section of the combat design doc. Expansions (workshop, research, 4X, social) come after this slice works. Nothing is built until Samuel approves this plan.

## Questions for Samuel before building

Each question has a recommended answer. If Samuel says "go with the recommendations", building can start.

1. **Voxel approach.** Recommended: a simple custom voxel grid written for this game, not the godot\_voxel addon (reasons under Engine and voxel choice).
2. **Voxel size and map size.** Recommended: 0.5 m voxels on a map about 96 m by 96 m and 16 m tall (192 x 192 x 32 voxels). The design doc's 64 x 64 x 16 map is small for rifles: a unit moves 18 m a turn, so 64 voxels of 1 m would be crossed in 4 turns, and a 1 m voxel makes a 3-voxel mud brick wall 3 m thick.
3. **The 5 player units.** Recommended: hero with Express Mk3, hero with Express Mk1, fire team of 3 (Express LMG plus 2 Express rifles), Spats-25A team of 2, and a scout pair (DSL-CX crossbow plus rifle). The design doc's slice had 4 units; the scout pair is the fifth.
4. **Where the Lee-Enfield appears.** Answered by Samuel: only as the baseline on a test range scene in this slice. It is also the rifle of any English allies the House meets, so its data file is kept for later campaigns. Enemies use historically accurate weapons (see Enemy weapons).
5. **Move and AP.** Recommended for the slice: keep the doc's current rules (4 AP; each AP spent on something other than moving removes a quarter of Move). Both are single settings, so they can be changed after playtesting.
6. **How builds reach Samuel.** Recommended: a Windows build (a zipped .exe, no install) copied to a folder on Samuel's PC at each milestone, plus screenshots in the project thread. Which folder? Default: a new folder `Documents\House of Douglas builds`.
7. **Repo description.** The repo README calls the game "a tactical RPG in the style of Final Fantasy Tactics". Recommended: replace that with an original one-line description, since the game must not present itself as a copy of another game.
8. **Spats ammunition in the slice.** The company files and the design doc disagree (canister, OC pepper and slug versus canister and armour-piercing). Recommended for the slice: canister and slug only.

## Scope of the slice

The slice proves four things: free aim through voxels, deterministic penetration, suppression breaking a charge, and an enemy turn that stays under 20 seconds at about 40 enemies.

| Area | In the slice | Left out |
| --- | --- | --- |
| Map | One village edge: mud brick houses, a thorn hedge, a ditch, open ground. 5 materials (mud brick, timber, stone, sandbag, sheet iron) plus earth and flesh | Collapse of floating voxels, more maps, map editor |
| Player side | 5 units (see question 3). Teams act as one unit with several bodies | Levelling, permanent death rules, attendants |
| Enemies | About 40: spear mobs and rifle mobs (mob size is one setting, tested at 12 and at 8), a leader per mob, a marksman pair with captured Martini-Henry rifles, a group of 3 riders as placeholder shapes | Horse models and animation, captured gun crews, banner mob, English allies (Lee-Enfield) |
| Turns | Player turn then enemy turn, 3 seconds each, 4 AP, Move from load, Nerve | Fortify phase, fast-forward polish |
| Aiming | Free aim with inner and outer spread rings, every bullet traced through voxels, 6 body zones, penetration and deflection with integer maths | Bullet drop, ricochet chains |
| Weapons | Lee-Enfield (baseline 100, test range only), Martini-Henry (enemy marksmen), Express Mk1 and Mk3, Express LMG, Spats-25A, DSL-CX, one demolition charge. Enemy arms as listed under Enemy weapons | Workshop screen, heat beyond a simple counter, Spats-25B, VX-7 |
| Morale | Suppression, Nerve, band morale (shaken at a quarter lost, broken at half), charges, rider gallops, overwatch | Surrender, rally abilities beyond one |
| Destruction | Gunfire and the charge remove voxels by durability | Structural collapse, Jolt debris, ragdolls |
| Win and loss | Win by routing or killing every band; lose if all player units fall or falter | Campaign, rewards, saving |
| Art | Capsules and boxes in team colours, band colours and banner icons, intent arrows | Characters, animation, sound |

## Enemy weapons (Mahdist forces, Sudan 1898)

Every enemy carries the weapons the Mahdist forces actually used: mostly spears and swords, with single-shot Remington rifles captured from the Egyptian army as the main firearm, a few Martini-Henrys, and some old muzzle-loaders. Tags: \[S\] stated in a source below, \[C\] calculated from sourced figures, \[A\] assumed for the game and stored as `"source": "assumed"`. Game energy = ft-lb divided by 19.1, the same scale as the Lee-Enfield at 100.

| Enemy type | Historical arms | Game stats | Tag |
| --- | --- | --- | --- |
| Spear mob (the bulk) | 10 ft thrusting spear, short throwing spears, straight double-edged cross-hilt sword, dagger. Shields seldom used except by the Beja; where used, hide shields | Melee on contact; throwing spears as a short-range attack of 1 AP (range about 20 m, low energy) | Arms \[S\]; spear range and AP \[A\] |
| Rifle mob | Remington rolling-block in .43 Egyptian, captured from the Egyptian army; riflemen trained, in standards of about 100; one or two leather bandoliers | Energy 82 (400 gr at 1,330 ft/s, 1,570 ft-lb). Fire 1 AP, reload 3 AP, so 1 shot a turn, like the trained single-shot row in the combat doc. 30 rounds per man. Wide spread. Jam and misfire chance above House weapons (worn rifles, poor ammunition) | Energy \[S\]; rate \[A\] from Martini rate; rounds and spread \[A\]; poor ammunition \[S\] |
| Old-gun mob (optional mix-in) | Percussion muzzle-loaders | Energy about 96 (modelled on a 530 gr ball at 1,250 ft/s). 3 to 4 shots a minute, so one volley then about 5 turns to reload: in practice one volley per fight | Use \[S\]; ballistics \[C\] from the Pattern 1853 Enfield as a stand-in |
| Marksman pair | Martini-Henry .577/450, captured from Egyptian forces; rare in Mahdist hands | Energy about 95 (485 gr at 1,300 ft/s, about 1,820 ft-lb). 12 rounds a minute, so 1 shot a turn. Effective range 370 m. Real aim, not mob spread. Cartridges can stick in a fouled chamber | Figures \[S\]; energy \[C\] |
| Riders (Baggara horsemen) | Broad spear, throwing spears, sword. Firearms went to horsemen only occasionally, for scouting or patrols; no cavalry regularly armed with rifles | Charge with spear (free strike on contact), throw spears from the saddle, sword in melee. No carbines. One rider in three carries a captured revolver \[A, game choice\]: modelled on the British Enfield Mk II (6 rounds, 600 ft/s, effective range 22 m \[S\]); energy about 11 \[C, assuming a 265 gr bullet\]; 1 AP per shot, 4 AP to reload, 6 spare rounds; spread from the saddle twice a mob rifle's \[A\] | \[S\] |
| Leader | Sword; some Mahdists wore chain mail and steel helmets | Sword in melee; mail and helmet as armour on torso and head | \[S\]; who wore it \[A\] |

**Change from the combat design doc.** The doc gives riders carbines fired from the saddle. The sources say Mahdist horsemen were not regularly armed with firearms, so this plan arms them with spears and swords, plus a few captured revolvers as a game choice (Samuel's call). No source read mentions Mahdist horsemen using revolvers, so they stay rare and weak: a last-moment shot at close range, not a reason to stay out of reach. Their skill stays as decided: high Nerve and strong in melee.

**Range on a 96 m map.** Every enemy firearm reaches across the whole map (Martini-Henry effective to 370 m, muzzle-loader to about 270 m), so on the map range only widens spread. The mobs' real limits are rate of fire, ammunition and accuracy.

**Not sourced.** No source read gives Mahdist marksmanship figures or rounds carried per man; the wide volley spread and 30 rounds are game choices.

The Lee-Enfield appears only on the test range in this slice. Its data file stays as the rifle of English allies in later campaigns.

## Engine and voxel choice

Recommendation: Godot 4.6.3 (the newest stable release, checked 9 Dec 2026; 4.8 is still a release candidate), GDScript, and a simple custom voxel grid. This needs no custom engine build and no addon.

|  | Custom voxel grid (recommended) | godot\_voxel by Zylann |
| --- | --- | --- |
| Engine | Official Godot download, nothing extra | Mainly a C++ module that needs a custom Godot build; a GDExtension version exists but is newer and less tested |
| Fit for a 192 x 192 x 32 map | About 1.2 million voxels, 1 byte each for material plus durability; meshed in chunks of 16 voxels | Built for huge or endless terrain, far beyond this need |
| Deterministic simulation | The rules read our own integer arrays, so every machine gets the same result | Its data would still need to be mirrored into our own grid for the rules |
| Look | Blocky cubes per material (fits placeholder art; smoothing can come later) | Blocky or smooth terrain, LOD |
| Risk | We write and maintain the mesher (a few hundred lines) | Tied to the addon's release pace for each Godot update |

Why GDScript and not C#: it runs in the standard Godot download and exports to Windows without .NET. If a hot loop (ray walks, meshing) turns out slow, only that piece moves to C++ later; the doc's estimate is a few milliseconds per enemy volley, so this is not expected.

Other built-ins used: AStarGrid2D for movement on a 1 m walkable grid derived from the voxels, and Jolt (built into Godot 4.4 and later) only later, for debris.

## Data-driven stats

Every number Samuel may want to balance lives in plain text files in one folder, so a balance change is one edit and never touches code. The files are JSON, readable in any text editor.

| File | Holds | Example values |
| --- | --- | --- |
| `data/materials.json` | Resistance, hardness (deflection angle), durability, density for every material: mud brick, timber, stone, sandbag, sheet iron, earth, flesh, Vanadium Steel, TriMetal | Mud brick resistance 45; door plank 20 |
| `data/weapons/*.json` | One file per weapon: energy, AP per shot, magazine, reload, spread, recoil, weight, ammo types | Lee-Enfield: energy 100, 2 AP per shot, 10 rounds, spread 1.0, recoil 1.0 |
| `data/ammo/*.json` | Cartridge energy and behaviour (canister pattern, slug, steel core) | .45 Express Type B: 230 |
| `data/armour/*.json` | Body zones covered, material, thickness, weight | Hard leather buff coat |
| `data/units/*.json` | Heroes, teams, enemy types: Nerve, members, loadout, skill | Rider: Nerve 18, suppression threshold +1/3 |
| `data/rules.json` | Global settings: AP per turn, max mob size, Move bands by load, morale thresholds, seconds per turn | Max mob size 12; Light load 15 kg, Move 18 m |

The Lee-Enfield is the reference: every weapon's energy is stored as game energy (real ft-lb divided by 19.1), and a test checks that the Lee-Enfield stays at 100 and that every other weapon in the file matches the doc's table. Values the doc marks as assumed or \[E\] carry a `"source": "assumed"` field so they are easy to find and replace when Samuel approves real numbers. A test also loads every file on each change and rejects missing or out-of-range values.

## Milestones

Each milestone is one pull request and one Windows build. Samuel reviews a build before the next milestone starts, so the order can change after any of them.

| # | Milestone | What gets built | What Samuel sees |
| --- | --- | --- | --- |
| 0 | Foundation | Godot project, data folder, test runner, Windows export, separate simulation and presentation folders | A window that opens and shows the empty test range; all tests passing |
| 1 | Voxel map | Voxel grid, chunk mesher, the village edge map, orbit camera | Fly the camera around the village: houses, hedge, ditch, in material colours |
| 2 | Units and turns | Unit placement, turn loop, 4 AP, Move from load, movement ring, pathfinding | Select a unit, see where it can reach, move it, end the turn |
| 3 | Free aim and ballistics | Spread rings, voxel ray bullets, penetration and deflection, body zones, damage, voxel damage, demolition charge | Aim at an enemy behind a door and watch the round go through; shoot holes in mud brick; blow a wall |
| 4 | Morale | Suppression, Nerve, band morale, shaken and broken states | Pin a mob with the LMG and watch it go to ground, then break |
| 5 | Enemy AI | Mobs with volleys, band orders, flow fields, charges, riders, intent arrows, overwatch | The first full enemy turn: mobs advance, volley and charge; riders gallop into overwatch |
| 6 | Full battle | Teams with several bodies, one hero ability each, win and loss, simple battle report | The whole battle playable start to finish |
| 7 | Tuning | Balance passes from Samuel's notes, only data edits where possible | A build per round of feedback |

After milestone 7 the slice is done and the expansions start, in the order Samuel picks (workshop and crafting first is the natural next step, since weapons are already data).

## How Claude builds and tests without Samuel installing anything

All of this was checked on 9 Dec 2026 in Claude's build environment.

| Step | Status | Notes |
| --- | --- | --- |
| Download Godot 4.6.3 | Works | The official Linux release downloads from GitHub |
| Run Godot headless (no screen) | Works | Ran a test script with `--headless`; this is how the rules tests run on every change |
| Render screenshots | Works | Godot rendered a 3D scene into a PNG using a virtual screen and software graphics, so each milestone can come with pictures |
| Export a Windows .exe | Expected to work | The 4.6.3 export templates downloaded (about 1.2 GB); the first real export happens in milestone 0 |
| Deliver to Samuel's PC | Works | Samuel's Windows PC is linked to the project; builds can be copied into a folder Samuel approves |

What Claude cannot do is play the game with a mouse and judge how it feels. Samuel's playtests at milestones 3, 5 and 6 are where feel gets checked. Installing Godot is optional and only needed if Samuel wants to open the project and look inside.

## Where the work lands

The repo [samwyz-svg/house-of-douglas-tactics](https://github.com/samwyz-svg/house-of-douglas-tactics) holds only a README and one commit, so the project starts clean there. Each milestone goes on its own branch and pull request for Samuel to merge.

- `project.godot` and `scenes/` for the presentation layer (camera, meshes, UI)
- `sim/` for the combat rules: plain GDScript with integer maths that never reads the scene tree
- `data/` for the stat files above
- `tests/` for headless tests, including the same-seed, same-result check
- `docs/` linking the design and plan docs

Windows builds are not stored in the repo; they go to Samuel's PC and, later, to GitHub Releases. The Claude Code Game Studios setup is not part of this plan; it can be added separately if Samuel still wants it.

## Risks

| Risk | Why it matters | Plan |
| --- | --- | --- |
| Determinism | Co-op and replays need identical results on every PC; floats can differ between CPUs | Rules use integers only (millimetres, angle lookup tables); a test fires the same seeded shots and checks the exact same hits on every change |
| Enemy turn length | A slow enemy turn ruins a 5 vs 40 fight | Mob-level decisions, one flow field per mob, a timing test that fails above 20 seconds |
| Free aim readability | Players must trust the rings | Show every body zone and voxel inside the rings before the shot; Samuel judges this at milestone 3 |
| Unapproved stats | Many numbers in the design doc are assumptions or \[E\] estimates | Marked `assumed` in the data files; the slice uses them until Samuel replaces them |
| Scope creep | The design doc lists far more weapons and systems than the slice needs | Only the weapons in the scope table; anything else waits for after milestone 7 |
| Windows warning | An unsigned .exe triggers a SmartScreen warning on first run | Expected for test builds (click "More info", then "Run anyway"); signing is a Steam-release task |
| Feel cannot be tested by Claude | Rules tests prove the maths, not the fun | Playtest builds at milestones 3, 5 and 6 |

## Sources

- [Combat System Design v0.1](https://claude.ai/artifact/RjSuZxsj7ZBZWzyFZN6yrR), the v0.1 combat prototype section
- [Godot 4.6.3 maintenance release](https://godotengine.org/article/maintenance-release-godot-4-6-3/)
- [Getting Voxel Tools (godot\_voxel)](https://voxel-tools.readthedocs.io/en/latest/getting_the_module/)
- [A Guide to Mahdist Armies (Courier)](https://stefanov.no-ip.org/MagWeb/courier/v43/tcv43mah.htm)
- [History: Armies of the Mahdi (Warlord Games)](https://www.warlordgames.com/history-armies-of-the-mahdi-1881-1898/)
- [Battle of Omdurman (World History Encyclopedia)](https://www.worldhistory.org/article/2916/battle-of-omdurman/)
- [Battle of Omdurman (Wikipedia)](https://en.wikipedia.org/wiki/Battle_of_Omdurman)
- [Churchill's account of Omdurman (Fordham sourcebook)](https://sourcebooks.web.fordham.edu/mod/1898churchill-omdurman.asp)
- [.43 Egyptian (Wikipedia)](https://en.wikipedia.org/wiki/.43_Egyptian)
- [Remington Rolling Block rifle (Wikipedia)](https://en.wikipedia.org/wiki/Remington_Rolling_Block_rifle)
- [Martini–Henry (Wikipedia)](https://en.wikipedia.org/wiki/Martini%E2%80%93Henry)
- [Pattern 1853 Enfield (Wikipedia)](https://en.wikipedia.org/wiki/Pattern_1853_Enfield)
- [Enfield revolver (Wikipedia)](https://en.wikipedia.org/wiki/Enfield_revolver)
