# Infantryman kit (hot-weather rifleman), v0.2 (face added)

`House_Douglas_Infantryman_Kit.glb`: one rigged infantryman in House kit.
Built 2026-12-19 by Claude in Blender from a free CC0 stock body, replacing
the hand-made mannequin in `../infantry_base/` for kit work.

## What it is
- Body source: "Male Base Mesh (rigged)" by boqsc, CC0, from
  github.com/BoQsc/Godot-Male-Base-Mesh (Godot asset library #3690). Copy kept
  in `source/`. CC0 means commercial Steam release is fine, no credit needed.
- Clothing is wrapped from that body (cut on straight planes, pushed out along
  the surface, smoothed, weights copied), so it deforms with the skeleton.
- 15 separate meshes, 7,831 triangles total (proposed budget: 12,000):
  Head, Hands, Vest, Sleeves, Trousers, Puttees, Boots, Hat, HatBand,
  Neckerchief, Belt, Buckle, Pouches (four), BraceA, BraceB.
- 56-bone stock skeleton (spine, arms with fingers, legs). Not the 19-bone
  rig of `../infantry_base/`. Bone names are the stock ones (`thigh.L`...).
- Empties `GripL`, `GripR` at the hands for weapons.
- Y up, faces -Z, 1 unit = 1 m, 1.75 m tall, feet on the ground (see ../../../ai/MODEL_SPEC.md).
- Flat PBR colours per surface type. The only texture is the face.

## Reference
Shapes follow `art/characters/pack2/field_art/rifleman_field_pose.png`, the
hot-weather kit: slouch hat, red neckerchief, cross braces, belt with pouches,
vest over rolled shirt sleeves, baggy trousers, puttees, boots.
Left out on purpose: the winged-heart emblem and any unit mark (the old unit
name is retired; the new one is not chosen).

## Not done yet
- Cape coat (worn and rolled), bedroll, canteen, haversack. Needs a decision
  on which ones go in v0.2.
- Face is a first pass: sculpted brow, nose, cheekbones, chin and ears on the
  stock head, with eyes, brows, moustache and sideburns painted on a 1024 px
  texture (`face_texture.png`, embedded in the GLB). One generic face. Variants
  (other moustaches, beards, skin tones, hair) are the next step, as texture
  swaps plus small hair meshes.
- Not yet opened in Godot 4.6. Do that before anyone builds on it.
- Colours are guesses from the sheet.
- Hat is a plain shell with a flat band. Trousers crumple at a sharp knee bend.

## Rebuild
`scripts/build_kit.py` (needs `bpy` 5.x): `python3 -I scripts/build_kit.py out`
run from inside `scripts/`. It re-imports `source/male_base_mesh.glb`,
rebuilds every piece, renders front/side/back and exports the GLB.
Note: `render_back.png` is the back and `render_front.png` the front. The
script's own file names are the other way round.
