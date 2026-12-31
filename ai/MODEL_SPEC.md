# 3D model spec (draft v0.1, for ChatGPT's Batch One and later)

Status: draft by Claude, 2026-12-19. Items marked **[proposed]** are Claude's
suggestions and need Samuel's OK. Everything else comes from the repo docs.

## Why this exists
The game is Godot 4.6 (GDScript). ChatGPT's first model, the Martini-Henry
GLB blockout, was built to "X-axis length, Z-axis vertical". Godot and glTF are
Y-up, so that model will lie on its side unless the export fixes it. This sheet
fixes conventions once so every model drops into the game without rework.

## Format and axes
- Deliver `.glb` (glTF 2.0 binary). One asset per file. Samuel downloads it,
  Claude imports and tests it in Godot.
- Units: 1 unit = 1 metre. Model at true 1:1 scale.
- Axes in the exported file: **Y up, -Z forward** (muzzle or nose points -Z),
  X to the character's right. Not Z-up. Check this before exporting.
- Origin: weapons at the main grip (the hand position). Characters at the
  ground between the feet. Props and buildings at the centre of the base on
  the ground plane. Rotation and scale applied (1,1,1).

## Structure
- Name every mesh node in plain English: `Barrel`, `Receiver`, `Stock`. No
  spaces, no trademark or maker names.
- Include empty nodes for attachment points: `Muzzle` (where bullets leave),
  `GripR`, `GripL` (hand positions), `Eject` (where cases leave). Claude's
  code needs these.
- Separate materials per surface type (wood, blued steel, aged iron, brass,
  leather, cloth) so Godot can restyle them. Use PBR (base colour, roughness,
  metallic). Muted, worn, olive and brown palette to match
  `docs/art/style-reference-portrait.png`.
- Do not bake lighting, shadows or a ground plane into the model.

## Budgets **[proposed, except where marked approved]**
The battle shows about 5 House units against about 40 enemies, seen from a
tactics camera, so props stay cheap.

| Asset | Triangles (max) | Texture |
|---|---|---|
| Weapon, in hand | 3,000 | one 1024 px set, or flat materials |
| Soldier (House or hired), full kit, no gun | 30,000 **[approved]** | 1024 px set per part |
| Enemy band soldier, full kit | 12,000 | one 1024 px set |
| Rider and horse | 25,000 | one 2048 px set |
| Small prop | 1,500 | flat materials |

**Soldier size, approved by Samuel, 31 Dec 2026:** 1.75 m from boot soles to the
top of the head (the hat is extra), and at most 30,000 triangles without the
gun. Frame rate tested 31 Dec 2026 on an RTX 4070 laptop at
1600 x 900: about 180 to 205 frames a second with 30 extra Texans (22,000 each) in
the Tofrek battle. Not tested on a weaker PC.

Suggested split of the 30,000 **[proposed]**: body with clothes 16,000 (or body
10,000 and a separate tunic 6,000), head 7,000, hat 1,600, cloak 3,000, pack and
bedroll 2,000, bandolier or gunbelt 1,600 each. Not every soldier wears it all.
Head, hat, cloak and pack are separate meshes. A-pose, face forward, no weapon.

Smooth curves with enough segments, not faceted blocks (Samuel rejected the
flat "Roblox" look). Cleaner than dense: no hidden or interior geometry.

## Historical and canon rules
- Use the exact terms: Express Mk1, Mk2 "Bulldog", Mk3, Spats-25, Spats-12,
  DSL-CX, TriMetal, Vanadium Steel. "Repeater" is a description, not a name.
- No John Browning, Tesla or Carnegie names on any product or marking.
- Enemies approximate real kit. No named historical units, no real unit marks.
  The name pack 2 gave the scouts is retired, because a real unit had it. They are the
  Ottawa Scouts, in House uniform with an orange maple leaf on the sleeve (Samuel, 30 Dec 2026).
- The red winged heart appears only on House of Douglas items.
- Martini-Henry, Remington rolling-block and captured arms are enemy
  weapons in the first battle. They need correct proportions from reference
  photos or museum drawings. Say which source each proportion came from.
- Don't invent equipment to fill gaps. Put gaps in your reply as questions.

## Order of work **[proposed]**
1. Re-export the Martini-Henry with Y-up and the attachment nodes above.
   Claude imports it into Godot and reports back.
2. One infantryman reference body (neutral A-pose, 1.75 m, no weapon), with a
   simple humanoid skeleton so Claude can pose or animate him later.
3. His House kit as separate meshes (hat, scarf, coat, cape roll, belt,
   pouches) so kit can be swapped.
4. The remaining Batch One weapons, using the finished Martini-Henry as the
   quality template.

## Check before delivering
- Open the GLB in a viewer: upright, correct size (Martini-Henry about
  1.25 m, a man about 1.75 m), muzzle toward -Z.
- Triangle count within budget. No loose or flipped faces.
- Note anything unfinished (UVs, texture, proportion review).
