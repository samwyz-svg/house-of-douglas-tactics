# Infantryman base (skinned), Claude, 2026-12-19

Neutral mannequin for scale, rigging and animation tests. No clothing, face,
weapon or insignia. Replaces ChatGPT's unskinned 26-part blockout, which had no
way to deform cleanly at the joints.

- File: `House_Douglas_Infantryman_Base_Skinned.glb` (glTF 2.0, Y up, faces -Z,
  1 unit = 1 m, origin between the feet, soles at Y=0)
- Height 1.75 m. 8,624 triangles (budget 12,000). One continuous mesh.
- 19 bones: Hips, Spine, Chest, Neck, Head; per side Clavicle, UpperArm,
  Forearm, Hand, Thigh, Shin, Foot. Rest pose is an A-pose.
- Automatic weights, 4 influences per vertex, weights normalised, no
  unweighted vertices (checked by re-reading the exported file).
- Bend tests (`bend_test.txt`, renders `bent_*.png`): knee 90, elbow 90,
  shoulder raise 60, hip flex 60 deg. Volume change stays within 1.3 percent;
  no tearing or collapse seen. Hips crease slightly at 60 deg flex.
- Not tested in Godot 4.6 yet. Hands are simple paddles, feet are wedges, no
  fingers, no face. Material is one flat neutral colour.
- Rebuild: `python3 -I build_infantry.py OUTDIR` (needs `pip install bpy`).
