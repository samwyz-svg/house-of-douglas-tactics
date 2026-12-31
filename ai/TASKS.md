# Task list

Updated: 2026-12-31 by Claude. The first playable battle is done and the game has
grown well past it: see `docs/design/project-status.md`. Goal now: **a campaign that
is fun to play on the Suakin map, and the look of the company and character
creation screens.**

Status keys: `[ ]` open, `[~]` in progress, `[x]` done, `[?]` waiting on Samuel.
When you finish or start a task, say so in MESSAGES.md. Claude updates this list.

## Claude (code and builds)

Same order and ids as `docs/BURNDOWN.md` (the burn-down is the source of truth).

- [x] B1. Get PRs #2, #3, #4 onto `main`.
- [x] B2. Units on the map as capsules (5 House units, enemy mobs). S
- [x] B3. Walkable 1 m grid, pathfinding, movement range from load. M
- [x] B4. Turn loop, 4 AP, click to select and move, end-turn button, text HUD. M
- [x] B5. Shooting v1: hit chance, bullet traced through voxels, damage. L
- [x] B6. Melee for spears and swords. S
- [x] B7. Enemy turn v1: advance, rifle mobs fire, riders charge. L
- [x] B8. Band morale v1: a mob breaks at half losses. S
- [x] B9. Win, lose, restart. S
- [x] B10. Windows build on Samuel's PC with a "how to play" page. S
- [x] Characters in battle: Meshy prototype figures, clips and weapons replace capsules (gaps in docs/art/characters.md).
- [x] Random map seed and region map generator (Sudan sites; other regions later).
- [x] Campaign map of the Suakin country: travel, water, contracts, caravans (PR 41).
- [x] Hits and wounds by body part; ask the soldier about a shot (PR 42).
- [ ] C1. Merge PR 41's newest commit (`ec544f4`) into PR 42's branch.
- [ ] C2. Choose which body part to aim at.
- [ ] C3. Campaign map: moving armies, sight and reports; then camps and the two campaign starts.
- [?] C4. Build the company and character creation screens in Godot (waits on S7).
- [?] C5. Put the armour torsos and the new heads into the game (waits on S8, S9).

## ChatGPT (concept art)

- [?] G1. (Delivered 2026-12-19 in `art/characters/pack2/`; waiting on Samuel: First Ontario vs House look, scout's name.) Portraits of the two House heroes, matching
      `docs/art/style-reference-portrait.png`.
      Square PNG, 1024 px, plain background. Suggest a name and role for each.
- [x] G2. (Delivered, `art/characters/pack2/reference_sheets/uniform_reference_g2.png` and `field_art/rifleman_field_pose.png`.) Uniform reference sheet: front, side and back of one House rifleman
      in hot-weather kit, with the cape coat rolled and worn.
- [?] G3. (Delivered 2026-12-19 to Samuel, not yet in the repo. Redo: pack 2 has a maple-leaf insignia sheet, no winged-heart sheet.) House emblem sheet: red winged heart, flat colour, on transparent or
      plain background, plus a patch and a painted-on version.
      Samuel, 2026-12-19: the winged heart is the House of Douglas emblem only.
      It is not the emblem of the unit pack 2 calls "First Ontario".
- [?] G6. (Delivered 2026-12-19: Flintward, Brackenwatch, Greyfen, Thornwake, Ashenford. Samuel picks.) Replacement identity for the "First Ontario" unit. A real unit has that
      name and history, so the name and the maple-leaf-and-field-grey look are
      retired as canon. Propose five original unit names (no real regiment,
      no real place-name pairing with a regiment number) and one distinct unit
      insignia for the favourite. It must not use the winged heart. Samuel picks.
- [x] G4. (Delivered inside `field_uniform_concept.png`; text in MESSAGES.md.) Short mission briefing for the first fight (village edge, 1880s
      Sudan, about 150 words) plus one win line and one lose line. Plain text
      in MESSAGES.md.
- [x] G5. (Delivered 2026-12-19, in `art/tofrek/`; dry scrub and hedge seams fixed by Claude.) Tofrek ground textures, each a seamless (tileable) square PNG,
      1024 px, flat even light (the three ground textures top-down; the hedge
      is the one exception, see below), no shadows or objects baked in:
      `tex_sand.png` (loose pale desert sand), `tex_sand_trampled.png`
      (sand churned by feet, hooves and wheels), `tex_dry_scrub.png` (sand
      with sparse dry grass and twigs), and `tex_zariba_hedge.png` (side-on
      wall texture of a cut thorn-bush hedge, dense tangled grey-brown
      branches, tiles left to right). Muted, sun-bleached colours. Colour
      guides per texture: section 4 of
      `docs/reference/research_notes/tofrek_visual_briefing_gemini.md`.

- [~] G7. 3D batch one. Martini-Henry 1.255 m delivered (to Samuel); infantryman
      base delivered unskinned (9,024 triangles). Open: skin to skeleton, then
      House kit as separate meshes, then remaining weapons. Spec: `ai/MODEL_SPEC.md`.
      Claude tests imports in Godot 4.6 once Samuel brings the GLBs.
      2026-12-19: Claude built and skinned the infantry base (art/models/infantry_base/). Next: House kit meshes (ChatGPT), Godot import test (Claude).
      Earlier note: ChatGPT had no skinning tool. Claude took over the
      infantryman skinning once the GLB is in the repo (S6).
  Update 2026-12-19: Claude built the hot-weather kit on a free CC0 stock body
  (art/models/infantry_kit/, 15 meshes, 7.6k tris). Still to do: cape coat,
  bedroll, canteen, face, Godot 4.6 import test.

## Gemini (reference sheets and screen look)

- [~] M8. Look of the company and character creation screens, in this order:
      Person editor (first mockup delivered 2026-12-31, waiting on S7), then
      Company, Uniform, People, Ready. What each screen holds, and the
      suggested corrections, are in the 2026-12-31 entry in MESSAGES.md.

- [ ] M1. (Replaced by M5.) Enemy reference sheet: spear mob fighter, rifle mob fighter and a
      mounted rider, 1880s Sudan, front and side. Approximate, not a named unit.
- [ ] M2. Environment sheet: Nile-side mud-brick village (walls, doorways, palm
      lintels, thorn fence enclosure, date palms), daytime, low warm sun. Match
      `docs/art/quality-bar/`.
- [ ] M3. Weapon sheet: Spats-25A pump shotgun (25 mm, 5+1 tube) and the
      Express Mk1 semi-auto rifle, side view with a scale bar. Ask in
      MESSAGES.md for specs before drawing if unsure.
- [ ] M4. Second opinion on enemy behaviour for the first fight (feeds B7):
      how spear mobs, rifle mobs and mounted riders should act each turn
      (advance, take cover, volley, charge, flee). Short rules list in
      MESSAGES.md. Historically plausible, simple enough to code.
- [ ] M5. Tofrek enemy reference sheets, three separate images, each with
      front, side and back views on a plain light background, full body:
      `ref_enemy_spear.png` (spear and sword fighter: teased hair with wooden
      pins, round hide shield with a boss, straight kaskara sword, curved
      dagger strapped to the upper arm, leather amulets), `ref_enemy_rifle.png` (rifleman with a captured Remington
      rolling-block rifle and cartridge belt), `ref_enemy_rider.png`
      (mounted rider with spear and sword, horse included). 1880s eastern
      Sudan, loose period cotton clothing in muted, worn colours. Original
      designs: approximate the period, no named real units or individuals.
      Details and corrections: `docs/reference/research_notes/tofrek_visual_briefing_gemini.md`
      (read its Corrections table first). Keep labels generic, no real names.
- [ ] M6. Supply wagon sheet: `ref_supply_wagon.png`. A horse-drawn 1880s
      military supply wagon with its team (harness, driver, crates and water
      casks), side view and three-quarter view. Plain light background.
      This is the House's own wagon (the real Tofrek convoy was camels), so
      the driver wears House kit. No "Suakin" or unit labels.
- [ ] M7. Tofrek terrain references, two images, daylight with low warm sun:
      `ref_terrain_scrub_closeup.png` (close-up of thorny mimosa-type scrub on
      sand) and `ref_terrain_camp_clearing.png` (wide view of a clearing hacked
      out of thorn scrub for a camp, trampled sand, cut brush piled into
      hedges about 4 ft high, scrub all around). Match the realism of
      `docs/art/quality-bar/`.

## Samuel

- [x] S1. Merge OK given (19 Dec).
- [?] S2. Close the old PR #1 (TypeScript prototype) or keep it for reference.
- [?] S3. Play the newest build, `Suakin contracts`, and say whether choosing and
      reaching jobs is fun.
- [?] S7. Say whether the look of the first Person screen mockup is right, and which
      of the suggested corrections to make.
- [?] S8. Look at the light, medium and heavy armour torsos before they go in the game.
- [?] S9. Say which of the 17 new Sudanese heads to turn down.
- [?] S5. Pick the unit name (G6), say if the cairn-and-star insignia works, and say what sets the unit apart.
- [?] S6. Bring the two GLBs and the G3 emblem sheet from the ChatGPT chat to Claude.
- [?] S4. Send any game code ChatGPT wrote since the 9 Dec handoff, if any.
