# Infantryman v2: Quaternius body, real face, 22 animations

Replaces the stock-body kit in `../infantry_kit/` (which stays as v1). Everything here is CC0, so commercial use is fine and no credit is required (a courtesy line to Quaternius in the game credits is welcome). Licence texts are in `licences/`.

## Files
- `House_Douglas_Infantryman_v2.glb`: clothed soldier, T-pose, no animations (2.6 MB).
- `House_Douglas_Infantryman_v2_Anim.glb`: same model plus 22 clips (3.9 MB).
- `renders/`: rest-pose views, face close-ups, animation check frames.
- `scripts/`: rebuild scripts (see below).

## What it is
- Body and face: Quaternius "Universal Base Characters" (Standard, free tier), Superhero male, CC0. It has a sculpted face with textured eyes and eyebrows. The bodybuilder proportions were slimmed in `common2.py` (torso, arms and legs thinned, head untouched).
- Clothing built by wrapping the body (same method as v1): Vest, Sleeves, Trousers, Puttees, Boots, plus Hat, HatBand, Neckerchief, Belt, Buckle, Pouches, BraceA, BraceB. Garment shells are smoothed so the muscle relief does not show through.
- Skin parts left bare: Head (with Eyes and Eyebrows meshes) and Hands.
- 10,903 triangles, 17 meshes, 65 bones (Unreal-style names: `pelvis`, `spine_01` to `spine_03`, `upperarm_l`, `thigh_l`, `Head`, and so on), 7 textures at 1024 px or lower. All meshes skinned.
- Orientation follows `ai/MODEL_SPEC.md`: Y-up, faces -Z in glTF (+Y in Blender), 1.75 m, feet on the ground. Empties `GripL` and `GripR` sit on the hand bones.

## Animations (22)
From Quaternius Universal Animation Library 1 and 2 (CC0), retargeted onto this rig:
- Movement: Idle_Loop, Walk_Loop, Jog_Fwd_Loop, Sprint_Loop, Crouch_Idle_Loop, Crouch_Fwd_Loop, Roll
- Reactions: Hit_Chest, Hit_Head, Hit_Knockback, Death01
- Firearms: Pistol_Idle_Loop, Pistol_Aim_Neutral, Pistol_Shoot, Pistol_Reload
- Melee and other: Sword_Idle, Sword_Attack, Sword_Regular_A, Sword_Regular_B, Sword_Block, OverhandThrow (usable for grenades and thrown spears), Interact

`retarget2.py` copies each source bone's world-space rotation change onto the matching bone (180 degree yaw where the source faces the other way, swing correction for rest-pose differences, hip travel scaled by leg length). Library 2 uses the same bone names as this rig, so it maps directly.

## Rebuild
Needs Blender 4.x or 5.x as the `bpy` Python module. The scripts have absolute paths at the top that point at the downloaded packs; edit them first.
1. Get the packs: `Universal Base Characters[Standard].zip` from https://quaternius.itch.io/universal-base-characters, and the two Universal Animation Library zips (https://opengameart.org/content/universal-animation-library, https://opengameart.org/content/universal-animation-library-2).
2. `python3 -I run_build.py` builds the soldier, renders views and exports `out/kit2.glb`.
3. `python3 -I retarget2.py -- out/kit2.glb out/kit2_anim.glb render` adds the clips.

## Known issues and gaps
- No two-handed rifle clips exist in the free packs. The pistol clips are the nearest.
- No spear thrust. Sword_Attack and OverhandThrow are the nearest.
- Not yet tested in Godot 4.6. Feet may slide a little because there is no foot IK.
- The neckerchief collar is chunky and the boots still show a faint foot shape.
- No hair or beards yet. The pack has hairstyles and a beard (`Hairstyles/Rigged to Head Bone`) that can be added. A light skin texture (`T_Superhero_Male_Ligh.png`) is in the pack for face and skin variety.
- Only the free tier of the pack is used. It contains the Superhero proportions only; "Regular" proportions are in the paid Source version.
