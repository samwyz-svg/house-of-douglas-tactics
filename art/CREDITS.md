# Art sources and licences (game assets in this repo)

Every third-party or generated asset the game loads, with its source and licence.
Add a line here whenever an asset comes into the repo.

## Poly Haven (CC0, no attribution required; listed anyway)
Downloaded 2026-12-20 from https://polyhaven.com via its public API, 1k JPG
diffuse + OpenGL normal map (ground at 1024 px, the rest resized to 512 px).
Folder: `art/thirdparty/polyhaven/`. Licence: https://polyhaven.com/license (CC0).

| File stem | Poly Haven asset | Used for |
|---|---|---|
| sand_01 | https://polyhaven.com/a/sand_01 | base sand, mixed with ChatGPT's sand |
| gravelly_sand | https://polyhaven.com/a/gravelly_sand | gravel patches on the plain |
| dry_ground_rocks | https://polyhaven.com/a/dry_ground_rocks | stony ground under the scrub |
| aerial_sand | https://polyhaven.com/a/aerial_sand | trampled sand on tracks (diffuse only) |
| rock_boulder_dry | https://polyhaven.com/a/rock_boulder_dry | stone voxels, hill slopes on the horizon |
| weathered_planks | https://polyhaven.com/a/weathered_planks | timber voxels (crates, wagons), wagons beyond the map |
| hessian_230 | https://polyhaven.com/a/hessian_230 | sandbag and sack voxels |
| rusty_metal_02 | https://polyhaven.com/a/rusty_metal_02 | sheet and cast iron voxels (the truck) |
| rough_linen | https://polyhaven.com/a/rough_linen | tent canvas |
| kloofendal_43d_clear_puresky_2k.hdr | https://polyhaven.com/a/kloofendal_43d_clear_puresky | sky |

## Prototype props, Meshy (generated on Samuel's paid Meshy plan; the account holder owns the output)
Folder: `art/props/`. From `C:\HOD Game\assets\models` (full notes in that folder's
CREDITS.md). Slimmed for the game with gltf-transform: textures 512 px, mesh
simplified to about 35% (3-4k triangles each).
ammo_box (wrong mark, retexture later), biscuit_box, grain_sack, sandbag,
stores_crate, water_cask, wire_reel.

## ChatGPT (generated for this project)
`art/tofrek/` textures and scrub sprites; see `art/tofrek/README.md`.

## Battle characters, weapons and horse, Meshy (generated on Samuel's paid Meshy plan; the account holder owns the output)
Folder: `art/units/`. From `C:\HOD Game\assets\models` and the raw Meshy clip files in
`C:\HOD Game\tools\meshy_jobs\chars\` (full notes in that folder's CREDITS.md).
Rigging, the Idle, Walk and Run clips and the fighting clips (`art/units/clips`) are
Meshy's auto-rig and animation library.
Slimmed with gltf-transform (textures 512 px, mesh simplified); how, and the
known gaps, in `docs/art/characters.md`.
house_rifleman, house_officer, enemy_spear, enemy_rifle, enemy_rider, enemy_horse,
remington_rolling_block, martini_henry (inaccurate lever), spear_thrusting,
spear_throwing, kaskara.
house_big_man, broadsword and service_revolver (24 Dec 2026): the man from a picture made with
Meshy's image tool, the weapons from text. house_big_man keeps 1024 px textures.

`art/units/lee_enfield.glb`: made by Claude in code (tools/make_lee_enfield.gd),
no third-party source; low-poly Magazine Lee-Enfield Mk I (1895 pattern, long
rifle) at real size, 1.257 m. It is the House riflemen's stand-in only: the
House Express rifle is not designed yet (conflicts C1 and on in the asset audit).
Spears are scaled in the game to the historical lengths in
docs/reference/research_notes/spear_lengths.md (thrusting 2.2 m, rider 2.9 m).

## Characters (earlier kit work, not loaded by the battle)
See the README in each `art/models/*` folder (Quaternius CC0 base, Poly Haven CC0 fabrics).

`art/units/dsl_cx.glb`: made by Claude in code (tools/make_dsl_cx.gd), no
third-party source. Provisional look for the Ottawa Scouts' DSL-CX repeating
pneumatic crossbow (no canon drawing exists), about 0.94 m long, about 1.2k
triangles, flat colours. Searched first for a CC0 or CC-BY crossbow
(2026-12-20); the free ones found were medieval or fantasy designs that don't
fit a pneumatic repeater with a cassette, so none was used.

## Gun sounds: The Free Firearm Sound Library (CC0, no attribution required; listed anyway)
Downloaded 2026-12-22 from https://opengameart.org/content/the-free-firearm-sound-library.
Recorded by Ben Jaszczak, Brian Nelson, Kevin Heras and Matthew Nanney. Cut, compressed
and repitched by `tools/assets/cut_gun_sounds.py`.

| File stem | Recording | Used for |
|---|---|---|
| rifle | Marlin 336 and SKS | House Express rifles |
| rifle_quiet | Savage 10 (muffled) | the officer's suppressed Mk3 |
| lmg | AK-47, single shots | House LMG |
| spats | Mossberg and Charles Daly 12 gauge shotguns, pitched down | Spats-25A |
| black_powder | Mosin Nagant, pitched down and muffled | enemy rifles |

## Sounds (made in code for this project)
`audio/sfx/`: everything except the guns below is synthesised by `tools/assets/make_sounds.py`.

## Swappable House heads and hat, Meshy (2026-12-22, paid plan)
`art/units/house_head_01.glb` to `house_head_10.glb`: Meshy image to 3D from ten faces on
the project's House face sheets, refitted in Blender (about 3,000 to 3,700 triangles).
`slouch_hat.glb` and `house_rifleman_headless.glb` are cut from `house_rifleman.glb`.
`house_officer_head.glb`: the House Officer's head, Meshy, refitted in Blender with glasses
modelled in code. `house_officer_headless.glb` is cut from `house_officer.glb`.

## Pistols and medic's kit (made in code for this project, 2026-12-24)
`art/units/helical_pistol.glb`, `pistol_50.glb`, `medic_satchel.glb`, `medic_armband.glb`: built by
`tools/make_sidearms.gd`. `audio/sfx/pistol_*.ogg` and `pistol_50_*.ogg` are cut from the SKS shots
above (CC0) by `tools/assets/make_pistol_sounds.py`.
