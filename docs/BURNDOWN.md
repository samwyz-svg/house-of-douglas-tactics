# Burn-down to first playable

Updated 2026-12-19 by Claude. Built from this repo (docs/, branches, open PRs),
not from memory. Doc copy: https://claude.ai/artifact/PmACyYFu2KBcFTChVBwTWa

**Goal:** one battle you can play start to finish on Windows: select a unit,
move, shoot, end turn, the enemy moves and attacks, you win or lose, restart.
Stand-in figures (capsules and boxes) and bare-bones controls. No UI polish,
no proper characters.

**Count:** 17 done, 2 to go on the critical path (B10 delivery check and B11 Samuel's playtest).

Sizes: **S** = one working session, **M** = two or three, **L** = four or more.
Each code item is one PR on top of the last.

## Assumptions (flag these if wrong)

1. **The repo is the latest code.** Newest game code is branch
   `m1b-less-blocky` (9 Dec). Nothing newer is in the repo or the Claude
   project. If ChatGPT wrote code from the 9 Dec handoff ZIP, it needs to come
   back into the repo before B2, or it will be rebuilt from scratch.
2. **One fight** for the first playable: **Tofrek, 1885** (Samuel, 19 Dec: use a
   real battle of this campaign), 5 House units against 63 enemies in waves.
   The village-edge map stays for tests. More fights come after.
3. **Simple graphics first.** Keep the current smoothed voxel look (M1b) and
   placeholder figures. The adobe look (quality bar in `docs/art/quality-bar/`)
   and the 1 m modular wall pieces come after the first playable.
4. **Rules grid stays as is for now.** The 0.5 m voxel grid already supports
   damage, so bullets can punch holes. Moving to 1 m wall pieces with staged
   damage is a later rework of the map layer, not a blocker.
5. **Cut to "just playable".** From the approved prototype plan (milestones
   2 to 6), only what a playable fight needs stays on the critical path.
   Suppression, Nerve, overwatch, hero abilities and the battle report move to
   "after first playable".

## Done

| # | Item | Where |
|---|---|---|
| D1 | Godot 4.6.3 project, JSON data for 13 weapons, ammo, armour, 5 House units, 6 enemy types; 20 headless tests; Windows export script | PR #2 `m0-foundation` |
| D2 | Voxel grid with per-voxel HP and damage, procedural village-edge map, tactics camera, hover info | PR #3 `m1-voxel-map` |
| D3 | Less blocky look: smooth ground, rounded mud brick and sandbags | PR #4 `m1b-less-blocky` |
| D4 | Windows build of M1 on Samuel's PC | `Documents\House of Douglas builds` |
| D5 | Design docs, combat rules, prototype plan, art quality bar, AI mailbox | `docs/`, `ai/` (PR #5, merged) |
| D6 | Engine and look decisions: stay on Godot (Wicked test), adobe quality bar, Sculta rejected | `docs/tech/`, `docs/art/` |
| D7 | B1: PRs #2 to #4 merged into `main` (19 Dec) | `main` |
| D8 | B2 to B9: first playable fight. Units as stand-in figures, 1 m walk grid and pathfinding, 4 AP turns, click to select/move/shoot, bullets traced through voxels with hit chance shown, melee, enemy turn (charges, volleys, riders), mob morale, win/lose/restart. 28 tests incl. a full auto-played battle | branch `claude/project-thread-xx4dhx`, `sim/battle_sim.gd`, `sim/enemy_ai.gd`, `docs/HOW_TO_PLAY.md` |
| D9 | First fight moved to Tofrek (22 Mar 1885): scrub, half-built redoubt, stores enclosure, waves from the west and south, House teams caught outside. Transport is alt-history by choice: horses (a herd that panics and bolts), three wagons and one rare two-ton truck. Sources in `docs/reference/research_notes/tofrek_1885.md` | `sim/maps/tofrek.gd`, `data/battles/tofrek.json` |
| D10 | ChatGPT's Tofrek art in the fight: sand, trampled sand and dry-scrub ground textures, thorn texture on the hedges, scrub drawn as billboard bush sprites (about 5,000, one draw call per sprite) plus tufts, twigs and rocks on open ground | `scenes/voxel_textured.gdshader`, `scenes/battle.gd` `_build_scatter`, `art/tofrek/` |
| D11 | Feel pass (22 Dec): camera follows the action with rare close-ups, shots and strikes play in order, damage numbers, shake, kill freeze, run speeds, band headlines, longer-ranged Express rifles | `scenes/battle_director.gd`, `scenes/orbit_camera.gd`, `sim/battle_sim.gd` `scatter` |
| D15 | Enemy intentions and momentum (22 Dec): bands plan a turn ahead and keep to it, markers and arrows show the plan, kills fill a bar that pays for one heroic move per unit type | `sim/enemy_ai.gd` `make_plans`, `scenes/intent_markers.gd`, `data/abilities.json`, `data/rules.json` |
| D16 | Squads round named NCOs (24 Dec): pick an NCO, then up to 3 teams under him; bonuses near him; an NCO who goes down is wounded or dead after the battle (`nco_fates`, for the campaign to use) | `data/units/house_ncos.json`, `scenes/squad_picker.gd`, `sim/battle_sim.gd`, `tests/test_squads.gd` |
| D14 | First sounds (22 Dec): recorded guns, and code-made stand-ins for hits, blades, feet, charges, drums, buttons and wind; volume button | `scenes/battle_sound.gd`, `data/sounds.json`, `audio/sfx/`, `tools/assets/cut_gun_sounds.py`, `tools/assets/make_sounds.py` |
| D13 | Unit choice before deployment (22 Dec): points budget, unit costs, extra men per team, volleys and one figure per man | `data/units/house_units.json`, `data/battles/tofrek.json`, `sim/battle_sim.gd` `set_lineup`, `scenes/battle.gd` |
| D12 | Abilities (22 Dec): overwatch, suppression, Nerve and an ability or two per unit, ability buttons with targeting, leaders matter to band morale | `data/abilities.json`, `sim/battle_sim.gd`, `sim/enemy_ai.gd`, `scenes/battle.gd` |
| D17 | Recorded battle sounds (27 Dec): 35 free CC0 recordings replace the code-made blades, hits, falls, feet, hooves, cries, crowds, bolts, blasts, crossbow and wind; new parry clash and commander's shout; bought sounds drop into `audio/bought/` | `tools/assets/cut_battle_sounds.py`, `scenes/battle_sound.gd`, `art/CREDITS.md` |

## Critical path (in order)

| # | Item | Size | Blocked on | Notes |
|---|---|---|---|---|
| ~~B1~~ | Get PRs #2 to #4 onto `main` | S | **Samuel's OK** (S1) | They are stacked; merge #2, #3, #4 in order. Work continues on top of #4 meanwhile |
| ~~B2~~ | Units on the map: spawn 5 House units and the enemy mobs as capsules in team and band colours, standing on the ground | S | | Reads `data/units/*.json` |
| ~~B3~~ | Walkable grid and pathfinding: 1 m grid from the voxels, AStarGrid2D, movement range from load, reachable-area ring | M | | Walls block, doorways and holes open paths |
| ~~B4~~ | Turn loop and controls: 4 AP, click to select, click to move, end-turn button, simple text HUD (AP, health, whose turn) | M | | Bare-bones only |
| ~~B5~~ | Shooting v1: click a target, hit chance shown as a number, bullet traced through the voxels with energy loss, damage to the unit and to walls | L | | Simplified free aim: spread rings and the 6 body zones can come later |
| ~~B6~~ | Melee: spear and sword attacks when a mob reaches a unit | S | | Needed because most enemies are spearmen |
| ~~B7~~ | Enemy turn v1: mobs advance toward the House, rifle mobs stop and fire, riders charge, all under 20 s | L | | Simple rules, no flow fields yet |
| ~~B8~~ | Band morale v1: a mob that loses half its men breaks and runs | S | | Uses `mob_broken_loss_fraction` already in `data/rules.json` |
| ~~B9~~ | Win, lose, restart: win when every band is dead or broken, lose when all House units are down; a restart button | S | | |
| B10 | Windows build on Samuel's PC with a one-page "how to play" | S | | |
| B11 | **Samuel plays it** and sends notes | n/a | **Samuel** | This is the first playable. Fixes from the notes follow as small items |

Rough total: about 15 to 20 working sessions of Claude time, plus Samuel's
playtests. Builds go to Samuel after B4 (move around), B5 (shoot) and B10.

## Blocked on Samuel

| # | What | Blocks |
|---|---|---|
| ~~S1~~ | Done: Samuel said go (19 Dec) | |
| S2 | Close or keep old PR #1 (TypeScript prototype) | nothing |
| S3 | Play the builds after B4, B5 and B10 and say how it feels | B11 and tuning |
| S4 | Send any game code ChatGPT wrote since the 9 Dec handoff | assumption 1 |
| S5 | Carry art from ChatGPT and Gemini into the project (tasks G1 to G4, M1 to M4) | nothing on the critical path |
| S6 | Confirm the 1 m wall-piece size | A3 (after first playable) |
| S7 | Approve or change numbers marked `"assumed"` in `data/` | nothing; the game runs on them meanwhile |

## For ChatGPT and Gemini (via `ai/TASKS.md`)

None of these block the first playable; they feed the items after it.

- ChatGPT: G1 hero portraits, G2 uniform sheet, G3 emblem sheet, **G4** short
  mission briefing and win/lose lines for the first fight (plain text).
- Gemini: M1 enemy sheet, M2 environment sheet, M3 weapon sheet, **M4** second
  opinion on the enemy behaviour rules for B7 (how mobs, rifle mobs and riders
  should act), written up in `ai/MESSAGES.md`.

## Known shortcuts in the first playable

- Teams are one figure each; extra members add 100 health each and their weapons (Switch weapon).
- No throwing spears, rider revolvers, overwatch, suppression or Nerve yet (A2).
- Shot maths uses floats (ballistics, spread). Fine on one machine; must move to
  integers before replays or co-op need bit-identical results across PCs.
- Doors count as open for walking; bullets still hit them.
- Balance values are marked `assumed` in `data/rules.json` (`combat_spread_mult`, wounds, health).

## After first playable (roughly in order)

| # | Item | Size | Notes |
|---|---|---|---|
| A1 | Fixes and tuning from Samuel's playtest | S each | Data edits where possible |
| A2 | Suppression, Nerve, overwatch, rider gallops into overwatch | M | Plan milestones 4 and 5 |
| A3 | Teams with several bodies, one hero ability each, battle report | M | Plan milestone 6 |
| A4 | Full free aim: spread rings, 6 body zones, deflection | M | Plan milestone 3 |
| A5 | Demolition charge and floating-voxel collapse | M | |
| A6 | Random maps: done for the Sudan region (`sim/maps/region_map.gd`), with points-matched forces (`sim/skirmish.gd`). A map number and the chosen points give the same battle every time | S | Done 23 Dec |
| A7 | More regions for the map generator: Nile bank kit (river, palms, fields, compounds), then other regions | L | Off the critical path |
| A8 | Adobe look pass: 1 m modular wall pieces with staged damage, textures, lighting to the quality bar | L | Needs S6 |
| A9 | Stand-in characters replaced with real figures; portraits in the HUD | L | Uses ChatGPT/Gemini art |
| A10 | Cleaner combat UI (Dropnauts clarity, fewer buttons), sound | M | Deferred by Samuel |
| A11 | Workshop and weapon crafting, research | L | Next big system |
