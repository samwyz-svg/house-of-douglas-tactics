# Battle characters (prototype pass, 2026-12-20)

The Tofrek battle now shows rigged characters instead of capsules. Presentation
only: rules, hit shapes (`BattleSim` cylinders) and tests are unchanged.

## What is in the game

| Unit in the sim | Model | In the right hand |
|---|---|---|
| Hero (officer), `hero_marksman` | `art/units/house_officer.glb` | stand-in rifle (Lee-Enfield model) for the Express Mk3 |
| NCO, fire team, Spats team, scout pair | `art/units/house_rifleman.glb` | stand-in rifle: Lee-Enfield model for Express Mk1, LMG and Spats-25A; the scout pair's DSL-CX has its own model (`art/units/dsl_cx.glb`) |
| Spear mob | `art/units/enemy_spear.glb` | Beja thrusting spear, 2.2 m (historical, see docs/reference/research_notes/spear_lengths.md) |
| Rifle mob, marksman pair | `art/units/enemy_rifle.glb` | Remington rolling-block (Martini-Henry for marksmen) |
| Mob leader | `art/units/enemy_rider.glb` (on foot) | kaskara |
| Riders (village edge map only) | `enemy_rider.glb` seated on `enemy_horse.glb` | Baggara spear (shalazieh), 2.9 m |
| (art review only) mounted House rifleman | `house_rifleman.glb` on `enemy_horse.glb` (`setup(kind, true)`) | rifle at the ready |
| Camp horses (the herd) | `art/units/enemy_horse.glb`, four coat shades | |

- Clips: Idle when standing (each man starts at a random point so a mob does
  not breathe in step), Walk or Run while the move plays, sped up to match the
  ground speed of the playback (Walk covers 1.42 m/s and Run 2.6 m/s at speed 1;
  measured from foot travel). Figures turn to face each step, and face their
  target when they shoot or strike.
- Rifles are carried two-handed at the ready (right hand on the wrist of the
  stock, left palm under the forend): the rifle follows the chest's position
  but not its sway, so it stays level when running. A small two-bone IK
  reaches both arms to it after each clip and turns the hands so the palms
  lie on the wood. It works while standing, walking, running, kneeling and
  mounted. The rig has no finger bones, so fingers cannot close round it.
  Check it with tools/carry_check.gd. Spears and the kaskara
  stay in the right hand.
- Crouched units (behind cover) kneel: a small skeleton modifier bends hips and
  knees after the clip, because the clips have no crouch. Riders sit the
  saddle the same way.
- House men wear one of ten swappable heads (`HOUSE_HEADS` in
  `scenes/unit_figure.gd`) and the slouch hat, attached to the Head bone of
  `house_rifleman_headless.glb`. `scenes/battle.gd` (`_faces_for`) gives each man
  the head fewest others wear, never two alike in a team, and he keeps it when
  the line-up changes. Heads are only repeated once all ten are out.
  The headless body is a copy of `house_rifleman.glb` without its head: when the
  rifleman's uniform changes, cut a new headless copy too, or the change won't show.
  Each NCO always wears the head named in `data/units/house_ncos.json`, and nobody
  else does. `tools/nco_portraits.gd` renders their portraits into `art/portraits/`.
  Sgt Ozaawindib's head is a stand-in; he needs one made for him.
  The Officer always wears his own head, `house_officer_head.glb`, on
  `house_officer_headless.glb` (a copy of `house_officer.glb` without its head).
  If either file is missing, the plain `house_officer.glb` shows instead.
  Check: `tools/face_shots.gd`.
- Hits flash red; the dead fall over, darkened. Enemies keep a band-colour dot
  above the head; House units keep their name labels.
- Code: `scenes/unit_figure.gd` (model, clips, weapon holds, poses) and the
  figure parts of `scenes/battle.gd`. Check sheet: `tools/figure_sheet.gd`;
  before/after shots: `tools/unit_shots.gd`; rifleman, team and mounted stills:
  `tools/team_shot.gd` (output in `docs/art/builds/characters/v2_*.jpg`).

## How the files were made

Source: Meshy prototypes in `C:\HOD Game\assets\models` (see art/CREDITS.md).
The merged character GLBs there have Idle, Walk and Run clips that hold one
pose each (keys were lost when they were merged in Blender), so the game files
are rebuilt from Meshy's raw per-clip downloads in
`C:\HOD Game\tools\meshy_jobs\chars\<job>\` (`running_glb_url.glb`,
`walking_glb_url.glb`, `idle.glb`):

    cd tools/assets && npm install          # @gltf-transform/core for merge_clips.mjs
    node tools/assets/merge_clips.mjs running.glb walking.glb idle.glb merged.glb
    gltf-transform resize merged.glb a.glb --width 512 --height 512
    gltf-transform weld a.glb b.glb
    gltf-transform simplify b.glb c.glb --ratio 0.45 --error 0.002
    gltf-transform prune c.glb art/units/<name>.glb

Weapons and the horse use the same resize / weld / simplify / prune steps from
the files in `assets\models` (ratio 0.3 for weapons). Characters end up about
1 to 1.7 MB and 5 to 8k triangles; weapons 0.25 to 0.75 MB and about 3k.

## Asset gaps for later

- **House weapons have no models** except the DSL-CX. Every other House man
  carries a stand-in Lee-Enfield (low-poly, made in code by
  tools/make_lee_enfield.gd; flat colours, no wood grain). Express Mk1/Mk3,
  LMG and Spats-25A models wait on the weapon conflicts (C1 to C16 in the
  asset audit).
- **DSL-CX crossbow (2026-12-20)**: provisional look made in code by
  tools/make_dsl_cx.gd (steel prod, wooden stock and tiller, 6-bolt cassette on
  top, brass air bottle under the tiller, pressure gauge). No free crossbow
  fitted: the CC0 ones found are medieval or fantasy hand-spanned bows, not a
  pneumatic repeater. It uses the rifle carry. The model sets no stats; the
  range and power conflicts stay open. Close look: tools/crossbow_shot.gd.
- **House coat colour**: the rifleman's coat is olive-grey wool, not the light
  linen coat over a cotton shirt; the officer is too dark and grey-green.
- **Emblems**: the winged hearts are tiny chest marks; none on the sleeve, hat
  badge unreadable. Not visible at battle distance.
- **No aim, fire, reload, melee, hit or death clip yet**: rifles stay at the
  ready carry when firing; fingers do not close round the rifle (deaths are a
  tip-over). Teams show one man, not one figure per member.
- **Enemy spearman's shoulder cloth** came out orange, not off-white.
- **Mob leader** has no model of his own (mail and helmet); he uses the rider
  on foot with a kaskara.
- **Horse** is not rigged (it bobs while it moves); rider and herd need a
  rigged horse (two CC BY candidates on Sketchfab are listed in the
  `assets\models` CREDITS.md; need Samuel's sign-in).
- **Martini-Henry model** has a Winchester-style lever (inaccurate); Sketchfab
  replacements are listed in the same CREDITS.md.
- Characters are true size (1.75 m), so they are smaller on screen than the old
  capsules; labels and band dots carry the read at the default camera distance.
