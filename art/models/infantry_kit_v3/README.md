# Infantryman v3: built to match the regulation uniform sheet

Same Quaternius CC0 body, face and 22 animations as `../infantry_kit_v2/`, with the clothing rebuilt to follow `art/characters/pack2/reference_sheets/regulation_uniform_sheet.png` (field grey, no unit patch, so nothing needs redoing after the rename to Ottawa Scouts).

Files: `House_Douglas_Infantryman_v3.glb` (T-pose) and `..._v3_Anim.glb` (22 clips). 11.9k triangles. Same rig and orientation as v2. Scripts in `scripts/` (paths at the top need editing; rebuild with `run_build3.py`, then `retarget2.py`). `renders/vs_reference_regulation_sheet.png` shows the sheet beside the model.

## Changes from v2
- Longer field-grey tunic with a flared skirt and full-length sleeves.
- Fuller trousers gathered above olive puttees, brown ankle boots.
- Colours matched to the sheet; woven-cloth, webbing, canvas, felt and leather textures, matte materials (v2 looked plastic).
- Webbing: front and back cross straps, two large front pouches with flaps, two rear pouches, belt and brass buckle, brass buttons, cream scarf.
- Separate meshes `Pack`, `Bedroll` and `Canteen` that can be hidden per unit type.

## Known gaps against the sheet
- Cloth, webbing, canvas, felt and leather use generated 512 px textures (`scripts/texture3.py`) with matte materials and slight drape noise in the cloth shapes. No normal maps, stitching, patch or insignia yet.
- Trousers are smoother and less bunched than the painting. Boots are plain, with no laces or toe cap.
- No sword frog, no moustache or hair, tunic hem is slightly ragged, chest pockets and collar are not modelled.
- Not tested in Godot.
