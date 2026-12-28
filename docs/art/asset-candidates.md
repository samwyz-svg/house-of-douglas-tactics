# Asset candidates: buildings, terrain, props and skies

Survey of 2026-12-28. Everything listed from Poly Haven is **CC0** (free for commercial use, no credit
needed). Triangle counts are Poly Haven's own. Nothing has been downloaded into the repo yet.

## Meshy

Meshy's public community gallery could not be searched: the site sits behind a Cloudflare bot check, and
the Meshy CLI only generates new models or downloads the account's own. What Meshy is good for is
**generating** the period-specific pieces nobody else has (prompts at the end). Samuel's existing Meshy
models were reviewed separately; renders in `C:\HOD Game\tools\render\meshy_views\` on Challenger.

## Skies and lighting (Poly Haven HDRIs)

Poly Haven has a large South African collection, which covers the Boer War directly.

| HDRI | Use |
|---|---|
| `goegap` | Namaqualand semi-desert: Sudan stand-in and the Karoo |
| `valley_of_desolation` | Karoo ridges: Boer kopjes |
| `rustig_koppie`, `rocky_ridge` | A kopje: Boer War defensive positions |
| `mpumalanga_veld`, `mpumalanga_veld_puresky` | Open highveld |
| `rosendal_plains_1`, `rosendal_plains_2`, `plains_sunset` | Free State plains |
| `veld_fire` | Smoke-filled veld: burnt-farm and scorched-earth scenes |
| `dry_cracked_lake`, `dry_field`, `dry_hay_field` | Sudan dry season, dry pans |
| `qwantani_*` (dawn to dusk, with `_puresky` versions) | One location at nine times of day: a day-night cycle |
| `kloofendal_43d_clear_puresky`, `syferfontein_*_clear_puresky` | Clear sky only, no ground: hard desert sun |
| `kiara_1_dawn` … `kiara_9_dusk` | Another full day sequence |

`_puresky` versions have no ground in the picture, so they don't fight the game's own terrain.

## Terrain and building surfaces (Poly Haven textures)

**Sudan**
- Sand and dry ground: `sand_01`, `sand_02`, `sand_03`, `red_sand`, `dense_sand`, `gravelly_sand`,
  `sandy_gravel`, `dry_ground_01`, `dry_ground_rocks`, `cracked_red_ground`, `dry_riverbed_rock`
- Dried mud (wadis, the Nile bank): `mud_cracked_dry_03`, `mud_cracked_dry_riverbed_002`,
  `dry_mud_field_001`, `brown_mud_dry`
- Mud-brick and plaster walls: `clay_plaster`, `patterned_clay_wall`, `clay_block_wall`,
  `patterned_clay_plaster`, `rough_plaster_brick`, `rough_plaster_broken`, `worn_cracked_plaster`,
  `white_plaster_rough_01`, `white_stucco`
- Stone (forts, Suakin): `large_sandstone_blocks`, `sandstone_blocks_04`, `coral_fort_wall_01`
  (coral-stone walls, like Suakin's), `coral_stone_wall`, `defense_wall`
- Roofs: `thatch_roof_angled`, `reed_roof_03`, `reed_roof_04`

**South Africa (Boer War)**
- Veld and kopje ground: `sparse_grass`, `withered_grass`, `rocky_terrain`, `rocky_trail`,
  `red_laterite_soil_stones`, `stony_dirt_path`, `rocks_ground_01` … `09`
- Farm buildings: `whitewashed_brick` (Cape Dutch walls), `corrugated_iron`, `rusty_corrugated_iron`,
  `worn_corrugated_iron` (corrugated-iron blockhouses and farm roofs), `stacked_stone_wall` (kraals,
  sangars), `rustic_stone_wall`, `reed_roof_04`
- Wood: `weathered_planks`, `weathered_brown_planks`, `raw_plank_wall`, `rough_wood`

## Scenery models (Poly Haven)

| Model | Triangles | Use |
|---|---|---|
| `namaqualand_boulders_01`, `namaqualand_boulder_02` … `06` | 77k | Desert and kopje boulders |
| `namaqualand_cliff_01`, `_02` | 177k | Kopje cliff faces |
| `namaqualand_rocks_01`, `namaqualand_stones_01` | 107–161k | Scattered stone, sangar material |
| `rock_face_01` | 20k | Cheap cliff piece |
| `quiver_tree_01`, `_02` | 270k | Karoo landmark tree (needs heavy reduction) |
| `dead_quiver_trunk` | 34k | Dead tree, cover |
| `wild_rooibos_bush` | 77k | Dry scrub |
| `searsia_lucida`, `searsia_burchellii` | 0.8–1.4M | Thorny bush, zariba stand-in (far too heavy as is) |
| `dry_branches_medium_01` | 17k | Thorn-fence (zariba) building block |
| `modular_fort_01` | 28k | Modular colonial fort walls and ramparts: worth a close look |

The plants are photo-scanned and very heavy; they'd need the same reduction step as the Meshy models.

## Props (Poly Haven)

| Model | Triangles | Use |
|---|---|---|
| `wooden_military_crate`, `old_military_crate` | 23k, 10k | Ammunition crates |
| `wooden_crate_01`, `_02` | 5–7k | Supply crates |
| `wooden_barrels_01` | 33k | Water and stores barrels |
| `cannon_01` | 41k | Old muzzle-loader for forts (older than our artillery) |
| `Lantern_01`, `wooden_lantern_01`, `vintage_oil_lamp` | 7–34k | Camp and night scenes |
| `wooden_bucket_01`, `_02` | 5k | Wells and water |
| `ceramic_pot`, `planter_pot_clay`, `brass_pot_01`, `brass_pan_01` | 3–4k | Village and market dressing, water jars |
| `wicker_basket_02` | 18k | Market |
| `stone_fire_pit` | 4k | Camp fire |
| `folding_wooden_stool` | 6k | Officer's camp |
| `wooden_ladder` | 8k | Climbing walls |
| `hatchet`, `rusted_spade_01` | 5–11k | Pioneer tools |
| `vintage_suitcase` | 16k | Baggage, the train |

Not useful: the modern props, the chandeliers and most of the furniture.

## Other libraries

- **ambientCG** (CC0): a second source of the same kinds of surfaces. Its search returned nothing for
  my query, so it is unchecked; use it only if Poly Haven lacks a surface.
- **Kenney** (CC0): cartoon low-poly; doesn't fit the look.
- **OpenGameArt**: mixed licences, item by item; not surveyed.

## What nobody has: generate in Meshy

These are specific to the period and the setting, and are what Meshy is best used for. Prompts follow
`meshy-prompt-library.md` (single subject, neutral light, no base or plinth).

**Sudan, 1880s**
1. *Sudanese mud-brick house, flat roof, small square windows, palm-trunk roof beams sticking out of the
   wall, plastered in brown mud, 1880s, game asset, no base.*
2. *Round Sudanese tukul hut, mud walls, conical thatched grass roof, game asset, no base.*
3. *Desert well with a shaduf: a wooden counterweight pole lifting a leather bucket, low mud-brick
   wellhead, 1880s Sudan, game asset, no base.*
4. *Saqiya waterwheel turned by an ox, wooden gears and clay pots on a rope, Nile bank, game asset.*
5. *Zariba: a defensive fence of piled thorn-bush branches, two metres high, game asset section,
   tileable, no base.*
6. *Riding camel with a British army saddle, water skins and packs, 1885, standing, game asset.*
7. *Nile sailing boat (nuggar), wooden, lateen sail, game asset.*

**South Africa, 1899–1902**
8. *Boer farmhouse, whitewashed walls, corrugated-iron roof, stoep veranda, game asset, no base.*
9. *British corrugated-iron blockhouse, octagonal, loopholed walls, Boer War 1901, game asset, no base.*
10. *Boer stone sangar, low dry-stone breastwork for riflemen, game asset section, no base.*
11. *Ox-wagon with canvas tilt, 1890s South Africa, game asset, no base.*

**Weapons of the period** (the Highland and horseman models carry WW1 rifles)
12. *Martini-Henry rifle, 1880s British army, game asset, side view.*
13. *Gardner machine gun on a naval field carriage, 1885, game asset.*
14. *Mauser 1895 rifle as used by the Boers, game asset.*
