# Dressing a Meshy body in separate Meshy clothes

How `art/units/texan.glb` was made (31 Dec 2026). Python 3 with numpy, scipy and Pillow.

1. In Meshy: a plain rigged body (17,000 triangles, "MeshyRig" skeleton, walk and run) and
   each piece of clothing or gear as its own unrigged model.
2. `fit.py`: scales and presses each tunic onto the body, and copies the body's
   bone weights to it, so it bends with him.
3. `build.py`: drops the body faces a tunic hides, fits the belts and hat, moves the
   officer's Idle and fighting clips onto his skeleton, and writes `texan.glb`,
   `clips/texan.glb` and the four long guns at real size.

`raw/` (the body's GLBs) and `gear/` (the pieces) are not in the repository; they are in
`C:\HOD Game\assets\models\texan` and the Downloads folder on the PC. The fitting numbers
are for this body; the House man will need his own.
