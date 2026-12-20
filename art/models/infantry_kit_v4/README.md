# Infantryman v4: real scanned fabric and leather, normal maps

Same body, face, rig, 22 clips and clothing shapes as `../infantry_kit_v3/`. This version replaces generated noise textures with photographed CC0 scans from Poly Haven (no credit required, listed here anyway): poly_wool_herringbone (tunic, puttees), denim_fabric_05 (trousers), hessian_380 (webbing), rough_linen (pack, bedroll, canteen), brown_leather (belt, boots, hat band), terlenka (hat), cotton_jersey (scarf). Each is tinted to the reference-sheet colour, 512 px, with its scanned normal map.

Also fixed: leftover vertex colours copied from the body mesh (they muted the cloth colours), and the ragged tunic hem (snapped to a clean line).

Files: `House_Douglas_Infantryman_v4.glb`, `..._v4_Anim.glb`. 11.9k triangles, about 3.3 MB / 4.5 MB.

Scripts: `run_build4.py` builds (uses `build_kit3.py`, `items3.py`, `texture4.py`, `export4.py`), `retarget2.py` adds clips, `cyc.py` and `game.py` render check views with Cycles. Paths at the top of each script need editing. The Poly Haven scans are fetched from https://polyhaven.com (1k JPG) into `work/ph/` and are not stored here.

## Known issues
- Dark slits at the shoulder seam where sleeve meets tunic.
- The pack and bedroll are plain blocks. Trousers are smoother than the painting. No hand-sculpted folds yet.
- Not tested in Godot. At a tactics-game camera distance fabric detail is invisible; silhouette and colour carry the read.
