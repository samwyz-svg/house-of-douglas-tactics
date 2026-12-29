# Terrain and building styles of the two theatres

Research of 2026-12-29. Each site sheet in `terrain-refs/` puts a recent cloud-free satellite picture
next to an elevation map with contours. `terrain-refs/sites.json` holds the numbers and
`tools/terrain_sites.py` makes the sheets.

- **Satellite:** Sentinel-2 at 10 m per pixel. *Contains modified Copernicus Sentinel data 2023–2024.*
- **Elevation:** AWS Terrain Tiles (Mapzen "Terrarium", from SRTM), about 17 m per pixel and a few
  metres of noise. Use it for the shape of the land, not for single metres.
- **Site centres** are approximate, set by hand from the history.
- **Modern changes:** Omdurman is now under the city, Spion Kop has a reservoir below it, and the
  Modder and Tugela valleys have circular irrigated fields. All are modern; leave them out.
- **Period photographs and engravings** couldn't be fetched, because Wikimedia is refusing this
  network. That work is in the Chrome brief (`chrome-browse-brief.md`).
- **Building styles** below are from my general knowledge and need checking against period images.

## What the ground is like

| Site | Size | Height range | Flat (<2°) | Steep (>15°) | What you see |
|---|---|---|---|---|---|
| Abu Klea, 1885 | 8 km | 386–443 m | 19% | 0.5% | Open gravel plain with low rises; dark rock outcrops in the south-east; no water on the surface |
| Tofrek, 1885 | 8 km | 36–178 m | 40% | 0% | Even slope down to the Red Sea, about 1 in 55; braided dry wadis, dark streaks of thorn scrub |
| El Teb, 1884 | 8 km | sea level–72 m | 16% | 4% | Coastal flats, white salt pans, a wadi delta, dune patches, a rocky ridge at the north edge |
| Atbara, 1898 | 8 km | 343–376 m | 44% | 0% | Braided river 300–500 m wide in a shallow trench; a narrow green belt of fields and palms; open plain beyond |
| Omdurman, 1898 | 12 km | 361–495 m | 28% | 2% | Red sand plain with lone rocky hills (Kerreri, Surgham) 40–130 m high |
| Magersfontein, 1899 | 10 km | 1,116–1,218 m | 52% | 0.2% | Flat scrub veld with one ridge of kopjes about 100 m high; the trenches were at its foot |
| Spion Kop, 1900 | 8 km | 1,024–1,466 m | 15% | 13% | A big hill 440 m above the Tugela, steep spurs, grass and bush in the gullies |
| Colenso, 1899 | 10 km | 912–1,199 m | 29% | 2% | A winding river with low ridges on its north side (the Boer line) |
| Paardeberg, 1900 | 10 km | 1,142–1,268 m | 50% | 0.3% | The Modder winding in a cut channel lined with trees and bush; scattered kopjes |

### Sudan in short
- **Mostly flat:** 90% or more of each Sudan site is under 8°. At a 50 m scale height hardly matters;
  what matters is the cover.
- **Where the cover is:**
  - Dry wadi beds, 0.5–2 m deep, often lined with thorn scrub.
  - Single rocky hills (jebels), steep and boulder-strewn, standing on a flat plain.
  - Scattered rock outcrops on gravel.
  - Thick river belts: fields, palms and water channels inside a strip a few hundred metres wide.
- **Colour:** pale yellow gravel (Bayuda), sandy white (coast), red sand (Omdurman). Salt pans are
  white. Scrub is a dark grey-green.

### South Africa in short
- **More height:** each site has one high feature (a kopje ridge or a big hill) above wide flat veld,
  so line of sight and dead ground matter much more than in the Sudan.
- **Where the cover is:** rivers in cut channels with a line of trees along them (the Modder, the
  Tugela), loose stone on kopje slopes, dongas (eroded gullies), and long grass.
- **Colour:** red-brown soil and grey-green scrub in the Karoo and Free State; green grass and bush in
  Natal.

## Terrain features for the map generator

Features that can be scattered procedurally ("spammed"), with sizes from the sheets. A 64 × 64 cell
map at 0.5 m per cell is 32 m across, so the large features only reach it as an edge or a slope.

**Sudan**
| Feature | Size | How often | Game effect |
|---|---|---|---|
| Wadi bed | 3–30 m wide, 0.5–2 m deep, branching | 1–3 per map | Dead ground, crawl cover, soft sand slows movement |
| Thorn scrub (mimosa, acacia) | clumps 2–6 m, 1–3 m high | Dense along wadis, sparse elsewhere | Hides men, stops no bullets, slows movement badly |
| Rock outcrop | 2–10 m, 0.5–3 m high | Scattered on gravel | Hard cover |
| Boulder field (jebel foot) | boulders 0.5–3 m | Around hills | Hard cover, broken ground |
| Gravel plain (serir) | the base surface | Everywhere | Firm, fast, open |
| Low dunes and drifts | 10–40 m long, 1–3 m high | Coast and Omdurman | Soft ground, low crest cover |
| Salt pan (sabkha) | 20 m and wider | Coast (El Teb) | Open, glaring, soft when wet |
| Palm grove and fields | belts beside the river | River maps | Concealment, irrigation ditches as trenches |
| Well | 1–2 m shaft, mud or stone collar | Objective | Water, the point of the battle |

**South Africa**
| Feature | Size | How often | Game effect |
|---|---|---|---|
| Kopje slope | 50–150 m high, 5–25° | One per map edge | Height and long sight lines |
| Loose stone and outcrops | 0.3–2 m | Thick on kopjes | Hard cover, natural sangars |
| Donga (eroded gully) | 1–4 m deep, steep sides | Common on veld | Dead ground, covered approach |
| River channel with tree line | 10–40 m wide, 3–8 m below the veld | River maps | Cover, a crossing to hold (drifts) |
| Veld grass | 0.3–1 m | Everywhere | Concealment for men lying down |
| Thornveld (camel thorn, sweet thorn) | trees 3–8 m | Scattered | Concealment, firewood |
| Ant heaps | 0.5–1.5 m | Common on the veld | Small hard cover, a well-known Boer War detail |

## Building styles (from memory, to be checked)

**Sudan**
1. **Mud-brick house** (galous): walls built up in courses of mud, rendered smooth, flat roof on palm
   beams that stick out of the wall, wooden rain spouts, small square windows set high.
2. **Courtyard compound** (hosh): high mud-brick walls round a yard, rooms along the inside, a single
   gate. Good small defensive positions.
3. **Tukul:** a round hut with mud or wattle walls and a conical roof of grass thatch. Villages and the
   Mahdist camps.
4. **Rakuba:** a shade shelter of poles and woven straw mats.
5. **Suakin coral-stone house:** two or three storeys of coral stone, whitewashed, with large wooden
   bay screens (rawashin) on the upper floors. Ottoman-Egyptian port town.
6. **Government buildings and forts:** whitewashed brick with arches and flat roofs, crenellated walls
   on the forts. Egyptian administration.
7. **Mahdist defences:** the thorn-branch fence (zariba) round a camp, and shallow trenches and stone
   walls (Atbara, Omdurman).
8. **Domed tomb** (qubba): a whitewashed cube with a pointed dome. Landmarks; the Mahdi's tomb at
   Omdurman was the largest.

**South Africa**
1. **Boer farmhouse:** single storey, stone or brick, whitewashed or bare, corrugated-iron or thatched
   roof, a stoep (raised veranda) at the front. The Cape Dutch gable was mostly a Western Cape style.
2. **Kraal:** dry-stone walls round a livestock pen. Ready-made cover.
3. **Farm buildings:** a corrugated-iron shed, a windpump over a borehole, a dam wall.
4. **Blockhouse (1901):** British corrugated-iron blockhouses (the octagonal Rice pattern, filled with
   stones between two iron skins) and two-storey stone blockhouses at bridges, linked by wire.
5. **Railway:** stations of corrugated iron and brick, water towers, embankments and culverts.
6. **Natal homesteads:** round, grass-thatched beehive huts (Zulu), and mission churches of brick.
7. **Boer defences:** trenches and stone sangars at the foot of a kopje (Magersfontein), and a laager of
   wagons in a river bend (Paardeberg).

## Assets that match (downloaded to `C:\HOD Game\assets\polyhaven`)

| Style | Surfaces | Models | Missing (generate in Meshy) |
|---|---|---|---|
| Sudan gravel plain | `gravelly_sand`, `sandy_gravel`, `dry_ground_rocks` | `namaqualand_stones_01`, `namaqualand_boulders_01` | – |
| Sudan wadi and scrub | `dry_riverbed_rock`, `sand_01`, `mud_cracked_dry_riverbed_002` | `dry_branches_medium_01`, `searsia_*` (too heavy as is) | Thorn scrub and acacia, light enough for battle |
| Jebel | `rock_boulder_dry`, `rocky_terrain` | `namaqualand_cliff_01`, `rock_face_01` | – |
| Coast and salt pan | `dense_sand`, `cracked_red_ground`, `mud_cracked_dry_03` | – | – |
| Mud-brick house, compound | `clay_plaster`, `patterned_clay_wall`, `clay_block_wall`, `worn_cracked_plaster` | – | The house and compound wall (prompts 1, 2 in `asset-candidates.md`) |
| Tukul, rakuba | `thatch_roof_angled`, `reed_roof_03` | – | Tukul (prompt 2), rakuba |
| Suakin house | `coral_fort_wall_01`, `coral_stone_wall`, `white_stucco` | – | The house with wooden screens |
| Forts | `large_sandstone_blocks`, `defense_wall`, `white_plaster_rough_01` | `modular_fort_01` | Egyptian fort details |
| Zariba | – | `dry_branches_medium_01` as a building block | Zariba fence section (prompt 5) |
| Well | `stacked_stone_wall` | `wooden_bucket_01` | Well with shaduf (prompt 3) |
| Qubba tomb | `white_stucco` | – | Domed tomb |
| Veld and kopje | `sparse_grass`, `withered_grass`, `red_laterite_soil_stones`, `rocky_trail` | `namaqualand_*`, `wild_rooibos_bush`, `quiver_tree_*` (Karoo only) | Camel-thorn tree, ant heaps |
| Boer farmhouse, kraal | `whitewashed_brick`, `corrugated_iron`, `stacked_stone_wall`, `rustic_stone_wall` | – | Farmhouse (prompt 8), windpump |
| Blockhouse | `rusty_corrugated_iron`, `worn_corrugated_iron` | – | Blockhouse (prompt 9) |
| Sangar, trench | `rocks_ground_*`, `stony_dirt_path` | `namaqualand_rocks_01` | Sangar section (prompt 10) |
| Wagon laager | `weathered_planks` | – | Ox-wagon (prompt 11) |

**Skies:** `goegap` (Sudan stand-in and the Karoo), `rustig_koppie` and `valley_of_desolation`
(kopjes), `mpumalanga_veld` (Natal), the `qwantani_*` set for a day–night cycle.
