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
hide_shield (29 Dec 2026, from `beja_hide_shield.glb`): Meshy, from the Walters Art Museum's CC0
photographs of a Beja shield (51.1398), at its real size of 0.56 m.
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

`hand_axe.glb`, `leather_shield.glb` and `maple_patch.glb` in `art/units`: made by Claude in code
(tools/make_scout_kit.gd, 30 Dec 2026), no outside material.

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

## Battle sounds: recordings from freesound.org (CC0, no attribution required; listed anyway)
Downloaded 2026-12-27 as the site's high quality previews; each page showed Creative Commons 0.
Cut, layered and repitched by `tools/assets/cut_battle_sounds.py`, which says which recording makes
which sound: bullet and blade hits, parries, falls, feet, hooves, cries, crowds, bolts, bandages, blasts,
the field gun, the crossbow and the wind.

| Recording | By |
|---|---|
| [Crossbow Shot.wav](https://freesound.org/people/spookymodem/sounds/249810/) | spookymodem |
| [Dynamite explosion in the mountain](https://freesound.org/people/felix.blume/sounds/251401/) | felix.blume |
| [Male Grunts](https://freesound.org/people/Kodack/sounds/256603/) | Kodack |
| [Sticks in dirt 2.wav](https://freesound.org/people/worthahep88/sounds/319214/) | worthahep88 |
| [Single Rock hit dirt 2.wav](https://freesound.org/people/worthahep88/sounds/319229/) | worthahep88 |
| [Sword_Clash (7).wav](https://freesound.org/people/JohnBuhr/sounds/326868/) | JohnBuhr |
| [Sword Clash](https://freesound.org/people/loudernoises/sounds/334169/) | loudernoises |
| [Body fall_02.wav](https://freesound.org/people/deleted_user_2104797/sounds/346694/) | deleted_user_2104797 |
| [Mosin Nagant Bolt Action Cycle](https://freesound.org/people/Zott820/sounds/370345/) | Zott820 |
| [Crossbow Firing and Hitting Target](https://freesound.org/people/Ali_6868/sounds/384919/) | Ali_6868 |
| [Body falling on the ground 1](https://freesound.org/people/ihitokage/sounds/395331/) | ihitokage |
| [male_hurt9.ogg](https://freesound.org/people/micahlg/sounds/413186/) | micahlg |
| [VisceralBulletImpacts.wav](https://freesound.org/people/u1769092/sounds/423301/) | u1769092 |
| [footsteps boots shoes dirt gravel walk short stop scuff.wav](https://freesound.org/people/kyles/sounds/452633/) | kyles |
| [Male Grunting In Pain](https://freesound.org/people/elynch0901/sounds/464486/) | elynch0901 |
| [Apple Hits](https://freesound.org/people/Sheyvan/sounds/470122/) | Sheyvan |
| [Voice_Male_Attack_Mono.wav](https://freesound.org/people/Nox_Sound/sounds/474651/) | Nox_Sound |
| [Crowd in panic](https://freesound.org/people/IENBA/sounds/491405/) | IENBA |
| [BODY FALL - V HVY - DIRT](https://freesound.org/people/leonelmail/sounds/504626/) | leonelmail |
| [Spade hacking sound, with gore effects](https://freesound.org/people/Mozfoo/sounds/506314/) | Mozfoo |
| [Clean fast Swoosh.aiff](https://freesound.org/people/Danjocross/sounds/507466/) | Danjocross |
| [Bolt Action Rifle Reload](https://freesound.org/people/AugustSandberg/sounds/508747/) | AugustSandberg |
| [Headshot.wav](https://freesound.org/people/Pablobd/sounds/511194/) | Pablobd |
| [SwordClash.wav](https://freesound.org/people/Amaiguri/sounds/518992/) | Amaiguri |
| [Voice_AdultMale_PainGrunts_09.wav](https://freesound.org/people/MrFossy/sounds/547209/) | MrFossy |
| [People screaming in agony when charging into battle](https://freesound.org/people/florianreichelt/sounds/563011/) | florianreichelt |
| [Grenade Explosion SFX (medium-sized, meaty, realistic)](https://freesound.org/people/unfa/sounds/609587/) | unfa |
| [Bodyfall](https://freesound.org/people/magnuswaker/sounds/614064/) | magnuswaker |
| [desert_wind.wav](https://freesound.org/people/DarkShroom/sounds/645305/) | DarkShroom |
| [S01-01_Horse trots in on hard dirt; stops; trotting out.wav](https://freesound.org/people/craigsmith/sounds/675422/) | craigsmith |
| [Cloth Tearing and Ripping - Flannel, Cotton, Scraps - Close Mic - Long & Slow / Staccato](https://freesound.org/people/ChristopherJngs/sounds/719005/) | ChristopherJngs |
| [Crossbow Fire XI](https://freesound.org/people/DUDE_X-SoundLab/sounds/752211/) | DUDE_X-SoundLab |
| [Big Character Grunts](https://freesound.org/people/IENBA/sounds/770124/) | IENBA |
| [Medium Crowd Yelling At Street Fight](https://freesound.org/people/IENBA/sounds/834338/) | IENBA |
| [malegrunt03](https://freesound.org/people/samrad20/sounds/874593/) | samrad20 |

## Buttons, drums and horns (made in code for this project)
`audio/sfx/` `ui_*`, `order`, `enemy_turn`, `your_turn`, `victory` and `defeat`: synthesised by `tools/assets/make_sounds.py`.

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

## Campaign map (2026-12-29)
`art/map/suakin_heights.png`, `art/map/suakin_ground.jpg` and `data/map/suakin.json`: made by `tools/map/` from
[Terrain Tiles](https://registry.opendata.aws/terrain-tiles/) on AWS, hosted by Mapzen, whose data here comes from SRTM,
GMTED2010 (courtesy of the U.S. Geological Survey) and ETOPO1 (U.S. National Oceanic and Atmospheric Administration).
Watercourses are worked out from the slope of the ground. The caravan road's wells and distances follow *The
Anglo-Egyptian Sudan*, vol. 2 (survey of 1897-98). `art/map/suakin_cover.png` (what grows where) is made the same way. The figures, trees and quay are the battle's own or made in code.

`art/map/pieces/`: models shared by their makers on Meshy as CC0, cut down here to a few thousand triangles each:

| File | Title on Meshy | Maker | Page |
|---|---|---|---|
| `courtyard_quarter.glb` | Souq Waqif Buildings | ammad.mustafa | https://www.meshy.ai/posts/souq-waqif-buildings-01a10c27-b114-727f-a040-77c771515c88 |
| `mosque.glb` | Domed Hammam & Mosque | AmFil | https://www.meshy.ai/posts/domed-hammam-mosque-01a25882-44b5-7157-8e9a-75ddaf068e86 |
| `dhow.glb` | white sails | numaan.k99 | https://www.meshy.ai/posts/white-sails-01a1907d-afb7-7020-977f-616b7477b03a |
| `terraced_house.glb` | Terraced Adobe House | togaykurtulus | https://www.meshy.ai/posts/019ec7a5-98c6-7d1f-a282-51496ed64b45 |
| `adobe_house.glb` | Rustic Adobe House Facade (flat roof added in code) | Maya Hobbs | https://www.meshy.ai/posts/rustic-adobe-house-facade-01a1fa84-2f3f-7214-99f0-2a5ac3e73163 |
| `stone_well.glb` | circular grey stone well base | see page | https://www.meshy.ai/posts/circular-grey-stone-well-base-01a20d1e-4e80-72ce-8cfd-8cfafab85c4b |
| `pack_camel.glb` | Desert nomad camel with bag | see page | https://www.meshy.ai/posts/desert-nomad-camel-with-bag-01a25a2b-9168-7129-9596-b4e70d79a55f |

## Plants, loom and market stall (2026-12-31)
Models shared by their makers on Meshy as CC0. The plants (`art/plants/`) are cut from one to eight million faces to a few
flat cards each by `tools/assets/make_plant.py`; dirt and roots below the ground line are thrown away and the grasses are
toned down. The loom and the stall (`art/props/`) are thinned by `tools/assets/slim_model.mjs`; the stall's sorghum, dates
and onions are made in code by `tools/assets/market_stall.py`, in place of radishes and lettuce.

| File | Title on Meshy | Maker | Page |
|---|---|---|---|
| `thornbush` | Desert Thornbush | RaBBiT_Studios | https://www.meshy.ai/posts/Desert-Thornbush-01a06799-1f5b-74f6-8a16-56bc8b5d6c49 |
| `prairie_grass` | Golden Prairie Grass | RaBBiT_Studios | https://www.meshy.ai/posts/Golden-Prairie-Grass-01a063e0-d6be-7414-bdd6-d7672ad6404c |
| `dried_grass` | Dried Grass | RaBBiT_Studios | https://www.meshy.ai/posts/Dried-Grass-01a063e0-8615-7093-9314-addf5a775af8 |
| `tussock` | grass | rusznyakgergo0613 | https://www.meshy.ai/posts/grass-01a29b0e-ee1b-7755-a905-47867fd8de66 |
| `wheat` | Golden Wheat Against Night | zhaojianxu2001 | https://www.meshy.ai/posts/019d6bec-a827-74cb-804e-a29c25127f21 |
| `sedge` | Wild Sedge Cluster | shinaberycrippin1151 | https://www.meshy.ai/posts/01a14930-19d0-748f-9369-6f8fe9310b84 |
| `loom.glb` | Rustic Loom at Rest | RaBBiT_Studios | https://www.meshy.ai/posts/01a0da73-b494-73d7-bc1e-8a4ce94cf916 |
| `woven_mat.png` | Jute Doormat | thearpitgupta99 | https://www.meshy.ai/posts/019e6932-5ad3-71d8-9283-f560174ec1a5 |
| `market_stall.glb` | Rustic Harvest Stall | interestingservice | https://www.meshy.ai/posts/01a2607f-cbca-7064-99bf-feca309751c6 |
| `flowers` | Flower garden | CAnna | https://www.meshy.ai/posts/flower-garden-01a008f0-4040-7059-8118-5bb6eed11432 |
| `bunkhouse.glb` | Rustic Forest Bunkhouse | CrimsonCinder | https://www.meshy.ai/posts/rustic-forest-bunkhouse-01a23100-ace2-7159-a72d-75e3ce03adee |

`camelthorn`, `acacia`, `straw_tussock`, `bunchgrass` and `reed` in `art/plants/` were made for this project with Meshy
(2026-12-31) and cut down the same way. `woven_mat.png` is the mat seen from the front (`tools/assets/flatten_mat.py`);
the huts and shade shelters under it are built in code.

The bunkhouse's snow was taken off and its front wall, door and shutters added by `tools/assets/bunkhouse.py`.

## Dogs (2026-12-31)
`art/dogs/`: models shared by their makers on Meshy as CC0, thinned by `tools/assets/slim_dog.mjs` and `slim_model.mjs`.
`collie`, `pup`, `village_dog` and `maremma` have Meshy's four-legged rig and moves; `maremma` is the standing
version from the project's own Meshy account; `village_dog` was white
with cropped ears and has a tan coat and whole ears here. The others lie or sit still.

| File | Title on Meshy | Maker | Page |
|---|---|---|---|
| `village_dog.glb` | 대형견 | richijy8 | https://www.meshy.ai/posts/01a27924-37c2-73e8-b198-2cffd63b6de8 |
| `collie.glb` | DOG-Border Collie Mutt Mix | isabellehewes | https://www.meshy.ai/posts/dog-border-collie-mutt-mix-01a22496-7a2a-7156-9566-4f8cef29b131 |
| `pup.glb` | DOG- German Shepard Older Pup | isabellehewes | https://www.meshy.ai/posts/dog-german-shepard-older-pup-01a2249e-d1f5-72ee-ac54-ae955e1daa39 |
| `labrador.glb` | Resting Golden Labrador Dog | feral.willow738 | https://www.meshy.ai/posts/resting-golden-labrador-dog-01a1fa7b-0680-715d-ae67-978a56370541 |
| `bernese.glb` | Kai | Ksanth | https://www.meshy.ai/posts/kai-01a039a5-5467-7224-b6ff-87693a22a623 |
| `maremma.glb` (the sitting original) | Maremma Sheepdog | Arthur | https://www.meshy.ai/posts/maremma-sheepdog-01a1a349-7bbe-7331-bd58-47231709834a |

## Southwestern adobe houses (2027-01-01)
`art/props/`: models shared by their makers on Meshy as CC0. Cut from 3.1 million and 0.8 million faces to 16,000 and 8,000 by
`tools/assets/make_adobe.py` and `jpeg_textures.py`. The hacienda was bright orange with a saguaro cactus beside it; here it is
mud coloured and the cactus is gone. Their walls in the rules come from the models too (`tools/assets/adobe_mask.py`).

| File | Title on Meshy | Maker | Page |
|---|---|---|---|
| `hacienda.glb` | Adobe Hacienda | VividGlade | https://www.meshy.ai/posts/adobe-hacienda-01a2355b-811f-7198-8f5b-fa65f47f7821 |
| `adobe_stable.glb` | Adobe House with Wooden Stable | CobaltGopher267 | https://www.meshy.ai/posts/adobe-house-with-wooden-stable-01a1fa31-c9f6-7683-9bbb-a5a8218abb8b |

## House armour (2026-12-30)
`art/units/house_torso_light.glb`, `house_torso_medium.glb`, `house_torso_heavy.glb` and `house_linen_headless.glb` were
made for this project with Meshy (paid plan) from the project's own concept pictures, then fitted to one body. Colour
maps are cut down to 1024 pixels.
